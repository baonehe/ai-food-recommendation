import { expect, test } from "vitest";

import { messageFor } from "./error-messages";

test.each([
  [
    "DATABASE_UNAVAILABLE",
    "The database is unavailable. Try again in a moment.",
  ],
  ["UNKNOWN_ERROR", "Something went wrong. Try again in a moment."],
  ["constructor", "Something went wrong. Try again in a moment."],
])("returns the exact text for %s", (code, text) => {
  expect(messageFor(code)).toBe(text);
});
