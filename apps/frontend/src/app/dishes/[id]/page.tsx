"use client";

import { useQuery } from "@tanstack/react-query";
import Link from "next/link";
import { use } from "react";

import { DishDocument, type DishQuery } from "../../../gql/graphql";
import { messageFor } from "../../../lib/error-messages";
import { request, type QueryResult } from "../../../lib/graphql-client";

type State =
  | { status: "loading" }
  | { status: "value"; name: string; spiceLevel: string }
  | { status: "notFound" }
  | { status: "error"; code: string };

const NOT_FOUND_CODES = new Set(["NOT_FOUND", "BAD_REQUEST"]);

const SPICE_LEVELS = new Map([
  [0, "not spicy"],
  [1, "mild"],
  [2, "medium"],
  [3, "very spicy"],
]);

function toState(result: QueryResult<DishQuery> | undefined): State {
  if (result === undefined) {
    return { status: "loading" };
  }
  if ("code" in result) {
    if (NOT_FOUND_CODES.has(result.code)) {
      return { status: "notFound" };
    }
    return { status: "error", code: result.code };
  }
  const dish = result.data.dish;
  const spiceLevel = dish ? SPICE_LEVELS.get(dish.spiceLevel) : undefined;
  if (!dish || spiceLevel === undefined) {
    return { status: "error", code: "UNKNOWN_ERROR" };
  }
  return { status: "value", name: dish.name, spiceLevel };
}

function Content({ state }: { state: State }) {
  if (state.status === "loading") {
    return <p role="status">Loading…</p>;
  }
  if (state.status === "notFound") {
    return <p role="alert">This dish does not exist.</p>;
  }
  if (state.status === "error") {
    return <p role="alert">{messageFor(state.code)}</p>;
  }
  return (
    <>
      <title>{`${state.name} · baozi-food`}</title>
      <h1 lang="vi">{state.name}</h1>
      <p>Spice level: {state.spiceLevel}</p>
    </>
  );
}

export default function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const { data, isFetching, isFetchedAfterMount } = useQuery({
    queryKey: ["dish", id],
    queryFn: () => request(DishDocument, { id }),
    staleTime: (query) =>
      toState(query.state.data).status === "value" ? Infinity : 0,
    networkMode: "always",
  });
  const state = toState(data);
  const askingAgain =
    isFetching && !isFetchedAfterMount && state.status !== "value";

  return (
    <>
      <p>
        <Link href="/">Back to home</Link>
      </p>
      <Content state={askingAgain ? { status: "loading" } : state} />
    </>
  );
}
