/** Internal type. DO NOT USE DIRECTLY. */
type Exact<T extends { [key: string]: unknown }> = { [K in keyof T]: T[K] };
/** Internal type. DO NOT USE DIRECTLY. */
export type Incremental<T> =
  | T
  | {
      [P in keyof T]?: P extends " $fragmentName" | "__typename" ? T[P] : never;
    };
export type Maybe<T> = T | null;
export type InputMaybe<T> = Maybe<T>;
/** All built-in and custom scalars, mapped to their actual values */
export type Scalars = {
  ID: { input: string; output: string };
  String: { input: string; output: string };
  Boolean: { input: boolean; output: boolean };
  Int: { input: number; output: number };
  Float: { input: number; output: number };
};

export type AppInfo = {
  __typename?: "AppInfo";
  dbSchemaVersion: Scalars["String"]["output"];
};

export type Query = {
  __typename?: "Query";
  appInfo: AppInfo;
  appMeta?: Maybe<Scalars["String"]["output"]>;
  appName: Scalars["String"]["output"];
  appVersion: Scalars["String"]["output"];
  health: Scalars["String"]["output"];
  serverDate: Scalars["String"]["output"];
  serverMonth: Scalars["String"]["output"];
  serverTime: Scalars["String"]["output"];
  serverWeekday: Scalars["String"]["output"];
  serverYear: Scalars["Int"]["output"];
};

export type QueryAppMetaArgs = {
  key: Scalars["String"]["input"];
};

export type AppInfoQueryVariables = Exact<{ [key: string]: never }>;

export type AppInfoQuery = {
  appName: string;
  appInfo: { dbSchemaVersion: string };
};
