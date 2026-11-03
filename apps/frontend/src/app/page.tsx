"use client";

import { useEffect, useState } from "react";

import { postQuery } from "../lib/graphql-client";

type AppInfoData = { appInfo?: { schemaVersion?: unknown } | null };

type State =
  | { status: "loading" }
  | { status: "value"; schemaVersion: string }
  | { status: "error"; code: string };

const ERROR_MESSAGES = new Map([
  [
    "DATABASE_UNAVAILABLE",
    "The database is unavailable. Try again in a moment.",
  ],
]);

const FALLBACK_MESSAGE = "Something went wrong. Try again in a moment.";

function toState(result: { data: AppInfoData } | { code: string }): State {
  if ("code" in result) {
    return { status: "error", code: result.code };
  }
  const schemaVersion = result.data.appInfo?.schemaVersion;
  if (typeof schemaVersion !== "string") {
    return { status: "error", code: "UNKNOWN_ERROR" };
  }
  return { status: "value", schemaVersion };
}

export default function Page() {
  const [state, setState] = useState<State>({ status: "loading" });

  useEffect(() => {
    let active = true;
    postQuery<AppInfoData>("{ appInfo { schemaVersion } }").then((result) => {
      if (active) setState(toState(result));
    });
    return () => {
      active = false;
    };
  }, []);

  if (state.status === "loading") {
    return <p>Loading...</p>;
  }
  if (state.status === "error") {
    return (
      <p role="alert">{ERROR_MESSAGES.get(state.code) ?? FALLBACK_MESSAGE}</p>
    );
  }
  return <p>Schema version: {state.schemaVersion}</p>;
}
