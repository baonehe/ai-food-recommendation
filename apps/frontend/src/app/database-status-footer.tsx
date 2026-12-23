"use client";

import { useQuery, type Query } from "@tanstack/react-query";

import {
  DatabaseStatusDocument,
  type DatabaseStatusQuery,
} from "../gql/graphql";
import { request, type QueryResult } from "../lib/graphql-client";

type Status = "up" | "down" | "unreachable";

type Check = { status: Status; tookMs: number };

const CYCLE_MS = 60_000;
const SHORTEST_WAIT_MS = 1_000;

const TEXTS: Record<Status | "loading", string> = {
  loading: "Đang kiểm tra…",
  up: "Cơ sở dữ liệu: hoạt động",
  down: "Cơ sở dữ liệu: mất kết nối",
  unreachable: "Không liên lạc được máy chủ",
};

function toStatus(result: QueryResult<DatabaseStatusQuery>): Status {
  if ("code" in result || typeof result.data.databaseReachable !== "boolean") {
    return "unreachable";
  }
  return result.data.databaseReachable ? "up" : "down";
}

async function checkDatabase(): Promise<Check> {
  const startedAt = Date.now();
  const status = toStatus(await request(DatabaseStatusDocument, {}));
  return { status, tookMs: Date.now() - startedAt };
}

function untilNextCheck(query: Query<Check>) {
  const tookMs = query.state.data?.tookMs ?? 0;
  return Math.min(Math.max(CYCLE_MS - tookMs, SHORTEST_WAIT_MS), CYCLE_MS);
}

export default function DatabaseStatusFooter() {
  const { data } = useQuery({
    queryKey: ["databaseStatus"],
    queryFn: checkDatabase,
    staleTime: untilNextCheck,
    refetchInterval: untilNextCheck,
    retry: false,
    networkMode: "always",
  });

  return (
    <footer lang="vi">
      <p role="status">{TEXTS[data?.status ?? "loading"]}</p>
    </footer>
  );
}
