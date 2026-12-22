import "@testing-library/jest-dom/vitest";
import { readFileSync } from "node:fs";

import { focusManager, onlineManager } from "@tanstack/react-query";
import { act, cleanup, render, screen } from "@testing-library/react";
import { parse, print } from "graphql";
import { afterEach, beforeEach, expect, test, vi } from "vitest";

import type { DatabaseStatusQuery } from "../gql/graphql";
import DatabaseStatusFooter from "./database-status-footer";
import Providers from "./providers";

const API_URL = "http://api.test/graphql";
const LOADING = "Đang kiểm tra…";
const UP = "Cơ sở dữ liệu: hoạt động";
const DOWN = "Cơ sở dữ liệu: mất kết nối";
const UNREACHABLE = "Không liên lạc được máy chủ";

function reply(body: unknown) {
  return () => Promise.resolve({ json: () => Promise.resolve(body) });
}

function answer(databaseReachable: boolean) {
  return reply({
    data: { databaseReachable },
  } satisfies { data: DatabaseStatusQuery });
}

function neverAnswer(_url: string, init: RequestInit) {
  return new Promise((_resolve, reject) => {
    init.signal?.addEventListener("abort", () =>
      reject(new DOMException("aborted", "AbortError")),
    );
  });
}

function refuse() {
  return Promise.reject(new Error("connection refused"));
}

function stubFetch(
  implementation: (url: string, init: RequestInit) => unknown,
) {
  const fetchMock = vi.fn(implementation);
  vi.stubGlobal("fetch", fetchMock);
  return fetchMock;
}

function renderFooter() {
  return render(
    <Providers>
      <DatabaseStatusFooter />
    </Providers>,
  );
}

async function advance(ms: number) {
  await act(async () => {
    await vi.advanceTimersByTimeAsync(ms);
  });
}

function slowly(ms: number, response: () => unknown) {
  return () =>
    new Promise((resolve) => setTimeout(() => resolve(response()), ms));
}

async function showTab(state: DocumentVisibilityState) {
  Object.defineProperty(document, "visibilityState", {
    configurable: true,
    get: () => state,
  });
  await act(async () => {
    document.dispatchEvent(new Event("visibilitychange", { bubbles: true }));
    await vi.advanceTimersByTimeAsync(0);
  });
}

beforeEach(() => {
  vi.useFakeTimers({
    toFake: [
      "setTimeout",
      "clearTimeout",
      "setInterval",
      "clearInterval",
      "Date",
    ],
  });
  vi.stubEnv("NEXT_PUBLIC_API_URL", API_URL);
});

afterEach(() => {
  cleanup();
  vi.useRealTimers();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
  onlineManager.setOnline(true);
  focusManager.setFocused(undefined);
  Reflect.deleteProperty(document, "visibilityState");
});

test("shows checking and then the database as working", async () => {
  const fetchMock = stubFetch(answer(true));
  const document = readFileSync("src/graphql/database-status.graphql", "utf8");

  renderFooter();
  expect(screen.getByText(LOADING)).toBeInTheDocument();
  await advance(0);

  expect(screen.getByText(UP)).toBeInTheDocument();
  expect(fetchMock).toHaveBeenCalledTimes(1);
  const init = fetchMock.mock.calls[0]![1];
  expect(print(parse(JSON.parse(init.body as string).query))).toBe(
    print(parse(document)),
  );
});

test("shows the database as disconnected when databaseReachable is false", async () => {
  stubFetch(answer(false));

  renderFooter();
  await advance(0);

  expect(screen.getByText(DOWN)).toBeInTheDocument();
});

test.each([
  [
    "a GraphQL error",
    reply({ data: null, errors: [{ message: "raw detail" }] }),
    true,
  ],
  ["a failed request", refuse, true],
  ["no answer in 10 seconds", neverAnswer, true],
  ["an offline browser", refuse, false],
  [
    "a null databaseReachable",
    reply({ data: { databaseReachable: null } }),
    true,
  ],
  ["a missing databaseReachable", reply({ data: {} }), true],
])(
  "shows the server as unreachable after one attempt: %s",
  async (_label, implementation, online) => {
    onlineManager.setOnline(online);
    const fetchMock = stubFetch(implementation);

    renderFooter();
    await advance(10_001);

    expect(screen.getByText(UNREACHABLE)).toBeInTheDocument();
    expect(screen.queryByText(/raw detail/)).not.toBeInTheDocument();
    expect(fetchMock).toHaveBeenCalledTimes(1);
  },
);

