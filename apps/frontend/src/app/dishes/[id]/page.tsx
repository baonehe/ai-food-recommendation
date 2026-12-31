"use client";

import { useQuery } from "@tanstack/react-query";
import Link from "next/link";
import { use, useLayoutEffect, useRef, useState, type RefObject } from "react";

import { DishDocument, type DishQuery } from "../../../gql/graphql";
import { messageFor } from "../../../lib/error-messages";
import { request, type QueryResult } from "../../../lib/graphql-client";

type State =
  | { status: "loading" }
  | { status: "value"; name: string; spiceLevel: string }
  | { status: "notFound" }
  | { status: "error"; code: string };

type Retry = { running: boolean; finished: number };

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

function RetryButton({
  running,
  onPress,
  focusLostRef,
}: {
  running: boolean;
  onPress: () => void;
  focusLostRef: RefObject<boolean>;
}) {
  const buttonRef = useRef<HTMLButtonElement>(null);

  useLayoutEffect(() => {
    const button = buttonRef.current;
    return () => {
      focusLostRef.current = document.activeElement === button;
    };
  }, [focusLostRef]);

  return (
    <p role="status">
      <button
        ref={buttonRef}
        type="button"
        aria-disabled={running || undefined}
        onClick={running ? undefined : onPress}
      >
        {running ? "Trying…" : "Try again"}
      </button>
    </p>
  );
}

function Content({
  state,
  retry,
  onRetry,
}: {
  state: State;
  retry: Retry;
  onRetry: () => void;
}) {
  const focusLostRef = useRef(false);

  function takeLostFocus(element: HTMLElement | null) {
    if (element && focusLostRef.current) {
      focusLostRef.current = false;
      element.focus();
    }
  }

  if (state.status === "loading") {
    return <p role="status">Loading…</p>;
  }
  if (state.status === "notFound") {
    return (
      <p ref={takeLostFocus} role="alert" tabIndex={-1}>
        This dish does not exist.
      </p>
    );
  }
  if (state.status === "error") {
    return (
      <>
        <p key={retry.finished} role="alert">
          {messageFor(state.code)}
        </p>
        <RetryButton
          running={retry.running}
          onPress={onRetry}
          focusLostRef={focusLostRef}
        />
      </>
    );
  }
  return (
    <>
      <title>{`${state.name} · baozi-food`}</title>
      <h1 ref={takeLostFocus} lang="vi" tabIndex={-1}>
        {state.name}
      </h1>
      <p>Spice level: {state.spiceLevel}</p>
    </>
  );
}

function Dish({ id }: { id: string }) {
  const [retry, setRetry] = useState<Retry>({ running: false, finished: 0 });
  const { data, isFetching, isFetchedAfterMount, refetch } = useQuery({
    queryKey: ["dish", id],
    queryFn: () => request(DishDocument, { id }),
    staleTime: (query) =>
      toState(query.state.data).status === "value" ? Infinity : 0,
    networkMode: "always",
  });
  const state = toState(data);
  const askingAgain =
    isFetching && !isFetchedAfterMount && state.status !== "value";

  async function tryAgain() {
    setRetry(({ finished }) => ({ running: true, finished }));
    await refetch({ cancelRefetch: false });
    setRetry(({ finished }) => ({ running: false, finished: finished + 1 }));
  }

  return (
    <Content
      state={askingAgain ? { status: "loading" } : state}
      retry={retry}
      onRetry={tryAgain}
    />
  );
}

export default function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);

  return (
    <main style={{ maxWidth: 640, margin: "0 auto", padding: 24 }}>
      <p>
        <Link href="/">Back to home</Link>
      </p>
      <Dish key={id} id={id} />
    </main>
  );
}
