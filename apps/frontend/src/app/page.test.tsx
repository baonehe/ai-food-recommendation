import "@testing-library/jest-dom/vitest";
import { readFileSync } from "node:fs";

import {
  focusManager,
  QueryClient,
  QueryClientProvider,
} from "@tanstack/react-query";
import { act, cleanup, render, screen, waitFor } from "@testing-library/react";
import { parse, print } from "graphql";
import { afterEach, beforeEach, expect, test, vi } from "vitest";

import type { AppInfoQuery } from "../gql/graphql";
import Page from "./page";
import Providers from "./providers";

const API_URL = "http://api.test/graphql";
const APP_INFO_RESPONSE = {
  data: {
    appInfo: { dbSchemaVersion: "1" },
    appName: "AI Food Recommendation",
  },
} satisfies { data: AppInfoQuery };

function renderPage(queryClient = new QueryClient()) {
  return render(
    <QueryClientProvider client={queryClient}>
      <Page />
    </QueryClientProvider>,
  );
}

function sentQuery(fetchMock: ReturnType<typeof vi.fn>): string {
  const init = fetchMock.mock.calls[0]?.[1] as RequestInit;
  return JSON.parse(init.body as string).query;
}

function respondWith(body: unknown) {
  const fetchMock = vi
    .fn()
    .mockResolvedValue({ json: () => Promise.resolve(body) });
  vi.stubGlobal("fetch", fetchMock);
  return fetchMock;
}

beforeEach(() => {
  vi.stubEnv("NEXT_PUBLIC_API_URL", API_URL);
});

afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
  focusManager.setFocused(undefined);
});

test("shows the schema version that appInfo returns", async () => {
  const fetchMock = respondWith(APP_INFO_RESPONSE);

  renderPage();

  expect(await screen.findByText("Schema version: 1")).toBeInTheDocument();
  expect(fetchMock).toHaveBeenCalledWith(
    API_URL,
    expect.objectContaining({ method: "POST" }),
  );
});

test("shows the app name directly above the schema version", async () => {
  respondWith(APP_INFO_RESPONSE);

  renderPage();

  const appName = await screen.findByText("App name: AI Food Recommendation");
  expect(appName.nextElementSibling).toBe(
    screen.getByText("Schema version: 1"),
  );
});

test("shows no app name while loading", () => {
  vi.stubGlobal("fetch", vi.fn().mockReturnValue(new Promise(() => {})));

  renderPage();

  expect(screen.getByRole("status")).toBeInTheDocument();
  expect(screen.queryByText(/App name/)).not.toBeInTheDocument();
});

test("shows no app name and a generic message when the response has no appName", async () => {
  respondWith({ data: { appInfo: { dbSchemaVersion: "1" } } });

  renderPage();

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
  expect(screen.queryByText(/App name/)).not.toBeInTheDocument();
});

test.each([
  ["unset", undefined],
  ["empty", ""],
])(
  "shows a generic message and sends no request when NEXT_PUBLIC_API_URL is %s",
  async (_label, value) => {
    const fetchMock = respondWith(APP_INFO_RESPONSE);
    vi.stubEnv("NEXT_PUBLIC_API_URL", value);

    renderPage();

    expect(await screen.findByRole("alert")).toHaveTextContent(
      "Something went wrong",
    );
    expect(fetchMock).not.toHaveBeenCalled();
  },
);

test("sends the AppInfo document that codegen typed", async () => {
  const fetchMock = respondWith(APP_INFO_RESPONSE);
  const document = readFileSync("src/graphql/app-info.graphql", "utf8");

  renderPage();
  await screen.findByText("Schema version: 1");

  expect(print(parse(sentQuery(fetchMock)))).toBe(print(parse(document)));
});

test("keeps the schema version when the window regains focus and the backend is down", async () => {
  const fetchMock = respondWith(APP_INFO_RESPONSE);
  renderPage();
  await screen.findByText("Schema version: 1");
  fetchMock.mockRejectedValue(new Error("connection refused"));

  await act(async () => {
    focusManager.setFocused(false);
    focusManager.setFocused(true);
    await new Promise((resolve) => setTimeout(resolve, 50));
  });

  expect(screen.getByText("Schema version: 1")).toBeInTheDocument();
  expect(fetchMock).toHaveBeenCalledTimes(1);
});

test("shows a generic message when the backend accepts the request and never answers", async () => {
  vi.useFakeTimers({ toFake: ["setTimeout", "clearTimeout"] });
  try {
    const fetchMock = vi.fn(
      (_url: string, init: RequestInit) =>
        new Promise((_resolve, reject) => {
          init.signal?.addEventListener("abort", () =>
            reject(new DOMException("aborted", "AbortError")),
          );
        }),
    );
    vi.stubGlobal("fetch", fetchMock);

    renderPage();
    expect(screen.getByText("Loading…")).toBeInTheDocument();
    await act(async () => {
      await vi.advanceTimersByTimeAsync(30_000);
    });

    expect(screen.getByRole("alert")).toHaveTextContent("Something went wrong");
  } finally {
    vi.useRealTimers();
  }
});

test("announces Loading… as a status while the request is pending", () => {
  vi.stubGlobal("fetch", vi.fn().mockReturnValue(new Promise(() => {})));

  renderPage();

  expect(screen.getByRole("status")).toHaveTextContent("Loading…");
});

test("renders the schema version under the app's Providers", async () => {
  respondWith(APP_INFO_RESPONSE);

  render(
    <Providers>
      <Page />
    </Providers>,
  );

  expect(await screen.findByText("Schema version: 1")).toBeInTheDocument();
});

test("fetches appInfo once when two pages share a query client", async () => {
  const fetchMock = respondWith(APP_INFO_RESPONSE);
  const queryClient = new QueryClient();

  renderPage(queryClient);
  renderPage(queryClient);

  await waitFor(() =>
    expect(screen.getAllByText("Schema version: 1")).toHaveLength(2),
  );
  expect(screen.getAllByText("App name: AI Food Recommendation")).toHaveLength(
    2,
  );
  expect(fetchMock).toHaveBeenCalledTimes(1);
});

test("shows a message written from the error code and no raw error text", async () => {
  respondWith({
    data: null,
    errors: [
      { message: "raw detail", extensions: { code: "DATABASE_UNAVAILABLE" } },
    ],
  });

  renderPage();

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "The database is unavailable",
  );
  expect(screen.queryByText(/raw detail/)).not.toBeInTheDocument();
  expect(screen.queryByText(/App name/)).not.toBeInTheDocument();
});

test("shows a generic message when the request itself fails", async () => {
  vi.stubGlobal(
    "fetch",
    vi.fn().mockRejectedValue(new Error("connection refused")),
  );

  renderPage();

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
  expect(screen.queryByText(/connection refused/)).not.toBeInTheDocument();
});

test("shows a generic message when the response body is JSON null", async () => {
  respondWith(null);

  renderPage();

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
});

test("shows a generic message when appInfo is null and no errors come back", async () => {
  respondWith({ data: { appInfo: null } });

  renderPage();

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
});

test("shows a generic message when appInfo holds only the old schemaVersion field", async () => {
  respondWith({ data: { appInfo: { schemaVersion: "1" } } });

  renderPage();

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
});

test("shows the generic message for an error code that is an object property name", async () => {
  respondWith({
    data: null,
    errors: [{ message: "raw detail", extensions: { code: "constructor" } }],
  });

  renderPage();

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
});
