import { spawn, execFileSync } from "node:child_process";
import {
  appendFileSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [project, out, url] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const logFile = join(out, "drive.log");
writeFileSync(logFile, "");
const t0 = Date.now();
const log = (m) => {
  const line = `${new Date().toISOString()} +${((Date.now() - t0) / 1000).toFixed(1)}s ${m}`;
  console.log(line);
  appendFileSync(logFile, line + "\n");
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const compose = (...a) =>
  execFileSync("docker", ["compose", ...a], { cwd: project, stdio: "pipe" }).toString();

const profile = mkdtempSync(join(tmpdir(), "rq-chrome-"));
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
const portFile = join(profile, "DevToolsActivePort");
for (let i = 0; i < 100 && !existsSync(portFile); i++) await sleep(100);
await sleep(200);
const port = readFileSync(portFile, "utf8").split("\n")[0];
const targets = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
const page = targets.find((p) => p.type === "page");
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));

let id = 0;
let navigations = 0;
const pending = new Map();
const checks = [];
ws.onmessage = (e) => {
  const m = JSON.parse(e.data);
  if (m.id) {
    pending.get(m.id)(m);
    pending.delete(m.id);
    return;
  }
  const p = m.params;
  if (
    m.method === "Network.requestWillBeSent" &&
    p.request.method === "POST" &&
    (p.request.postData ?? "").includes("databaseReachable")
  ) {
    const gap = checks.length ? ` gap=${(p.timestamp - checks.at(-1).start).toFixed(1)}s` : "";
    checks.push({ id: p.requestId, start: p.timestamp });
    log(`check ${checks.length} started${gap}`);
  }
  const check = checks.find((c) => c.id === p?.requestId);
  if (check && ["Network.loadingFinished", "Network.loadingFailed"].includes(m.method)) {
    check.end = Date.now();
    const result = m.method === "Network.loadingFailed" ? `failed ${p.errorText}` : "finished";
    log(`check ${checks.indexOf(check) + 1} ${result}`);
  }
  if (m.method === "Page.frameNavigated" && !p.frame.parentId) navigations++;
  if (m.method === "Runtime.exceptionThrown") log(`console exception: ${p.exceptionDetails.text}`);
  if (m.method === "Runtime.consoleAPICalled" && p.type === "error")
    log(`console error: ${p.args.map((a) => a.value ?? a.description).join(" ")}`);
  if (m.method === "Log.entryAdded" && p.entry.level === "error")
    log(`browser log error: ${p.entry.text}`);
};
const send = (method, params = {}) =>
  new Promise((r) => {
    pending.set(++id, r);
    ws.send(JSON.stringify({ id, method, params }));
  });
const evaluate = async (expression) =>
  (await send("Runtime.evaluate", { expression, returnByValue: true })).result.result.value;
const status = () => evaluate(`document.querySelector('footer [role=status]')?.textContent`);
const shot = async (name) => {
  const { result } = await send("Page.captureScreenshot", { format: "png" });
  writeFileSync(join(out, name), Buffer.from(result.data, "base64"));
};
const resize = (width) =>
  send("Emulation.setDeviceMetricsOverride", {
    width,
    height: 700,
    deviceScaleFactor: 1,
    mobile: false,
  });
const until = async (text, from, limit) => {
  while (Date.now() - from < limit * 1000) {
    if ((await status()) === text) return (Date.now() - from) / 1000;
    await sleep(100);
  }
  return null;
};
let failed = false;
const verdict = (name, seconds, limit) => {
  const ok = seconds !== null && seconds <= limit;
  failed ||= !ok;
  const seen = seconds === null ? "not seen" : `${seconds.toFixed(1)}s`;
  log(`${ok ? "PASS" : "FAIL"} ${name}: ${seen} (limit ${limit}s)`);
};
const settled = async () => {
  while (!checks.at(-1)?.end) await sleep(50);
};

const UP = "Cơ sở dữ liệu: hoạt động";
const DOWN = "Cơ sở dữ liệu: mất kết nối";
const GONE = "Không liên lạc được máy chủ";
try {
  await send("Page.enable");
  await send("Network.enable");
  await send("Runtime.enable");
  await send("Log.enable");
  await send("Page.navigate", { url });
  verdict("AC4 footer up", await until(UP, Date.now(), 60), 60);
  const body = await evaluate("document.body.innerText");
  const schema = /Schema version:\s*\S+/.exec(body)?.[0];
  failed ||= !schema;
  log(`${schema ? "PASS" : "FAIL"} AC4 home page: ${schema ?? body}`);
  await evaluate("window.__sameTab = true");
  log(`visibility=${await evaluate("document.visibilityState")} navigations=${navigations}`);
  await resize(375);
  await shot("home-375.png");
  await resize(1280);
  await shot("home-1280.png");

  await settled();
  let from = Date.now();
  compose("stop", "db");
  log(`db stopped, command took ${((Date.now() - from) / 1000).toFixed(1)}s`);
  verdict("AC5 footer down after Postgres stop", await until(DOWN, from, 90), 70);
  await shot("footer-down.png");

  await settled();
  from = Date.now();
  compose("start", "db");
  for (;;) {
    try {
      compose("exec", "-T", "db", "sh", "-c", 'pg_isready -h 127.0.0.1 -U "$POSTGRES_USER"');
      break;
    } catch {
      if (Date.now() - from > 60_000) throw new Error("db did not come back");
      await sleep(200);
    }
  }
  log(`db accepts connections after ${((Date.now() - from) / 1000).toFixed(1)}s`);
  verdict("AC5 footer up after Postgres accepts connections", await until(UP, Date.now(), 90), 70);
  await shot("footer-up-again.png");

  await settled();
  from = Date.now();
  compose("stop", "backend");
  log(`backend stopped, command took ${((Date.now() - from) / 1000).toFixed(1)}s`);
  verdict("AC6 footer unreachable after backend stop", await until(GONE, from, 90), 70);
  await shot("footer-unreachable.png");
  const same = await evaluate("window.__sameTab === true");
  failed ||= !same || navigations !== 1;
  log(
    `same tab never reloaded=${same} navigations=${navigations} visibility=${await evaluate("document.visibilityState")}`,
  );
} catch (e) {
  failed = true;
  log(`ERROR ${e.stack}`);
} finally {
  compose("start", "db", "backend");
  ws.close();
  chrome.kill();
  log(failed ? "RESULT fail" : "RESULT pass");
}
process.exit(failed ? 1 : 0);
