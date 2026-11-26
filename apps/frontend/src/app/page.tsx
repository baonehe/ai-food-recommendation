"use client";

import { useQuery } from "@tanstack/react-query";

import type { AppInfoQuery } from "../gql/graphql";
import { postQuery, type QueryResult } from "../lib/graphql-client";

const APP_INFO_QUERY = "query AppInfo { appInfo { appName dbSchemaVersion } }";

type State =
  | { status: "loading" }
  | { status: "value"; appName: string; dbSchemaVersion: string }
  | { status: "error"; code: string };

const ERROR_MESSAGES = new Map([
  [
    "DATABASE_UNAVAILABLE",
    "The database is unavailable. Try again in a moment.",
  ],
]);

const FALLBACK_MESSAGE = "Something went wrong. Try again in a moment.";

function toState(result: QueryResult<AppInfoQuery> | undefined): State {
  if (result === undefined) {
    return { status: "loading" };
  }
  if ("code" in result) {
    return { status: "error", code: result.code };
  }
  const appName = result.data.appInfo?.appName;
  const dbSchemaVersion = result.data.appInfo?.dbSchemaVersion;
  if (appName == null || dbSchemaVersion == null) {
    return { status: "error", code: "UNKNOWN_ERROR" };
  }
  return { status: "value", appName, dbSchemaVersion };
}

export default function Page() {
  const { data } = useQuery({
    queryKey: ["appInfo"],
    queryFn: () => postQuery<AppInfoQuery>(APP_INFO_QUERY),
    staleTime: Infinity,
  });
  const state = toState(data);

  if (state.status === "loading") {
    return <p role="status">Loading…</p>;
  }
  if (state.status === "error") {
    return (
      <p role="alert">{ERROR_MESSAGES.get(state.code) ?? FALLBACK_MESSAGE}</p>
    );
  }
  return (
    <>
      <p>App name: {state.appName}</p>
      <p>Schema version: {state.dbSchemaVersion}</p>
    </>
  );
}
