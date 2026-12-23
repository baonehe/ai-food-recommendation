const ERROR_MESSAGES = new Map([
  [
    "DATABASE_UNAVAILABLE",
    "The database is unavailable. Try again in a moment.",
  ],
]);

const FALLBACK_MESSAGE = "Something went wrong. Try again in a moment.";

export function messageFor(code: string): string {
  return ERROR_MESSAGES.get(code) ?? FALLBACK_MESSAGE;
}
