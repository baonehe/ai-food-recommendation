type GraphQLResponse<T> = {
  data?: T | null;
  errors?: { extensions?: { code?: string } }[];
};

export type QueryResult<T> = { data: T } | { code: string };

const REQUEST_TIMEOUT_MS = 10_000;

export async function postQuery<T>(query: string): Promise<QueryResult<T>> {
  const apiUrl = process.env.NEXT_PUBLIC_API_URL;
  if (!apiUrl) {
    return { code: "API_URL_NOT_SET" };
  }
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);
  try {
    const response = await fetch(apiUrl, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ query }),
      signal: controller.signal,
    });
    const body: GraphQLResponse<T> | null = await response.json();
    if (body?.errors?.length) {
      return { code: body.errors[0]?.extensions?.code ?? "UNKNOWN_ERROR" };
    }
    if (body?.data == null) {
      return { code: "UNKNOWN_ERROR" };
    }
    return { data: body.data };
  } catch {
    return { code: "NETWORK_ERROR" };
  } finally {
    clearTimeout(timer);
  }
}
