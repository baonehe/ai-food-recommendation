import { spawn } from "node:child_process";
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [out, origin, mode] = process.argv.slice(2);
if (!out || !origin || !["success", "failure"].includes(mode)) {
  console.error("usage: drive.mjs <out> <origin> <success|failure>");
  process.exit(2);
}
mkdirSync(out, { recursive: true });

const log = (message) => console.log(`${new Date().toISOString()} ${message}`);
let failed = false;
const check = (name, ok, seen) => {
  failed ||= !ok;
  log(`${ok ? "PASS" : "FAIL"} ${name}: ${JSON.stringify(seen)}`);
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const DEADLINE_MS = 100_000;
const DISH_ID = "990010";
const DISH = { name: "Phở bò", spiceLevel: 1 };
const PLAIN_TITLE = "baozi-food";
const NETWORK_TEXT = "Something went wrong. Try again in a moment.";
const DATABASE_TEXT = "The database is unavailable. Try again in a moment.";
const MISSING_TEXT = "This dish does not exist.";
const TRY_AGAIN = "Try again";
const TRYING = "Trying…";

const KEYS = {
  Tab: { key: "Tab", code: "Tab", windowsVirtualKeyCode: 9 },
  Enter: { key: "Enter", code: "Enter", windowsVirtualKeyCode: 13, text: "\r" },
  Space: { key: " ", code: "Space", windowsVirtualKeyCode: 32, text: " " },
};
const SHIFT = 8;

const STATE = `(() => {
  const own = (selector) =>
    [...document.querySelectorAll(selector)].filter((e) => !e.closest("footer"));
  const button = own("button")[0] ?? null;
  const active = document.activeElement;
  const style = button ? getComputedStyle(button) : null;
  return {
    title: document.title,
    heading: document.querySelector("h1")?.textContent ?? null,
    spice: own("p").map((e) => e.textContent).find((t) => t.startsWith("Spice level")) ?? null,
    alerts: own("p[role=alert]").map((e) => e.textContent),
    statuses: own("[role=status]").map((e) => e.textContent),
    buttons: own("button").map((e) => e.textContent),
    ariaDisabled: button?.getAttribute("aria-disabled") ?? null,
    disabled: button?.disabled ?? null,
    active: { tag: active?.tagName ?? null, text: active === document.body ? null : active?.textContent ?? null },
    buttonFocused: button !== null && active === button,
    outline: button && button.matches(":focus-visible") ? style.outlineStyle + " " + style.outlineWidth : null,
    sameDocument: window.driveMarker === "first load",
    visibility: document.visibilityState,
    footer: document.querySelector("footer")?.textContent ?? null,
  };
})()`;

const profile = mkdtempSync(join(tmpdir(), "dish-retry-chrome-"));
const chrome = spawn(
  "google-chrome",
  [
    "--headless=new",
    "--remote-debugging-port=0",
    `--user-data-dir=${profile}`,
    "--no-first-run",
    "about:blank",
  ],
  { stdio: "ignore" },
);
let chromeExited = false;
const chromeGone = new Promise((r) =>
  chrome.once("exit", () => {
    chromeExited = true;
    r();
  }),
);
const sockets = [];

const openTab = async (port) => {
  const target = await (
    await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, {
      method: "PUT",
    })
  ).json();
  const ws = new WebSocket(target.webSocketDebuggerUrl);
  sockets.push(ws);
  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = () => reject(new Error("the DevTools socket did not open"));
  });
  let nextId = 0;
  const pending = new Map();
  const listeners = new Map();
  ws.onmessage = (event) => {
    const message = JSON.parse(event.data);
    if (message.id) {
      const { resolve, reject, method } = pending.get(message.id);
      pending.delete(message.id);
      if (message.error) {
        reject(new Error(`${method}: ${message.error.message}`));
      } else {
        resolve(message.result);
      }
      return;
    }
    listeners.get(message.method)?.(message.params);
  };
  const send = (method, params = {}) =>
    new Promise((resolve, reject) => {
      pending.set(++nextId, { resolve, reject, method });
      ws.send(JSON.stringify({ id: nextId, method, params }));
    });
  const evaluate = async (expression) => {
    const { result, exceptionDetails } = await send("Runtime.evaluate", {
      expression,
      returnByValue: true,
    });
    if (exceptionDetails) {
      throw new Error(exceptionDetails.exception?.description ?? "evaluate failed");
    }
    return result.value;
  };
  return { send, evaluate, on: (name, handler) => listeners.set(name, handler) };
};

