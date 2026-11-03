type GraphQLResponse<T> = {
  data?: T | null;
  errors?: { extensions?: { code?: string } }[];
};

export type QueryResult<T> = { data: T } | { code: string };

const API_URL =
  process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8000/graphql";

export async function postQuery<T>(query: string): Promise<QueryResult<T>> {
  try {
    const response = await fetch(API_URL, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ query }),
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
  }
}
