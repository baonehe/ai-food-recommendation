/* eslint-disable */
/** Internal type. DO NOT USE DIRECTLY. */
type Exact<T extends { [key: string]: unknown }> = { [K in keyof T]: T[K] };
/** Internal type. DO NOT USE DIRECTLY. */
export type Incremental<T> =
  | T
  | {
      [P in keyof T]?: P extends " $fragmentName" | "__typename" ? T[P] : never;
    };
import { DocumentTypeDecoration } from "@graphql-typed-document-node/core";
export type AppInfoQueryVariables = Exact<{ [key: string]: never }>;

export type AppInfoQuery = { appInfo: { dbSchemaVersion: string } };

export type DatabaseStatusQueryVariables = Exact<{ [key: string]: never }>;

export type DatabaseStatusQuery = { databaseReachable: boolean };

export type DishQueryVariables = Exact<{
  id: string | number;
}>;

export type DishQuery = { dish: { name: string; spiceLevel: number } | null };

export class TypedDocumentString<TResult, TVariables>
  extends String
  implements DocumentTypeDecoration<TResult, TVariables>
{
  __apiType?: NonNullable<
    DocumentTypeDecoration<TResult, TVariables>["__apiType"]
  >;
  private value: string;
  public __meta__?: Record<string, any> | undefined;

  constructor(value: string, __meta__?: Record<string, any> | undefined) {
    super(value);
    this.value = value;
    this.__meta__ = __meta__;
  }

  override toString(): string & DocumentTypeDecoration<TResult, TVariables> {
    return this.value;
  }
}

export const AppInfoDocument = new TypedDocumentString(`
    query AppInfo {
  appInfo {
    dbSchemaVersion
  }
}
    `) as unknown as TypedDocumentString<AppInfoQuery, AppInfoQueryVariables>;
export const DatabaseStatusDocument = new TypedDocumentString(`
    query DatabaseStatus {
  databaseReachable
}
    `) as unknown as TypedDocumentString<
  DatabaseStatusQuery,
  DatabaseStatusQueryVariables
>;
export const DishDocument = new TypedDocumentString(`
    query Dish($id: ID!) {
  dish(id: $id) {
    name
    spiceLevel
  }
}
    `) as unknown as TypedDocumentString<DishQuery, DishQueryVariables>;
