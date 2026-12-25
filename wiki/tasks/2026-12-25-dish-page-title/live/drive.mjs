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

const [project, out, origin, mode] = process.argv.slice(2);
if (!["dev", "production"].includes(mode)) {
  console.error("usage: drive.mjs <project> <out> <origin> <dev|production>");
  process.exit(2);
}
mkdirSync(out, { recursive: true });
const logFile = join(out, `${mode}.log`);
writeFileSync(logFile, "");
const log = (message) => {
  const line = `${new Date().toISOString()} ${message}`;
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
const FIRST = [990010, "Phở bò"];
const SECOND = [990011, "Bún chả"];
const NO_DISH = 990099;
const PLAIN = "baozi-food";
const titleOf = (name) => `${name} · ${PLAIN}`;
const countRows = () =>
  sql(
    `select (select count(*) from dishes where restaurant_id = ${RESTAURANT}) + (select count(*) from restaurants where id = ${RESTAURANT});`,
  );

const profile = mkdtempSync(join(tmpdir(), "dish-title-chrome-"));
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
const chromeGone = new Promise((r) => chrome.once("exit", r));
const sockets = [];
let rowsInserted = false;
try {
  if (mode === "dev") {
    if (countRows() !== "0") throw new Error("the temporary ids are taken");
    sql(
      `begin;
insert into restaurants (id, code, name, address, ward, style, hours_known) values (${RESTAURANT}, 'tmp-dish-title', 'tmp-dish-title', 'tmp', 'tmp', 'tmp', false);
insert into dishes (id, restaurant_id, name, dish_type, vegetarian, spice_level) values ${[FIRST, SECOND].map(([id, name]) => `(${id}, ${RESTAURANT}, '${name}', 'tmp', false, 1)`).join(", ")};
commit;`,
    );
    rowsInserted = true;
    log(`inserted temporary rows, count=${countRows()}`);
  }

  const portFile = join(profile, "DevToolsActivePort");
  for (let i = 0; i < 100 && !existsSync(portFile); i++) await sleep(100);
  await sleep(200);
  const port = readFileSync(portFile, "utf8").split("\n")[0];

  const newTab = async () => {
    const target = await (
      await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, {
        method: "PUT",
      })
    ).json();
    const ws = new WebSocket(target.webSocketDebuggerUrl);
    sockets.push(ws);
    await new Promise((r) => (ws.onopen = r));
    let nextId = 0;
    const pending = new Map();
    ws.onmessage = (event) => {
      const message = JSON.parse(event.data);
      if (message.id) {
        pending.get(message.id)(message);
        pending.delete(message.id);
      }
    };
    const send = (method, params = {}) =>
      new Promise((r) => {
        pending.set(++nextId, r);
        ws.send(JSON.stringify({ id: nextId, method, params }));
      });
    const evaluate = async (expression) =>
      (await send("Runtime.evaluate", { expression, returnByValue: true }))
        .result.result?.value;
    const seen = () =>
      evaluate(`({
        path: location.pathname,
        title: document.title,
        titles: [...document.querySelectorAll("title")].map((e) => e.textContent),
        heading: document.querySelector("h1")?.textContent ?? null,
        alert: [...document.querySelectorAll("p[role=alert]")].map((e) => e.textContent),
      })`);
    const until = async (ready) => {
      const from = Date.now();
      let state = await seen();
      while (!ready(state) && Date.now() - from < 60_000) {
        await sleep(100);
        state = await seen();
      }
      return state;
    };
    const holds = async (name, ready, title) => {
      const first = await until(ready);
      const samples = [];
      for (let i = 0; i < 30; i++) {
        await sleep(100);
        samples.push((await seen()).title);
      }
      const last = await seen();
      check(
        name,
        ready(last) && last.title === title && samples.every((s) => s === title),
        { first: first.title, ...last, distinct: [...new Set(samples)] },
      );
    };
    await send("Page.enable");
    await send("Runtime.enable");
    return { send, evaluate, holds };
  };

  const shows = (name) => (s) => s.heading === name;
  const one = await newTab();
  await one.send("Page.navigate", { url: `${origin}/dishes/${FIRST[0]}` });
  await one.holds("dish page, an existing dish", shows(FIRST[1]), titleOf(FIRST[1]));
  const two = await newTab();
  await two.send("Page.navigate", { url: `${origin}/dishes/${SECOND[0]}` });
  await two.holds("dish page, a second dish in a second tab", shows(SECOND[1]), titleOf(SECOND[1]));

  await one.evaluate("window.sameDocument = true");
  await one.evaluate(`document.querySelector('a[href="/"]').click()`);
  await one.holds(
    "dish page, Back to home",
    (s) => s.path === "/" && s.heading !== FIRST[1],
    PLAIN,
  );
  await one.evaluate("history.back()");
  await one.holds(
    "dish page, Back to home then browser Back",
    shows(FIRST[1]),
    titleOf(FIRST[1]),
  );
  await one.evaluate("history.forward()");
  await one.holds(
    "dish page, browser Forward to the home page",
    (s) => s.path === "/" && s.heading !== FIRST[1],
    PLAIN,
  );
  await one.evaluate("history.back()");
  await one.holds(
    "dish page, browser Back after Forward",
    shows(FIRST[1]),
    titleOf(FIRST[1]),
  );
  check(
    "the moves were made inside one document",
    (await one.evaluate("window.sameDocument")) === true,
    true,
  );

  const three = await newTab();
  await three.send("Page.navigate", { url: `${origin}/dishes/${NO_DISH}` });
  await three.holds(
    "dish page, a dish that does not exist",
    (s) => s.alert[0] === "This dish does not exist.",
    PLAIN,
  );
} catch (error) {
  failed = true;
  log(`ERROR ${error.stack}`);
} finally {
  if (rowsInserted) {
    sql(
      `begin; delete from dishes where restaurant_id = ${RESTAURANT}; delete from restaurants where id = ${RESTAURANT} and code = 'tmp-dish-title'; commit;`,
    );
    const left = countRows();
    check("temporary rows deleted", left === "0", left);
  }
  for (const ws of sockets) ws.close();
  chrome.kill();
  await Promise.race([chromeGone, sleep(5000)]);
  rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
  log(failed ? "RESULT fail" : "RESULT pass");
}
process.exit(failed ? 1 : 0);