test("shows the server as unreachable and sends nothing when the API URL is unset", async () => {
  vi.stubEnv("NEXT_PUBLIC_API_URL", undefined);
  const fetchMock = stubFetch(answer(true));

  renderFooter();
  await advance(0);

  expect(screen.getByText(UNREACHABLE)).toBeInTheDocument();
  expect(fetchMock).not.toHaveBeenCalled();
});

test("starts a check 60 seconds after the previous one started when checks take 8 seconds", async () => {
  const starts: number[] = [];
  stubFetch(() => {
    starts.push(Date.now());
    return slowly(8_000, answer(true))();
  });

  renderFooter();
  await advance(200_000);

  expect(starts.map((start) => start - starts[0]!)).toEqual([
    0, 60_000, 120_000, 180_000,
  ]);
});

test("keeps the last status during a check and then follows the database down and up again", async () => {
  let reachable = true;
  stubFetch(slowly(8_000, () => answer(reachable)()));

  renderFooter();
  await advance(8_001);
  expect(screen.getByText(UP)).toBeInTheDocument();

  reachable = false;
  await advance(55_000);
  expect(screen.getByText(UP)).toBeInTheDocument();
  await advance(5_000);
  expect(screen.getByText(DOWN)).toBeInTheDocument();

  reachable = true;
  await advance(60_000);
  expect(screen.getByText(UP)).toBeInTheDocument();
});

test.each([
  ["a working database", answer(true), UP],
  ["an unreachable server", refuse, UNREACHABLE],
])(
  "checks at once on return to a tab hidden for more than 60 seconds: %s",
  async (_label, implementation, text) => {
    const fetchMock = stubFetch(answer(false));
    renderFooter();
    await advance(0);

    await showTab("hidden");
    await advance(150_000);
    expect(fetchMock).toHaveBeenCalledTimes(1);
    fetchMock.mockImplementation(implementation);
    await showTab("visible");

    expect(fetchMock).toHaveBeenCalledTimes(2);
    expect(screen.getByText(text)).toBeInTheDocument();
  },
);

test("waits for the cycle on return to a tab hidden for less than 60 seconds", async () => {
  const fetchMock = stubFetch(answer(true));
  renderFooter();
  await advance(0);

  await showTab("hidden");
  await advance(30_000);
  await showTab("visible");
  await showTab("hidden");
  await showTab("visible");
  expect(fetchMock).toHaveBeenCalledTimes(1);
  await advance(30_000);

  expect(fetchMock).toHaveBeenCalledTimes(2);
});

async function answerAfterClockJump(clockJump: number) {
  let finish = () => {};
  const fetchMock = stubFetch(
    () =>
      new Promise((resolve) => {
        finish = () => resolve(answer(true)());
      }),
  );
  renderFooter();
  await advance(0);
  vi.setSystemTime(Date.now() + clockJump);
  finish();
  return fetchMock;
}

test("checks again 1 second after a check that was held longer than 60 seconds", async () => {
  const fetchMock = await answerAfterClockJump(120_000);

  await advance(999);
  expect(screen.getByText(UP)).toBeInTheDocument();
  expect(fetchMock).toHaveBeenCalledTimes(1);
  await advance(1);

  expect(fetchMock).toHaveBeenCalledTimes(2);
});

test("waits no longer than 60 seconds after a clock set back during a check", async () => {
  const fetchMock = await answerAfterClockJump(-3_600_000);

  await advance(59_999);
  expect(screen.getByText(UP)).toBeInTheDocument();
  expect(fetchMock).toHaveBeenCalledTimes(1);
  await advance(1);

  expect(fetchMock).toHaveBeenCalledTimes(2);
});

test("announces a changed status politely in Vietnamese", async () => {
  let reachable = true;
  stubFetch(() => answer(reachable)());
  renderFooter();
  await advance(0);
  const liveRegion = screen.getByRole("status");
  expect(screen.getByRole("contentinfo")).toHaveAttribute("lang", "vi");
  expect(liveRegion).toHaveTextContent(UP);
  expect(liveRegion).not.toHaveAttribute("aria-live", "assertive");

  reachable = false;
  await advance(60_001);

  expect(screen.getByRole("status")).toBe(liveRegion);
  expect(liveRegion).toHaveTextContent(DOWN);
});

test("changes nothing in the live region when the status stays the same", async () => {
  const fetchMock = stubFetch(answer(true));
  renderFooter();
  await advance(0);
  const changes: MutationRecord[] = [];
  const observer = new MutationObserver((records) => changes.push(...records));
  observer.observe(screen.getByRole("status"), {
    attributes: true,
    characterData: true,
    childList: true,
    subtree: true,
  });

  await advance(180_001);
  changes.push(...observer.takeRecords());
  observer.disconnect();

  expect(fetchMock).toHaveBeenCalledTimes(4);
  expect(changes).toEqual([]);
});
