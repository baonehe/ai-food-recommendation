import { afterEach, beforeEach, expect, test, vi } from "vitest";

import { TypedDocumentString } from "../gql/graphql";
import { request } from "./graphql-client";

const API_URL = "http://api.test/graphql";
const SLOW_ANSWER_MS = 15_000;
const HEALTH = new TypedDocumentString<
  { health: string },
  Record<string, never>
>("{ health }");
const APP_META = new TypedDocumentString<
  { appMeta: string | null },
  { key: string }
>("query AppMeta($key: String!) { appMeta(key: $key) }");

function answerAfter(delayMs: number, body: unknown) {
  vi.stubGlobal(
    "fetch",
    (_url: string, init: RequestInit) =>
      new Promise((resolve, reject) => {
        const timer = setTimeout(
          () => resolve({ json: () => Promise.resolve(body) }),
          delayMs,
        );
        init.signal?.addEventListener("abort", () => {
          clearTimeout(timer);
          reject(new DOMException("aborted", "AbortError"));
        });
      }),
  );
}

beforeEach(() => {
  vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout"] });
  vi.stubEnv("NEXT_PUBLIC_API_URL", API_URL);
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
});

test("posts the document's text and its variables", async () => {
  const fetchMock = vi.fn().mockResolvedValue({
    json: () => Promise.resolve({ data: { appMeta: "1" } }),
  });
  vi.stubGlobal("fetch", fetchMock);

  const result = await request(APP_META, { key: "schema_version" });

  expect(result).toEqual({ data: { appMeta: "1" } });
  const [url, init] = fetchMock.mock.calls[0] as [string, RequestInit];
  expect(url).toBe(API_URL);
  expect(init.method).toBe("POST");
  expect(JSON.parse(init.body as string)).toEqual({
    query: "query AppMeta($key: String!) { appMeta(key: $key) }",
    variables: { key: "schema_version" },
  });
});

test("waits for a slow answer when the caller allows a longer timeout", async () => {
  answerAfter(SLOW_ANSWER_MS, { data: { health: "ok" } });

  const pending = request(HEALTH, {}, { timeoutMs: 30_000 });
  await vi.advanceTimersByTimeAsync(SLOW_ANSWER_MS);

  await expect(pending).resolves.toEqual({ data: { health: "ok" } });
});

test("gives up after ten seconds when the caller sets no timeout", async () => {
  answerAfter(SLOW_ANSWER_MS, { data: { health: "ok" } });

  const pending = request(HEALTH, {});
  await vi.advanceTimersByTimeAsync(SLOW_ANSWER_MS);

  await expect(pending).resolves.toEqual({ code: "NETWORK_ERROR" });
});

test("gives up when the answer is slower than the caller's timeout", async () => {
  answerAfter(SLOW_ANSWER_MS, { data: { health: "ok" } });

  const pending = request(HEALTH, {}, { timeoutMs: 12_000 });
  await vi.advanceTimersByTimeAsync(SLOW_ANSWER_MS);

  await expect(pending).resolves.toEqual({ code: "NETWORK_ERROR" });
});
