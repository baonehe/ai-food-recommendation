import "@testing-library/jest-dom/vitest";
import { readFileSync } from "node:fs";

import {
  focusManager,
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

async function renderPage(id = "7", client = new QueryClient()) {
  await act(async () => {
    render(
      <QueryClientProvider client={client}>
        <Page params={Promise.resolve({ id })} />
      </QueryClientProvider>,
    );
  });
}

function expectOneHomeLink() {
  const links = screen.getAllByRole("link");
  expect(links).toHaveLength(1);
  expect(links[0]).toHaveAccessibleName("Back to home");
  expect(links[0]).toHaveAttribute("href", "/");
}

async function expectOnlyAlert(text: string) {
  expect((await screen.findByRole("alert")).textContent).toBe(text);
  expectOneHomeLink();
  expect(document.body.textContent).toBe(`Back to home${text}`);
}

beforeEach(() => {
  vi.stubEnv("NEXT_PUBLIC_API_URL", API_URL);
  document.head.innerHTML = "<title>baozi-food</title>";
});

afterEach(() => {
  cleanup();
  document.head.innerHTML = "";
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
  onlineManager.setOnline(true);
  focusManager.setFocused(undefined);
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

test("shows one Back to home link to the home page beside the dish", async () => {
  respondWith(dishReply(DISH_NAME, 1));

  await renderPage();

  const heading = await screen.findByRole("heading", { level: 1 });
  expectOneHomeLink();
  expect(document.body.textContent).toBe(
    `Back to home${DISH_NAME}Spice level: mild`,
  );
  expect(heading).toHaveTextContent(DISH_NAME);
});

test("announces Loading… as a status while the request is pending", async () => {
  vi.stubGlobal("fetch", vi.fn().mockReturnValue(new Promise(() => {})));

  await renderPage();

  expect(screen.getByRole("status")).toHaveTextContent("Loading…");
});

test("shows the Back to home link outside the status while the request is pending", async () => {
  vi.stubGlobal("fetch", vi.fn().mockReturnValue(new Promise(() => {})));

  await renderPage();

  expect(screen.getByRole("status").textContent).toBe("Loading…");
  expectOneHomeLink();
  expect(document.body.textContent).toBe("Back to homeLoading…");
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

test.each([
  ["the request failed", loseConnection],
  ["the API refused the id", refuseWith("NOT_FOUND")],
  [
    "the reply held a null dish",
    () =>
      Promise.resolve({
        json: () => Promise.resolve({ data: { dish: null } }),
      }),
  ],
])(
  "asks again when the visitor comes back to a dish page after %s",
  async (_label, implementation) => {
    const client = new QueryClient();
    vi.stubGlobal("fetch", vi.fn(implementation));
    await renderPage("7", client);
    await screen.findByRole("alert");
    cleanup();
    const fetchMock = respondWith(dishReply(DISH_NAME, 1));

    await renderPage("7", client);

    const heading = await screen.findByRole("heading", { level: 1 });
    expect(heading).toHaveTextContent(DISH_NAME);
    expect(screen.queryByRole("alert")).toBeNull();
    expect(fetchMock).toHaveBeenCalledTimes(1);
  },
);

test("shows Loading… and no old alert while it asks again after a failure", async () => {
  const client = new QueryClient();
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage("7", client);
  await screen.findByRole("alert");
  cleanup();
  vi.stubGlobal("fetch", vi.fn().mockReturnValue(new Promise(() => {})));

  await renderPage("7", client);

  expect(screen.getByRole("status").textContent).toBe("Loading…");
  expect(screen.queryByRole("alert")).toBeNull();
  expect(document.body.textContent).toBe("Back to homeLoading…");
});

test("keeps the alert while it asks again when the tab comes back into view", async () => {
  vi.stubGlobal("fetch", vi.fn(refuseWith("NOT_FOUND")));
  await renderPage("404");
  await screen.findByRole("alert");
  const fetchMock = vi.fn().mockReturnValue(new Promise(() => {}));
  vi.stubGlobal("fetch", fetchMock);

  await act(async () => {
    focusManager.setFocused(false);
    focusManager.setFocused(true);
    await new Promise((resolve) => setTimeout(resolve, 0));
  });

  expect(fetchMock).toHaveBeenCalledTimes(1);
  expect(screen.getByRole("alert").textContent).toBe(MISSING);
  expect(screen.queryByRole("status")).toBeNull();
});

test("does not ask again when the visitor comes back to a dish already shown", async () => {
  const client = new QueryClient();
  const fetchMock = respondWith(dishReply(DISH_NAME, 1));
  await renderPage("7", client);
  await screen.findByRole("heading", { level: 1 });
  cleanup();

  await renderPage("7", client);

  expect(await screen.findByRole("heading", { level: 1 })).toHaveTextContent(
    DISH_NAME,
  );
  expect(fetchMock).toHaveBeenCalledTimes(1);
});

test("shows a dish name that holds HTML as text", async () => {
  const name = "<img src=x onerror=alert(1)>";
  respondWith(dishReply(name, 1));

  await renderPage();

  const heading = await screen.findByRole("heading", { level: 1 });
  expect(heading.textContent).toBe(name);
  expect(document.querySelector("img")).toBeNull();
});

test("titles the tab with the dish's name and the product's name", async () => {
  respondWith(dishReply(DISH_NAME, 1));

  await renderPage();

  await screen.findByRole("heading", { level: 1 });
  expect(document.title).toBe(`${DISH_NAME} · baozi-food`);
});

test("titles the tab at once for a dish already in the cache", async () => {
  const client = new QueryClient();
  const fetchMock = respondWith(dishReply(DISH_NAME, 1));
  await renderPage("7", client);
  await screen.findByRole("heading", { level: 1 });
  cleanup();
  expect(document.title).toBe("baozi-food");

  await renderPage("7", client);

  expect(document.title).toBe(`${DISH_NAME} · baozi-food`);
  expect(fetchMock).toHaveBeenCalledTimes(1);
});

test("titles the tab with a dish name that holds HTML as text", async () => {
  const name = "</title><img src=x onerror=alert(1)>";
  respondWith(dishReply(name, 1));

  await renderPage();

  await screen.findByRole("heading", { level: 1 });
  expect(document.title).toBe(`${name} · baozi-food`);
  expect(document.querySelector("img")).toBeNull();
});

test("gives two dishes two titles that start with their own names", async () => {
  const titles: string[] = [];
  for (const [id, name] of [
    ["7", DISH_NAME],
    ["8", "Phở bò"],
  ]) {
    respondWith(dishReply(name, 1));
    await renderPage(id);
    await screen.findByRole("heading", { level: 1 });
    titles.push(document.title);
    cleanup();
  }

  expect(titles).toEqual([`${DISH_NAME} · baozi-food`, "Phở bò · baozi-food"]);
});

test.each([
  ["loading", () => new Promise(() => {}), "status"],
  ["an unavailable database", refuseWith("DATABASE_UNAVAILABLE"), "alert"],
  ["no network", loseConnection, "alert"],
  ["a dish that does not exist", refuseWith("NOT_FOUND"), "alert"],
  [
    "a null dish",
    () =>
      Promise.resolve({
        json: () => Promise.resolve({ data: { dish: null } }),
      }),
    "alert",
  ],
])(
  "keeps the title baozi-food while the page shows no dish: %s",
  async (_label, implementation, role) => {
    vi.stubGlobal("fetch", vi.fn(implementation));

    await renderPage();

    await screen.findByRole(role);
    expect(document.title).toBe("baozi-food");
  },
);

test("keeps the title baozi-food while it asks again after a failure", async () => {
  const client = new QueryClient();
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage("7", client);
  await screen.findByRole("alert");
  cleanup();
  vi.stubGlobal("fetch", vi.fn().mockReturnValue(new Promise(() => {})));

  await renderPage("7", client);

  expect(screen.getByRole("status")).toBeInTheDocument();
  expect(document.title).toBe("baozi-food");
});

test("drops the name of the dish shown before while another dish loads", async () => {
  const client = new QueryClient();
  const page = (params: Promise<{ id: string }>) => (
    <QueryClientProvider client={client}>
      <Page params={params} />
    </QueryClientProvider>
  );
  respondWith(dishReply(DISH_NAME, 1));
  const view = await act(async () =>
    render(page(Promise.resolve({ id: "7" }))),
  );
  await screen.findByRole("heading", { level: 1 });
  expect(document.title).toBe(`${DISH_NAME} · baozi-food`);
  vi.stubGlobal("fetch", vi.fn().mockReturnValue(new Promise(() => {})));

  await act(async () => view.rerender(page(Promise.resolve({ id: "8" }))));

  expect(screen.getByRole("status")).toBeInTheDocument();
  expect(document.title).toBe("baozi-food");
});

test("gives the title back when the page is left", async () => {
  respondWith(dishReply(DISH_NAME, 1));
  await renderPage();
  await screen.findByRole("heading", { level: 1 });
  expect(document.title).toBe(`${DISH_NAME} · baozi-food`);

  cleanup();

  expect(document.title).toBe("baozi-food");
});
