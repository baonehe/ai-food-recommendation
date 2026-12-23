import "@testing-library/jest-dom/vitest";
import { readFileSync } from "node:fs";

import {
  onlineManager,
  QueryClient,
  QueryClientProvider,
} from "@tanstack/react-query";
import { act, cleanup, render, screen } from "@testing-library/react";
import { parse, print } from "graphql";
import { afterEach, beforeEach, expect, test, vi } from "vitest";

import type { DishQuery } from "../../../gql/graphql";
import Page from "./page";

const API_URL = "http://api.test/graphql";
const DISH_NAME = "Bún bò Huế";
const DOWN = "The database is unavailable. Try again in a moment.";
const GENERIC = "Something went wrong. Try again in a moment.";
const MISSING = "This dish does not exist.";

function dishReply(name: string, spiceLevel: number) {
  return { data: { dish: { name, spiceLevel } } } satisfies { data: DishQuery };
}

function respondWith(body: unknown) {
  const fetchMock = vi
    .fn()
    .mockResolvedValue({ json: () => Promise.resolve(body) });
  vi.stubGlobal("fetch", fetchMock);
  return fetchMock;
}

function refuseWith(code: string) {
  return () =>
    Promise.resolve({
      json: () =>
        Promise.resolve({
          data: { dish: null },
          errors: [{ message: "raw detail", extensions: { code } }],
        }),
    });
}

function loseConnection() {
  return Promise.reject(new Error("connection refused"));
}

async function renderPage(id = "7") {
  await act(async () => {
    render(
      <QueryClientProvider client={new QueryClient()}>
        <Page params={Promise.resolve({ id })} />
      </QueryClientProvider>,
    );
  });
}

async function expectOnlyAlert(text: string) {
  expect(await screen.findByRole("alert")).toHaveTextContent(text);
  expect(document.body.textContent).toBe(text);
}

beforeEach(() => {
  vi.stubEnv("NEXT_PUBLIC_API_URL", API_URL);
});

afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
  onlineManager.setOnline(true);
});

test.each([
  [0, "Spice level: not spicy"],
  [1, "Spice level: mild"],
  [2, "Spice level: medium"],
  [3, "Spice level: very spicy"],
])(
  "shows the name and the spice level in words for level %i",
  async (spiceLevel, line) => {
    respondWith(dishReply(DISH_NAME, spiceLevel));

    await renderPage();

    const heading = await screen.findByRole("heading", { level: 1 });
    expect(heading).toHaveTextContent(DISH_NAME);
    expect(heading).toHaveAttribute("lang", "vi");
    expect(screen.getByText(line)).toBeInTheDocument();
  },
);

test("announces Loading… as a status while the request is pending", async () => {
  vi.stubGlobal("fetch", vi.fn().mockReturnValue(new Promise(() => {})));

  await renderPage();

  expect(screen.getByRole("status")).toHaveTextContent("Loading…");
});

test("asks for the dish of the address with the Dish document that codegen typed", async () => {
  const fetchMock = respondWith(dishReply(DISH_NAME, 1));
  const document = readFileSync("src/graphql/dish.graphql", "utf8");

  await renderPage("42");
  await screen.findByRole("heading", { level: 1 });

  expect(fetchMock).toHaveBeenCalledTimes(1);
  const [url, init] = fetchMock.mock.calls[0] as [string, RequestInit];
  const { query, variables } = JSON.parse(init.body as string);
  expect(url).toBe(API_URL);
  expect(print(parse(query))).toBe(print(parse(document)));
  expect(variables).toEqual({ id: "42" });
});

test.each([
  ["DATABASE_UNAVAILABLE", refuseWith("DATABASE_UNAVAILABLE"), true, DOWN],
  ["an unknown code", refuseWith("SOMETHING_NEW"), true, GENERIC],
  ["no network", loseConnection, true, GENERIC],
  ["an offline browser", loseConnection, false, GENERIC],
])(
  "shows an alert and no dish when the request fails with %s",
  async (_label, implementation, online, text) => {
    onlineManager.setOnline(online);
    vi.stubGlobal("fetch", vi.fn(implementation));

    await renderPage();

    await expectOnlyAlert(text);
  },
);

test("shows the missing-dish text when no dish has the id", async () => {
  vi.stubGlobal("fetch", vi.fn(refuseWith("NOT_FOUND")));

  await renderPage("404");

  await expectOnlyAlert(MISSING);
});

test("shows the missing-dish text when the API refuses the id", async () => {
  vi.stubGlobal("fetch", vi.fn(refuseWith("BAD_REQUEST")));

  await renderPage("abc");

  await expectOnlyAlert(MISSING);
});

test("shows the generic text when no answer comes back for an invalid id", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));

  await renderPage("abc");

  await expectOnlyAlert(GENERIC);
});

test.each([
  ["a null dish", null],
  ["the level -1", { name: DISH_NAME, spiceLevel: -1 }],
  ["the level 4", { name: DISH_NAME, spiceLevel: 4 }],
  ["the level null", { name: DISH_NAME, spiceLevel: null }],
])(
  "shows an alert and no dish when the reply holds %s",
  async (_label, dish) => {
    respondWith({ data: { dish } });

    await renderPage();

    await expectOnlyAlert(GENERIC);
  },
);

test("shows a dish name that holds HTML as text", async () => {
  const name = "<img src=x onerror=alert(1)>";
  respondWith(dishReply(name, 1));

  await renderPage();

  const heading = await screen.findByRole("heading", { level: 1 });
  expect(heading.textContent).toBe(name);
  expect(document.querySelector("img")).toBeNull();
});
