import "@testing-library/jest-dom/vitest";
import { readFileSync } from "node:fs";

import {
  focusManager,
  onlineManager,
  QueryClient,
  QueryClientProvider,
} from "@tanstack/react-query";
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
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

function findDish() {
  return Promise.resolve({
    json: () => Promise.resolve(dishReply(DISH_NAME, 1)),
  });
}

function holdReply() {
  let settle: (reply: Promise<unknown>) => void;
  const fetchMock = vi.fn().mockReturnValue(
    new Promise((resolve) => {
      settle = resolve;
    }),
  );
  vi.stubGlobal("fetch", fetchMock);
  const answerOutsideAct = (implementation: () => Promise<unknown>) =>
    settle(implementation());
  return {
    fetchMock,
    answerOutsideAct,
    answer: (implementation: () => Promise<unknown>) =>
      act(async () => {
        answerOutsideAct(implementation);
        await nextTask();
      }),
  };
}

function nextTask() {
  return new Promise((resolve) => setTimeout(resolve, 0));
}

function pageOf(id: string, client: QueryClient) {
  return (
    <QueryClientProvider client={client}>
      <Page params={Promise.resolve({ id })} />
    </QueryClientProvider>
  );
}

async function renderPage(id = "7", client = new QueryClient()) {
  return await act(async () => render(pageOf(id, client)));
}

async function returnToTab() {
  await act(async () => {
    focusManager.setFocused(false);
    focusManager.setFocused(true);
    await nextTask();
  });
}

async function press(name: string) {
  await act(async () => {
    fireEvent.click(screen.getByRole("button", { name }));
    await nextTask();
  });
}

function requestedIds(fetchMock: ReturnType<typeof vi.fn>) {
  return fetchMock.mock.calls.map(
    ([, init]) => JSON.parse((init as RequestInit).body as string).variables.id,
  );
}

function expectOneHomeLink() {
  const links = screen.getAllByRole("link");
  expect(links).toHaveLength(1);
  expect(links[0]).toHaveAccessibleName("Back to home");
  expect(links[0]).toHaveAttribute("href", "/");
}

async function expectOnlyAlert(text: string, buttonText = "") {
  expect((await screen.findByRole("alert")).textContent).toBe(text);
  expectOneHomeLink();
  expect(document.body.textContent).toBe(`Back to home${text}${buttonText}`);
}

async function expectFailure(text: string) {
  await expectOnlyAlert(text, "Try again");
  expect(screen.getAllByRole("button")).toHaveLength(1);
  expect(screen.getByRole("button")).toHaveAccessibleName("Try again");
  expect(screen.getByRole("button")).not.toHaveAttribute("aria-disabled");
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

    await expectFailure(text);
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

  await expectFailure(GENERIC);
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

    await expectFailure(GENERIC);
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

  await returnToTab();

  expect(fetchMock).toHaveBeenCalledTimes(1);
  expect(screen.getByRole("alert").textContent).toBe(MISSING);
  expect(screen.queryByRole("status")).toBeNull();
});

test.each([
  ["Loading…", () => new Promise(() => {}), "status"],
  ["the dish", findDish, "heading"],
  ["the missing-dish text", refuseWith("NOT_FOUND"), "alert"],
])(
  "shows no Try again button while the page shows %s",
  async (_label, implementation, role) => {
    vi.stubGlobal("fetch", vi.fn(implementation));

    await renderPage();

    await screen.findByRole(role);
    expect(screen.queryByRole("button")).toBeNull();
  },
);

test.each([
  [DOWN, refuseWith("DATABASE_UNAVAILABLE")],
  [GENERIC, loseConnection],
])(
  "keeps the error text and announces Trying… while a retry runs: %s",
  async (text, implementation) => {
    vi.stubGlobal("fetch", vi.fn(implementation));
    await renderPage("42");
    await expectFailure(text);
    const { fetchMock } = holdReply();

    await press("Try again");

    expect(requestedIds(fetchMock)).toEqual(["42"]);
    expect(screen.getByRole("status").textContent).toBe("Trying…");
    expect(screen.getByRole("button", { name: "Trying…" })).toHaveAttribute(
      "aria-disabled",
      "true",
    );
    await expectOnlyAlert(text, "Trying…");
  },
);

test("shows the dish and its title when a retry succeeds", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const { answer } = holdReply();
  await press("Try again");
  expect(document.title).toBe("baozi-food");

  await answer(findDish);

  expect(screen.getByRole("heading", { level: 1 }).textContent).toBe(DISH_NAME);
  expect(document.body.textContent).toBe(
    `Back to home${DISH_NAME}Spice level: mild`,
  );
  expect(document.title).toBe(`${DISH_NAME} · baozi-food`);
});

test("shows the text of the new failure and the button when a retry fails", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const { answer } = holdReply();
  await press("Try again");

  await answer(refuseWith("DATABASE_UNAVAILABLE"));

  await expectFailure(DOWN);
});

test("shows the missing-dish text and no button when a retry finds no dish", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const { answer } = holdReply();
  await press("Try again");

  await answer(refuseWith("NOT_FOUND"));

  await expectOnlyAlert(MISSING);
});

test("sends one request for two presses", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const { fetchMock } = holdReply();

  await press("Try again");
  await press("Trying…");

  expect(fetchMock).toHaveBeenCalledTimes(1);
});

