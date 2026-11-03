import "@testing-library/jest-dom/vitest";
import { cleanup, render, screen } from "@testing-library/react";
import { afterEach, expect, test, vi } from "vitest";

import Page from "./page";

function respondWith(body: unknown) {
  const fetchMock = vi
    .fn()
    .mockResolvedValue({ json: () => Promise.resolve(body) });
  vi.stubGlobal("fetch", fetchMock);
  return fetchMock;
}

afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
});

test("shows the schema version that appInfo returns", async () => {
  const fetchMock = respondWith({ data: { appInfo: { schemaVersion: "1" } } });

  render(<Page />);

  expect(await screen.findByText("Schema version: 1")).toBeInTheDocument();
  expect(fetchMock).toHaveBeenCalledWith(
    "http://localhost:8000/graphql",
    expect.objectContaining({
      method: "POST",
      body: JSON.stringify({ query: "{ appInfo { schemaVersion } }" }),
    }),
  );
});

test("shows a message written from the error code and no raw error text", async () => {
  respondWith({
    data: null,
    errors: [
      { message: "raw detail", extensions: { code: "DATABASE_UNAVAILABLE" } },
    ],
  });

  render(<Page />);

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "The database is unavailable",
  );
  expect(screen.queryByText(/raw detail/)).not.toBeInTheDocument();
});

test("shows a generic message when the request itself fails", async () => {
  vi.stubGlobal(
    "fetch",
    vi.fn().mockRejectedValue(new Error("connection refused")),
  );

  render(<Page />);

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
  expect(screen.queryByText(/connection refused/)).not.toBeInTheDocument();
});

test("shows a generic message when the response body is JSON null", async () => {
  respondWith(null);

  render(<Page />);

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
});

test("shows a generic message when appInfo is null and no errors come back", async () => {
  respondWith({ data: { appInfo: null } });

  render(<Page />);

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
});

test("shows the generic message for an error code that is an object property name", async () => {
  respondWith({
    data: null,
    errors: [{ message: "raw detail", extensions: { code: "constructor" } }],
  });

  render(<Page />);

  expect(await screen.findByRole("alert")).toHaveTextContent(
    "Something went wrong",
  );
});
