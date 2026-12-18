# recommend-through-an-agent

Created: 2026-12-18 · Updated: 2026-12-18

| Status | Date | Decision |
| --- | --- | --- |
| accepted | 2026-12-18 | Recommendations come from a chat agent that calls backend tools, not from one question turned into one filter |

## What forced this decision

Step 1 of `AI-Food-Recommendation-Engineering-Playbook.md` planned a single pass: the LLM turns a free-text question into filters, the backend picks dishes, and the LLM explains them. In the requirements interview on 2026-12-18 the owner asked for a food recommendation agent instead of a search app: one that holds a conversation, asks when information is missing, retries when nothing fits, and remembers past choices. Project-wide rule 7 requires an ADR for an architecture change.

## Options considered

| Option | Why it was rejected |
| --- | --- |
| One pass: question to filters, backend ranks, LLM explains, the playbook's plan | It cannot ask a question, retry, or refine across turns, which is what the owner wants |
| Agent that queries the database freely, for example through a SQL tool | The agent could skip the vegetarian and avoided-food constraints, and it would bypass the repository layer |

## What was chosen

The backend runs an OpenAI function-calling loop. The agent sees dishes only through backend tools. The search tool reads the account's profile and applies every hard constraint and the caps on relaxing radius and budget inside the tool, so no tool parameter can turn them off. The agent's final answer is structured output: dish IDs and an explanation. The backend drops any ID that the search tool did not return in the session, and the UI builds dish cards from the database by ID. When the agent fails, the same search tool produces a fallback answer without the LLM.

Source: `docs/PRD.md`

## What becomes easier now

The user refines a suggestion by talking. The agent can ask, retry, and use history. Safety does not depend on the LLM, so safety tests run in CI with a mocked LLM.

## What becomes harder now

A turn may need several LLM calls, which raises latency and cost; the PRD caps both. Conversations need storage. Agent quality is not deterministic, so it is measured by a separate eval run by hand rather than by CI. Tool design carries the safety rules, so a tool change needs the same care as a migration.

## What is now hard to reverse

Once built, the chat UI, the conversation tables, and the tool contracts depend on the agent loop. Returning to a single-pass search would replace the main screen and drop the conversation data.

## Related

- [Use GraphQL](2026-11-03-use-graphql.md)
- [Glossary](../GLOSSARY.md)