const drive = async () => {
  const portFile = join(profile, "DevToolsActivePort");
  for (let i = 0; i < 100 && !existsSync(portFile); i++) await sleep(100);
  await sleep(200);
  const port = readFileSync(portFile, "utf8").split("\n")[0];
  const { send, evaluate, on } = await openTab(port);

  const dishRequests = [];
  const held = [];
  const passedThrough = [];
  const consoleErrors = [];
  const networkErrors = [];
  const cors = [
    { name: "access-control-allow-origin", value: origin },
    { name: "access-control-allow-methods", value: "POST, OPTIONS" },
    { name: "access-control-allow-headers", value: "content-type" },
  ];

  on("Fetch.requestPaused", ({ requestId, request }) => {
    const handle = async () => {
      if (request.method === "OPTIONS") {
        await send("Fetch.fulfillRequest", {
          requestId,
          responseCode: 204,
          responseHeaders: cors,
        });
        return;
      }
      const body = request.postData ?? "";
      if (!body.includes("query Dish(")) {
        passedThrough.push(body.match(/query (\w+)/)?.[1] ?? request.method);
        await send("Fetch.continueRequest", { requestId });
        return;
      }
      dishRequests.push(JSON.parse(body).variables.id);
      held.push(requestId);
    };
    handle().catch((error) => {
      failed = true;
      log(`ERROR in the interception: ${error.message}`);
    });
  });
  on("Runtime.consoleAPICalled", ({ type, args }) => {
    if (type === "error" || type === "assert") {
      consoleErrors.push(args.map((a) => a.value ?? a.description).join(" "));
    }
  });
  on("Runtime.exceptionThrown", ({ exceptionDetails }) => {
    consoleErrors.push(exceptionDetails.exception?.description ?? exceptionDetails.text);
  });
  on("Log.entryAdded", ({ entry }) => {
    if (entry.level === "error") {
      (entry.source === "network" ? networkErrors : consoleErrors).push(
        `${entry.text} ${entry.url ?? ""}`,
      );
    }
  });

  await send("Page.enable");
  await send("Runtime.enable");
  await send("Log.enable");
  await send("Fetch.enable", {
    patterns: [{ urlPattern: "*/graphql", requestStage: "Request" }],
  });

  const seen = () => evaluate(STATE);
  const until = async (ready) => {
    const from = Date.now();
    let state = await seen();
    while (!ready(state) && Date.now() - from < 8_000) {
      await sleep(50);
      state = await seen();
    }
    return state;
  };
  const untilHeld = async (limit = 5_000) => {
    const from = Date.now();
    while (held.length === 0 && Date.now() - from < limit) await sleep(25);
    return held.length;
  };
  const release = async (reply) => {
    const requestId = held.shift();
    if (!requestId) throw new Error("no dish request is held");
    if (reply === "no network") {
      await send("Fetch.failRequest", {
        requestId,
        errorReason: "InternetDisconnected",
      });
      return;
    }
    await send("Fetch.fulfillRequest", {
      requestId,
      responseCode: 200,
      responseHeaders: [
        ...cors,
        { name: "content-type", value: "application/json" },
      ],
      body: Buffer.from(JSON.stringify(reply)).toString("base64"),
    });
  };
  const refusal = (code) => ({
    data: null,
    errors: [{ message: "raw detail", extensions: { code } }],
  });
  const press = async (name, modifiers = 0) => {
    const { text, ...key } = KEYS[name];
    await send("Input.dispatchKeyEvent", {
      type: text ? "keyDown" : "rawKeyDown",
      ...key,
      ...(text ? { text } : {}),
      modifiers,
    });
    await send("Input.dispatchKeyEvent", { type: "keyUp", ...key, modifiers });
  };
  const resize = (width, height) =>
    send("Emulation.setDeviceMetricsOverride", {
      width,
      height,
      deviceScaleFactor: 2,
      mobile: false,
    });
  const shoot = async (name) => {
    const { data } = await send("Page.captureScreenshot", { format: "png" });
    writeFileSync(join(out, name), Buffer.from(data, "base64"));
    log(`screenshot ${name}`);
  };
  const remember = () =>
    evaluate(
      `window.driveAlert = document.querySelector("p[role=alert]"); window.driveButton = document.querySelector("button"); true`,
    );
  const compare = () =>
    evaluate(
      `({ newAlert: document.querySelector("p[role=alert]") !== window.driveAlert, sameButton: document.querySelector("button") === window.driveButton })`,
    );

  const showsFailure = (s, text) =>
    s.alerts.length === 1 &&
    s.alerts[0] === text &&
    s.buttons.length === 1 &&
    s.buttons[0] === TRY_AGAIN &&
    s.ariaDisabled === null &&
    s.heading === null;
  const showsTrying = (s, text) =>
    s.alerts.length === 1 &&
    s.alerts[0] === text &&
    s.buttons.length === 1 &&
    s.buttons[0] === TRYING &&
    s.ariaDisabled === "true" &&
    s.disabled === false &&
    s.statuses.length === 1 &&
    s.statuses[0] === TRYING;

  const load = async () => {
    const before = dishRequests.length;
    await send("Page.navigate", { url: `${origin}/dishes/${DISH_ID}` });
    await untilHeld(60_000);
    const state = await until((s) => s.statuses[0] === "Loading…");
    check(
      "AC2 no button while the page reads Loading…",
      state.statuses[0] === "Loading…" && state.buttons.length === 0,
      state,
    );
    check(
      "the load sends one dish request, for the dish of the address",
      dishRequests.length === before + 1 && dishRequests.at(-1) === DISH_ID,
      dishRequests,
    );
    await evaluate(`window.driveMarker = "first load"`);
  };
  const failLoad = async () => {
    await load();
    await release("no network");
    const state = await until((s) => showsFailure(s, NETWORK_TEXT));
    check(
      "AC1 a failed load shows the error text and the button Try again",
      showsFailure(state, NETWORK_TEXT),
      state,
    );
    check(
      "AC8 a first load moves no focus",
      state.active.tag === "BODY",
      state.active,
    );
  };
  const tabToButton = async () => {
    const path = [];
    let state = await seen();
    for (let i = 0; i < 6 && !state.buttonFocused; i++) {
      await press("Tab");
      state = await seen();
      path.push(`${state.active.tag} ${state.active.text}`);
    }
    check("AC8 Tab reaches the button", state.buttonFocused, path);
    check(
      "AC8 the button matches :focus-visible and has an outline",
      state.outline !== null && !/^none| 0px$/.test(state.outline),
      state.outline,
    );
  };
  const startRetry = async (key, text) => {
    const before = dishRequests.length;
    await remember();
    await press(key);
    await untilHeld();
    const state = await until((s) => showsTrying(s, text));
    check(
      `AC3 AC8 ${key} starts a retry: the error text stays, the button reads Trying…`,
      showsTrying(state, text),
      state,
    );
    check(
      "AC8 the button keeps the focus while it reads Trying…",
      state.buttonFocused,
      state.active,
    );
    check(
      `AC3 ${key} sends one request for the same dish`,
      dishRequests.length === before + 1 && dishRequests.at(-1) === DISH_ID,
      { before, after: dishRequests.length, id: dishRequests.at(-1) },
    );
  };
  const pressAgainWhileHeld = async (key, text) => {
    const before = dishRequests.length;
    await press(key);
    await sleep(700);
    const state = await seen();
    check(
      `AC7 a second ${key} while the request runs sends no request`,
      dishRequests.length === before && showsTrying(state, text) && state.buttonFocused,
      { before, after: dishRequests.length, button: state.buttons },
    );
  };
  const endsInFailure = async (name, text) => {
    const state = await until((s) => showsFailure(s, text));
    const { newAlert, sameButton } = await compare();
    check(
      `AC5 ${name}: the error text of the new failure and Try again`,
      showsFailure(state, text),
      state,
    );
    check(`AC5 ${name}: the alert is a new element`, newAlert, newAlert);
    check(
      `AC8 ${name}: the same button still has the focus`,
      state.buttonFocused && sameButton,
      { active: state.active, sameButton },
    );
  };
  const showsDish = (s) =>
    s.heading === DISH.name &&
    s.spice === "Spice level: mild" &&
    s.title === `${DISH.name} · ${PLAIN_TITLE}` &&
    s.alerts.length === 0 &&
    s.buttons.length === 0;
  const neverReloaded = async (name) => {
    const state = await seen();
    check(`AC3 the page never reloaded ${name}`, state.sameDocument, state.sameDocument);
  };

  await resize(1280, 800);

  if (mode === "failure") {
    await failLoad();
    await tabToButton();
    await shoot("failed.png");

    await resize(375, 667);
    await startRetry("Enter", NETWORK_TEXT);
    await shoot("trying.png");
    await pressAgainWhileHeld("Enter", NETWORK_TEXT);
    await release("no network");
    await endsInFailure("a retry with no network", NETWORK_TEXT);
    await resize(1280, 800);

    await startRetry("Space", NETWORK_TEXT);
    await pressAgainWhileHeld("Space", NETWORK_TEXT);
    await release(refusal("DATABASE_UNAVAILABLE"));
    await endsInFailure("a retry with DATABASE_UNAVAILABLE", DATABASE_TEXT);

    const other = await (
      await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, {
        method: "PUT",
      })
    ).json();
    await fetch(`http://127.0.0.1:${port}/json/activate/${other.id}`);
    const away = await until((s) => s.visibility === "hidden");
    const beforeReturn = dishRequests.length;
    await send("Page.bringToFront");
    await until((s) => s.visibility === "visible");
    await untilHeld();
    const back = await seen();
    check(
      "AC7 the return to the tab makes the page ask by itself",
      away.visibility === "hidden" &&
        dishRequests.length === beforeReturn + 1 &&
        showsFailure(back, DATABASE_TEXT),
      { away: away.visibility, back: back.visibility, before: beforeReturn, after: dishRequests.length, button: back.buttons },
    );
    await remember();
    await press("Enter");
    const joined = await until((s) => showsTrying(s, DATABASE_TEXT));
    await sleep(700);
    check(
      "AC7 Enter during the page's own request sends none and reads Trying…",
      dishRequests.length === beforeReturn + 1 && showsTrying(joined, DATABASE_TEXT),
      { after: dishRequests.length, button: joined.buttons },
    );
    await release("no network");
    await endsInFailure("the joined request fails", NETWORK_TEXT);

    await press("Tab");
    const left = await seen();
    check("AC8 Tab leaves the button", !left.buttonFocused, left.active);
    await press("Tab", SHIFT);
    const returned = await seen();
    check("AC8 Shift+Tab returns to the button", returned.buttonFocused, returned.active);
    await neverReloaded("during the failed retries");

    await failLoad();
    await tabToButton();
    await startRetry("Enter", NETWORK_TEXT);
    await release(refusal("NOT_FOUND"));
    const missing = await until((s) => s.alerts[0] === MISSING_TEXT);
    check(
      "AC2 AC6 a retry that finds no dish shows the missing-dish text and no button",
      missing.alerts.length === 1 &&
        missing.alerts[0] === MISSING_TEXT &&
        missing.buttons.length === 0 &&
        missing.heading === null,
      missing,
    );
    check(
      "AC8 the focus moves to the missing-dish text",
      missing.active.tag === "P" && missing.active.text === MISSING_TEXT,
      missing.active,
    );
    await neverReloaded("during the retry that finds no dish");
  } else {
    await failLoad();
    await tabToButton();
    await startRetry("Enter", NETWORK_TEXT);
    await release(refusal("DATABASE_UNAVAILABLE"));
    await endsInFailure("a first retry fails", DATABASE_TEXT);
    await startRetry("Space", DATABASE_TEXT);
    await release({ data: { dish: DISH } });
    const dish = await until(showsDish);
    check(
      "AC2 AC4 a retry that succeeds shows the name, the spice level, the title, and no button",
      showsDish(dish),
      dish,
    );
    check(
      "AC8 the focus moves to the dish's name",
      dish.active.tag === "H1" && dish.active.text === DISH.name,
      dish.active,
    );
    await neverReloaded("during the retry that succeeds");

    await failLoad();
    await tabToButton();
    await startRetry("Enter", NETWORK_TEXT);
    await press("Tab", SHIFT);
    const onLink = await seen();
    await release({ data: { dish: DISH } });
    const kept = await until(showsDish);
    check(
      "AC8 a focus on Back to home stays there when the dish arrives",
      onLink.active.text === "Back to home" &&
        showsDish(kept) &&
        kept.active.tag === "A" &&
        kept.active.text === "Back to home",
      { before: onLink.active, after: kept.active },
    );
    await neverReloaded("during the retry with the focus on the link");
  }

  const last = await until((s) => s.footer === "Cơ sở dữ liệu: hoạt động");
  check(
    "the footer's database check went through",
    passedThrough.includes("DatabaseStatus") &&
      last.footer === "Cơ sở dữ liệu: hoạt động",
    { passedThrough, footer: last.footer },
  );
  check("no dish request was left held", held.length === 0, held.length);
  check("no script error in the console", consoleErrors.length === 0, consoleErrors);
  log(`network errors in the console: ${JSON.stringify(networkErrors)}`);
};

let timer;
try {
  await Promise.race([
    drive(),
    new Promise((_, reject) => {
      timer = setTimeout(
        () => reject(new Error(`the drive took more than ${DEADLINE_MS} ms`)),
        DEADLINE_MS,
      );
    }),
  ]);
} catch (error) {
  failed = true;
  log(`ERROR ${error.stack}`);
} finally {
  clearTimeout(timer);
  for (const ws of sockets) ws.close();
  chrome.kill();
  await Promise.race([chromeGone, sleep(5000)]);
  for (let i = 0; i < 10; i++) {
    rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
    await sleep(300);
    if (!existsSync(profile)) break;
  }
  check("Chrome exited and its profile is gone", chromeExited && !existsSync(profile), {
    chromeExited,
    profileLeft: existsSync(profile),
  });
  log(failed ? "RESULT fail" : "RESULT pass");
}
process.exit(failed ? 1 : 0);
