"use client";

import { useQuery } from "@tanstack/react-query";

import { AppInfoDocument, type AppInfoQuery } from "../gql/graphql";
import { messageFor } from "../lib/error-messages";
import { request, type QueryResult } from "../lib/graphql-client";

type State =
  | { status: "loading" }
  | { status: "value"; dbSchemaVersion: string }
  | { status: "error"; code: string };

function toState(result: QueryResult<AppInfoQuery> | undefined): State {
  if (result === undefined) {
    return { status: "loading" };
  }
  if ("code" in result) {
    return { status: "error", code: result.code };
  }
  const dbSchemaVersion = result.data.appInfo?.dbSchemaVersion;
  if (dbSchemaVersion == null) {
    return { status: "error", code: "UNKNOWN_ERROR" };
  }
  return { status: "value", dbSchemaVersion };
}

export default function Page() {
  const { data } = useQuery({
    queryKey: ["appInfo"],
    queryFn: () => request(AppInfoDocument, {}),
    staleTime: Infinity,
  });
  const state = toState(data);

  if (state.status === "loading") {
    return <p role="status">Loading…</p>;
  }
  if (state.status === "error") {
    return <p role="alert">{messageFor(state.code)}</p>;
  }
  return <p>Schema version: {state.dbSchemaVersion}</p>;
}