test("joins the request the page sent by itself", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const { fetchMock, answer } = holdReply();
  await returnToTab();
  expect(fetchMock).toHaveBeenCalledTimes(1);
  await expectFailure(GENERIC);

  await press("Try again");

  expect(fetchMock).toHaveBeenCalledTimes(1);
  await expectOnlyAlert(GENERIC, "Trying…");

  await answer(refuseWith("DATABASE_UNAVAILABLE"));

  await expectFailure(DOWN);
  expect(fetchMock).toHaveBeenCalledTimes(1);
});

test("starts another dish with no retry running", async () => {
  const client = new QueryClient();
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  const view = await renderPage("7", client);
  await expectFailure(GENERIC);
  const first = holdReply();
  await press("Try again");
  vi.stubGlobal("fetch", vi.fn(refuseWith("DATABASE_UNAVAILABLE")));

  await act(async () => view.rerender(pageOf("8", client)));

  await expectFailure(DOWN);
  const second = holdReply();
  await press("Try again");
  expect(requestedIds(second.fetchMock)).toEqual(["8"]);
  await first.answer(findDish);
  await expectOnlyAlert(DOWN, "Trying…");
});

test("announces each failed retry as a new alert and can be pressed again", async () => {
  const fetchMock = vi.fn(loseConnection);
  vi.stubGlobal("fetch", fetchMock);
  await renderPage();
  await expectFailure(GENERIC);
  const alerts = [screen.getByRole("alert")];

  for (const requests of [2, 3, 4]) {
    await press("Try again");
    await expectFailure(GENERIC);
    expect(fetchMock).toHaveBeenCalledTimes(requests);
    alerts.push(screen.getByRole("alert"));
  }

  expect(new Set(alerts).size).toBe(4);
});

test("never shows the old error text in the new alert", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const { answerOutsideAct } = holdReply();
  await press("Try again");
  const oldAlert = screen.getByRole("alert");
  const seen: [string, string | null][] = [];
  const observer = new MutationObserver(() => {
    const alert = screen.getByRole("alert");
    seen.push([alert === oldAlert ? "old" : "new", alert.textContent]);
  });
  observer.observe(document.body, {
    childList: true,
    characterData: true,
    subtree: true,
  });

  answerOutsideAct(refuseWith("DATABASE_UNAVAILABLE"));

  await waitFor(() =>
    expect(screen.getByRole("button")).toHaveAccessibleName("Try again"),
  );
  await act(nextTask);
  observer.disconnect();
  await expectFailure(DOWN);
  expect(seen).toEqual([["new", DOWN]]);
});

test("keeps the same alert when the page's own request fails", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const alert = screen.getByRole("alert");
  vi.stubGlobal("fetch", vi.fn(refuseWith("DATABASE_UNAVAILABLE")));

  await returnToTab();

  await screen.findByText(DOWN);
  await expectFailure(DOWN);
  expect(screen.getByRole("alert")).toBe(alert);
});

test("keeps the focus on the button during and after a failed retry", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const button = screen.getByRole("button");
  button.focus();
  const { answer } = holdReply();

  await press("Try again");
  expect(screen.getByRole("button", { name: "Trying…" })).toHaveFocus();
  await answer(loseConnection);

  await expectFailure(GENERIC);
  expect(screen.getByRole("button")).toBe(button);
  expect(button).toHaveFocus();
});

test.each([
  ["the dish's name", findDish, "heading", DISH_NAME],
  ["the missing-dish text", refuseWith("NOT_FOUND"), "alert", MISSING],
])(
  "moves the focus from the button to %s",
  async (_label, implementation, role, text) => {
    vi.stubGlobal("fetch", vi.fn(loseConnection));
    await renderPage();
    await expectFailure(GENERIC);
    screen.getByRole("button").focus();
    const { answer } = holdReply();
    await press("Try again");

    await answer(implementation);

    expect(screen.getByRole(role).textContent).toBe(text);
    expect(screen.getByRole(role)).toHaveFocus();
  },
);

test("moves the focus from the button to the dish the page asked for by itself", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  screen.getByRole("button").focus();
  vi.stubGlobal("fetch", vi.fn(findDish));

  await returnToTab();

  expect(await screen.findByRole("heading", { level: 1 })).toHaveFocus();
});

test("leaves a focus outside the button where it is", async () => {
  vi.stubGlobal("fetch", vi.fn(loseConnection));
  await renderPage();
  await expectFailure(GENERIC);
  const { answer } = holdReply();
  screen.getByRole("button").focus();
  await press("Try again");
  screen.getByRole("link").focus();

  await answer(findDish);

  expect(screen.getByRole("heading", { level: 1 })).toBeInTheDocument();
  expect(screen.getByRole("link")).toHaveFocus();
});

test.each([
  ["the dish", findDish, "heading"],
  ["the missing-dish text", refuseWith("NOT_FOUND"), "alert"],
  ["a failure", loseConnection, "alert"],
])(
  "moves no focus when the first load shows %s",
  async (_label, implementation, role) => {
    vi.stubGlobal("fetch", vi.fn(implementation));

    await renderPage();

    await screen.findByRole(role);
    expect(document.body).toHaveFocus();
  },
);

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
