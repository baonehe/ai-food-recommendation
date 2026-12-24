import { execFileSync, spawn } from "node:child_process";
import {
  appendFileSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [project, out, origin, group] = process.argv.slice(2);
const GROUPS = ["click", "keyboard", "loading", "missing", "network"];
if (!GROUPS.includes(group)) {
  console.error(`usage: drive.mjs <project> <out> <origin> <${GROUPS.join("|")}>`);
  process.exit(2);
}
mkdirSync(out, { recursive: true });
const logFile = join(out, `${group}.log`);
writeFileSync(logFile, "");
const log = (m) => {
  const line = `${new Date().toISOString()} ${m}`;
  console.log(line);
  appendFileSync(logFile, line + "\n");
};
let failed = false;
const check = (name, ok, seen) => {
  failed ||= !ok;
  log(`${ok ? "PASS" : "FAIL"} ${name}: ${JSON.stringify(seen)}`);
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const sql = (statement) =>
  execFileSync(
    "docker",
    [
      "compose",
      "exec",
      "-T",
      "db",
      "sh",
      "-c",
      'psql -v ON_ERROR_STOP=1 -At -U "$POSTGRES_USER" -d "$POSTGRES_DB"',
    ],
    { cwd: project, input: statement },
  )
    .toString()
    .trim();

const RESTAURANT = 990001;
const CODE = "tmp-dish-back-home-link";
const DISH = 990010;
const DISH_NAME = "Bún bò Huế";
const DISH_LINE = "Spice level: medium";
const NO_DISH = 990099;
const LINK_TEXT = "Back to home";
const MISSING_TEXT = "This dish does not exist.";
const GENERIC_TEXT = "Something went wrong. Try again in a moment.";
const countRows = () =>
  sql(
    `select (select count(*) from dishes where restaurant_id = ${RESTAURANT}) + (select count(*) from restaurants where id = ${RESTAURANT});`,
  );
const insertRows = () => {
  sql(
    `begin;
insert into restaurants (id, code, name, address, ward, style, hours_known) values (${RESTAURANT}, '${CODE}', '${CODE}', 'tmp', 'tmp', 'tmp', false);
insert into dishes (id, restaurant_id, name, dish_type, vegetarian, spice_level) values (${DISH}, ${RESTAURANT}, '${DISH_NAME}', 'tmp', false, 2);
commit;`,
  );
  log(`inserted temporary rows, count=${countRows()}`);
};
const deleteRows = () => {
  sql(
    `begin; delete from dishes where restaurant_id = ${RESTAURANT}; delete from restaurants where id = ${RESTAURANT} and code = '${CODE}'; commit;`,
  );
  const left = countRows();
  check("temporary rows deleted", left === "0", left);
};

const profile = mkdtempSync(join(tmpdir(), "dish-chrome-"));
const chrome = spawn(
  "google-chrome",
  [
    "--headless=new",
    "--remote-debugging-port=0",
    `--user-data-dir=${profile}`,
    "--no-first-run",
    "--window-size=1280,900",
    "about:blank",
  ],
  { stdio: "ignore" },
);
const chromeGone = new Promise((r) => chrome.once("exit", r));
let ws;
let rowsInserted = false;
try {
  const portFile = join(profile, "DevToolsActivePort");
  for (let i = 0; i < 100 && !existsSync(portFile); i++) await sleep(100);
  await sleep(200);
  const port = readFileSync(portFile, "utf8").split("\n")[0];
  const targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
  ws = new WebSocket(targets.find((t) => t.type === "page").webSocketDebuggerUrl);
  await new Promise((r) => (ws.onopen = r));

  let nextId = 0;
  const pending = new Map();
  let paused = [];
  let holdDish = false;
  let failDish = false;
  const send = (method, params = {}) =>
    new Promise((r) => {
      pending.set(++nextId, r);
      ws.send(JSON.stringify({ id: nextId, method, params }));
    });
  ws.onmessage = (e) => {
    const m = JSON.parse(e.data);
    if (m.id) {
      pending.get(m.id)(m);
      pending.delete(m.id);
      return;
    }
    const p = m.params;
    if (m.method === "Fetch.requestPaused") {
      const body = p.request.postData ?? "";
      const isDish = p.request.method === "POST" && body.includes("query Dish(");
      if (isDish && failDish) {
        send("Fetch.failRequest", { requestId: p.requestId, errorReason: "ConnectionRefused" });
      } else if (isDish && holdDish) {
        paused.push(p.requestId);
      } else {
        send("Fetch.continueRequest", { requestId: p.requestId });
      }
    }
  };
  const evaluate = async (expression) =>
    (await send("Runtime.evaluate", { expression, returnByValue: true })).result.result.value;
  const screen = () =>
    evaluate(`(() => {
      const own = (selector) => [...document.querySelectorAll(selector)].filter((e) => !e.closest('footer, next-route-announcer, nextjs-portal'));
      const heading = own('h1')[0];
      const links = own('a');
      const link = links[0];
      const content = own('h1, [role=status], [role=alert]')[0];
      const box = link?.getBoundingClientRect();
      return {
        path: location.pathname,
        links: links.map((e) => ({ text: e.textContent, href: e.getAttribute('href') })),
        linkInsideAnnouncement: link ? link.closest('[role=status], [role=alert]') !== null : null,
        linkBeforeContent: link && content ? Boolean(link.compareDocumentPosition(content) & Node.DOCUMENT_POSITION_FOLLOWING) : null,
        linkBox: box ? { x: box.x, y: box.y, width: box.width, height: box.height } : null,
        heading: heading?.textContent ?? null,
        level: own('p').map((e) => e.textContent).find((t) => t.startsWith('Spice level:')) ?? null,
        home: own('p').map((e) => e.textContent).find((t) => t.startsWith('Schema version:')) ?? null,
        status: own('[role=status]').map((e) => e.textContent),
        alert: own('[role=alert]').map((e) => e.textContent),
      };
    })()`);
  const until = async (ready, limitMs = 60_000) => {
    const from = Date.now();
    let seen = await screen();
    while (!ready(seen) && Date.now() - from < limitMs) {
      await sleep(100);
      seen = await screen();
    }
    return seen;
  };
  const answered = (s) => s.heading !== null || s.alert.length > 0;
  const atHome = (s) => s.path === "/" && s.home !== null;
  const open = (id) => send("Page.navigate", { url: `${origin}/dishes/${id}` });
  const oneLink = (s) =>
    s.links.length === 1 &&
    s.links[0].text === LINK_TEXT &&
    s.links[0].href === "/" &&
    s.linkInsideAnnouncement === false &&
    s.linkBeforeContent === true;
  const dishShown = (s) =>
    oneLink(s) && s.heading === DISH_NAME && s.level === DISH_LINE && s.alert.length === 0;
  const alertOnly = (s, text) =>
    oneLink(s) &&
    s.alert.length === 1 &&
    s.alert[0] === text &&
    s.heading === null &&
    s.level === null &&
    s.status.length === 0;
  const shots = async (name) => {
    for (const width of [375, 1280]) {
      await send("Emulation.setDeviceMetricsOverride", {
        width,
        height: 700,
        deviceScaleFactor: 1,
        mobile: false,
      });
      const seen = await screen();
      const visible =
        seen.linkBox !== null &&
        seen.linkBox.width > 0 &&
        seen.linkBox.y >= 0 &&
        seen.linkBox.y + seen.linkBox.height <= 700 &&
        seen.linkBox.x >= 0 &&
        seen.linkBox.x + seen.linkBox.width <= width;
      check(`${name} at ${width}px shows the link inside the shot`, visible, seen.linkBox);
      const overflow = await evaluate(
        "document.documentElement.scrollWidth > document.documentElement.clientWidth",
      );
      check(`${name} at ${width}px does not scroll sideways`, overflow === false, { overflow });
      const { result } = await send("Page.captureScreenshot", { format: "png" });
      writeFileSync(join(out, `${name}-${width}.png`), Buffer.from(result.data, "base64"));
    }
    await send("Emulation.clearDeviceMetricsOverride");
  };
  const key = async (name, code, keyCode, text) => {
    const base = { key: name, code, windowsVirtualKeyCode: keyCode, nativeVirtualKeyCode: keyCode };
    await send("Input.dispatchKeyEvent", { type: text ? "keyDown" : "rawKeyDown", ...base, text });
    await send("Input.dispatchKeyEvent", { type: "keyUp", ...base });
  };
  const focus = () =>
    evaluate(`(() => {
      const e = document.activeElement;
      const style = getComputedStyle(e);
      return {
        tag: e.tagName,
        text: e.textContent.slice(0, 40),
        href: e.getAttribute('href'),
        focusVisible: e.matches(':focus-visible'),
        outlineStyle: style.outlineStyle,
        outlineWidth: style.outlineWidth,
      };
    })()`);

  await send("Page.enable");
  await send("Runtime.enable");
  await send("Fetch.enable", { patterns: [{ urlPattern: "*/graphql" }] });

  if (group === "click" || group === "keyboard" || group === "loading") {
    rowsInserted = true;
    insertRows();
  }
  if (group === "click") {
    await open(DISH);
    const seen = await until(answered);
    check(`/dishes/${DISH} shows one Back to home link before the dish`, dishShown(seen), seen);
    await shots("dish");
    const box = (await screen()).linkBox;
    const point = { x: box.x + box.width / 2, y: box.y + box.height / 2, button: "left", clickCount: 1 };
    await send("Input.dispatchMouseEvent", { type: "mousePressed", ...point });
    await send("Input.dispatchMouseEvent", { type: "mouseReleased", ...point });
    const after = await until(atHome);
    check("a click on Back to home opens the home page at /", atHome(after) && after.heading === null, after);
  }
  if (group === "keyboard") {
    await open(DISH);
    const seen = await until(answered);
    check(`/dishes/${DISH} shows one Back to home link before the dish`, dishShown(seen), seen);
    await key("Tab", "Tab", 9);
    const first = await focus();
    check(
      "the first Tab reaches Back to home with visible focus",
      first.tag === "A" &&
        first.text === LINK_TEXT &&
        first.focusVisible === true &&
        first.outlineStyle !== "none" &&
        first.outlineWidth !== "0px",
      first,
    );
    const { result } = await send("Page.captureScreenshot", { format: "png" });
    writeFileSync(join(out, "dish-focus-1280.png"), Buffer.from(result.data, "base64"));
    await key("Tab", "Tab", 9);
    const second = await focus();
    check("a second Tab leaves the link", !(second.tag === "A" && second.text === LINK_TEXT), second);
    await send("Page.navigate", { url: `${origin}/dishes/${DISH}` });
    await until(answered);
    await key("Tab", "Tab", 9);
    const again = await focus();
    check("Tab reaches the link again after a reload", again.tag === "A" && again.text === LINK_TEXT, again);
    await key("Enter", "Enter", 13, "\r");
    const after = await until(atHome);
    check("Enter on Back to home opens the home page at /", atHome(after) && after.heading === null, after);
  }
  if (group === "loading") {
    holdDish = true;
    await open(DISH);
    for (let i = 0; i < 600 && paused.length === 0; i++) await sleep(100);
    const seen = await until((s) => s.status.length > 0);
    check(
      "a pending request shows one Back to home link before the status Loading…",
      paused.length > 0 &&
        oneLink(seen) &&
        seen.status.length === 1 &&
        seen.status[0] === "Loading…" &&
        !answered(seen),
      seen,
    );
    await shots("loading");
    holdDish = false;
    for (const requestId of paused) await send("Fetch.continueRequest", { requestId });
    paused = [];
    const after = await until(answered);
    check("the dish replaces Loading… and the link stays", dishShown(after) && after.status.length === 0, after);
  }
  if (group === "missing") {
    check("no dish has the id used", sql(`select count(*) from dishes where id = ${NO_DISH};`) === "0", NO_DISH);
    for (const id of [String(NO_DISH), "abc"]) {
      await open(id);
      const seen = await until(answered);
      check(`/dishes/${id} shows the link, then the missing-dish alert`, alertOnly(seen, MISSING_TEXT), seen);
      await shots(`missing-${id}`);
    }
    const box = (await screen()).linkBox;
    const point = { x: box.x + box.width / 2, y: box.y + box.height / 2, button: "left", clickCount: 1 };
    await send("Input.dispatchMouseEvent", { type: "mousePressed", ...point });
    await send("Input.dispatchMouseEvent", { type: "mouseReleased", ...point });
    const after = await until(atHome);
    check("a click on Back to home from a missing dish opens the home page at /", atHome(after) && after.alert.length === 0, after);
  }
  if (group === "network") {
    failDish = true;
    await open(NO_DISH);
    const seen = await until(answered);
    check(`/dishes/${NO_DISH} with no answer shows the link, then the generic alert`, alertOnly(seen, GENERIC_TEXT), seen);
    await shots("network");
  }
} catch (e) {
  failed = true;
  log(`ERROR ${e.stack}`);
} finally {
  if (rowsInserted) {
    try {
      deleteRows();
    } catch (e) {
      failed = true;
      log(`ERROR temporary rows may remain: ${e.message}`);
    }
  }
  ws?.close();
  chrome.kill();
  await Promise.race([chromeGone, sleep(5000)]);
  rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
  log(failed ? "RESULT fail" : "RESULT pass");
}
process.exit(failed ? 1 : 0);
