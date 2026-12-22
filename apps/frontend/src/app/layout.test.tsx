import "@testing-library/jest-dom/vitest";

import { cleanup, render, screen } from "@testing-library/react";
import { renderToStaticMarkup } from "react-dom/server";
import { afterEach, expect, test, vi } from "vitest";

import { AppInfoDocument, type AppInfoQuery } from "../gql/graphql";
import DatabaseStatusFooter from "./database-status-footer";
import RootLayout from "./layout";
import Page from "./page";
import Providers from "./providers";

const APP_INFO_RESPONSE = {
  data: { appInfo: { dbSchemaVersion: "1" } },
} satisfies { data: AppInfoQuery };

afterEach(() => {
  cleanup();
  vi.unstubAllGlobals();
  vi.unstubAllEnvs();
});

test("renders the page and then the database status footer", () => {
  const markup = renderToStaticMarkup(
    <RootLayout>
      <main>page content</main>
    </RootLayout>,
  );

  expect(markup).toContain(
    '<body><main>page content</main><footer lang="vi"><p role="status">Đang kiểm tra…</p></footer></body>',
  );
});

test("keeps the page working when the status check fails", async () => {
  vi.stubEnv("NEXT_PUBLIC_API_URL", "http://api.test/graphql");
  const fetchMock = vi.fn((_url: string, init: RequestInit) => {
    const { query } = JSON.parse(init.body as string) as { query: string };
    return query === AppInfoDocument.toString()
      ? Promise.resolve({ json: () => Promise.resolve(APP_INFO_RESPONSE) })
      : Promise.reject(new Error("connection refused"));
  });
  vi.stubGlobal("fetch", fetchMock);

  render(
    <Providers>
      <Page />
      <DatabaseStatusFooter />
    </Providers>,
  );

  expect(await screen.findByText("Schema version: 1")).toBeInTheDocument();
  expect(
    await screen.findByText("Không liên lạc được máy chủ"),
  ).toBeInTheDocument();
  expect(fetchMock).toHaveBeenCalledTimes(2);
});
