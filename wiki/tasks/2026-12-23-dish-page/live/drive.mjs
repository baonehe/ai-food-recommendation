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
const GROUPS = ["levels", "loading", "missing", "network", "database"];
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
const compose = (...a) =>
  execFileSync("docker", ["compose", ...a], { cwd: project, stdio: "pipe" }).toString();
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
const DISHES = [
  [990010, "Phở bò tái", 0, "Spice level: not spicy"],
  [990011, "Bún chả Hà Nội", 1, "Spice level: mild"],
  [990012, "Bún bò Huế", 2, "Spice level: medium"],
  [990013, "<img src=x onerror=alert(1)> Mì cay", 3, "Spice level: very spicy"],
];
const NO_DISH = 990099;
const MISSING_TEXT = "This dish does not exist.";
const GENERIC_TEXT = "Something went wrong. Try again in a moment.";
const DOWN_TEXT = "The database is unavailable. Try again in a moment.";
const countRows = () =>
  sql(
    `select (select count(*) from dishes where restaurant_id = ${RESTAURANT}) + (select count(*) from restaurants where id = ${RESTAURANT});`,
  );
const insertRows = () => {
  sql(
    `begin;
insert into restaurants (id, code, name, address, ward, style, hours_known) values (${RESTAURANT}, 'tmp-dish-page', 'tmp-dish-page', 'tmp', 'tmp', 'tmp', false);
insert into dishes (id, restaurant_id, name, dish_type, vegetarian, spice_level) values ${DISHES.map(([id, name, level]) => `(${id}, ${RESTAURANT}, '${name}', 'tmp', false, ${level})`).join(", ")};
commit;`,
  );
  log(`inserted temporary rows, count=${countRows()}`);
};
const deleteRows = () => {
  sql(
    `begin; delete from dishes where restaurant_id = ${RESTAURANT}; delete from restaurants where id = ${RESTAURANT} and code = 'tmp-dish-page'; commit;`,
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
let databaseStopped = false;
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
  let dialogs = 0;
  const variablesSent = [];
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
    if (m.method === "Page.javascriptDialogOpening") {
      dialogs++;
      send("Page.handleJavaScriptDialog", { accept: true });
    }
    if (m.method === "Fetch.requestPaused") {
      const body = p.request.postData ?? "";
      const isDish = p.request.method === "POST" && body.includes("query Dish(");
      if (isDish) variablesSent.push(JSON.parse(body).variables);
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
      const own = (selector) => [...document.querySelectorAll(selector)].filter((e) => !e.closest('footer, next-route-announcer'));
      const heading = own('h1')[0];
      return {
        heading: heading?.textContent ?? null,
        lang: heading?.lang ?? null,
        level: own('p').map((e) => e.textContent).find((t) => t.startsWith('Spice level:')) ?? null,
        status: own('[role=status]').map((e) => e.textContent),
        alert: own('[role=alert]').map((e) => e.textContent),
        images: own('img').length,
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
  const open = (id) => send("Page.navigate", { url: `${origin}/dishes/${id}` });
  const shots = async (name) => {
    for (const width of [375, 1280]) {
      await send("Emulation.setDeviceMetricsOverride", {
        width,
        height: 700,
        deviceScaleFactor: 1,
        mobile: false,
      });
      const overflow = await evaluate(
        "document.documentElement.scrollWidth > document.documentElement.clientWidth",
      );
      check(`${name} at ${width}px does not scroll sideways`, overflow === false, { overflow });
      const { result } = await send("Page.captureScreenshot", { format: "png" });
      writeFileSync(join(out, `${name}-${width}.png`), Buffer.from(result.data, "base64"));
    }
  };
  const alertOnly = (s, text) =>
    s.alert.length === 1 &&
    s.alert[0] === text &&
    s.heading === null &&
    s.level === null &&
    s.status.length === 0;

  await send("Page.enable");
  await send("Runtime.enable");
  await send("Fetch.enable", { patterns: [{ urlPattern: "*/graphql" }] });

  if (group === "levels" || group === "loading") {
    rowsInserted = true;
    insertRows();
  }
  if (group === "levels") {
    for (const [id, name, , line] of DISHES) {
      await open(id);
      const seen = await until(answered);
      check(
        `/dishes/${id} shows its name and "${line}"`,
        seen.heading === name &&
          seen.lang === "vi" &&
          seen.level === line &&
          seen.alert.length === 0 &&
          seen.images === 0,
        seen,
      );
      await shots(`level-${id}`);
    }
    check(
      "the id of the address is the id sent",
      DISHES.every(([id]) => variablesSent.some((v) => v.id === String(id))),
      variablesSent,
    );
    check("no script of a dish name ran", dialogs === 0, dialogs);
  }
  if (group === "loading") {
    holdDish = true;
    await open(DISHES[1][0]);
    for (let i = 0; i < 600 && paused.length === 0; i++) await sleep(100);
    const seen = await until((s) => s.status.length > 0);
    check(
      "a pending request shows Loading… as a status",
      paused.length > 0 &&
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
    check("the dish replaces Loading… once the answer comes", after.heading === DISHES[1][1] && after.status.length === 0, after);
  }
  if (group === "missing") {
    check("no dish has the id used", sql(`select count(*) from dishes where id = ${NO_DISH};`) === "0", NO_DISH);
    for (const id of [String(NO_DISH), "abc", "0", "05", "9223372036854775808"]) {
      await open(id);
      const seen = await until(answered);
      check(`/dishes/${id} shows the missing-dish text`, alertOnly(seen, MISSING_TEXT), seen);
      await shots(`missing-${id}`);
    }
  }
  if (group === "network") {
    failDish = true;
    for (const id of [String(NO_DISH), "abc"]) {
      await open(id);
      const seen = await until(answered);
      check(`/dishes/${id} with no answer shows the generic text`, alertOnly(seen, GENERIC_TEXT), seen);
      await shots(`network-${id}`);
    }
  }
  if (group === "database") {
    databaseStopped = true;
    compose("stop", "db");
    log("database stopped");
    await open(NO_DISH);
    const seen = await until(answered);
    check("a stopped database shows the database text", alertOnly(seen, DOWN_TEXT), seen);
    await shots("database-down");
  }
} catch (e) {
  failed = true;
  log(`ERROR ${e.stack}`);
} finally {
  if (databaseStopped) {
    compose("start", "db");
    let ready = false;
    for (let i = 0; i < 120 && !ready; i++) {
      try {
        ready = sql("select 1;") === "1";
      } catch {
        await sleep(500);
      }
    }
    check("the database runs again", ready, ready);
  }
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
