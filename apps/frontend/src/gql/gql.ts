/* eslint-disable */
import * as types from "./graphql";

/**
 * Map of all GraphQL operations in the project.
 *
 * This map has several performance disadvantages:
 * 1. It is not tree-shakeable, so it will include all operations in the project.
 * 2. It is not minifiable, so the string of a GraphQL query will be multiple times inside the bundle.
 * 3. It does not support dead code elimination, so it will add unused operations.
 *
 * Therefore it is highly recommended to use the babel or swc plugin for production.
 * Learn more about it here: https://the-guild.dev/graphql/codegen/plugins/presets/preset-client#reducing-bundle-size
 */
type Documents = {
  "query AppInfo {\n  appInfo {\n    dbSchemaVersion\n  }\n}": typeof types.AppInfoDocument;
  "query DatabaseStatus {\n  databaseReachable\n}": typeof types.DatabaseStatusDocument;
  "query Dish($id: ID!) {\n  dish(id: $id) {\n    name\n    spiceLevel\n  }\n}": typeof types.DishDocument;
};
const documents: Documents = {
  "query AppInfo {\n  appInfo {\n    dbSchemaVersion\n  }\n}":
    types.AppInfoDocument,
  "query DatabaseStatus {\n  databaseReachable\n}":
    types.DatabaseStatusDocument,
  "query Dish($id: ID!) {\n  dish(id: $id) {\n    name\n    spiceLevel\n  }\n}":
    types.DishDocument,
};

/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(
  source: "query AppInfo {\n  appInfo {\n    dbSchemaVersion\n  }\n}",
): typeof import("./graphql").AppInfoDocument;
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(
  source: "query DatabaseStatus {\n  databaseReachable\n}",
): typeof import("./graphql").DatabaseStatusDocument;
/**
 * The graphql function is used to parse GraphQL queries into a document that can be used by GraphQL clients.
 */
export function graphql(
  source: "query Dish($id: ID!) {\n  dish(id: $id) {\n    name\n    spiceLevel\n  }\n}",
): typeof import("./graphql").DishDocument;

export function graphql(source: string) {
  return (documents as any)[source] ?? {};
}
