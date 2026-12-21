# structure-the-frontend-with-feature-sliced-design

Created: 2026-12-18 · Updated: 2026-12-18

| Status | Date | Decision |
| --- | --- | --- |
| accepted | 2026-12-18 | The frontend follows Feature-Sliced Design 2.1, with Next.js routes outside `src/` re-exporting page slices |

## What forced this decision

On 2026-12-18 the owner asked for a standard architecture before more code is written, and chose Feature-Sliced Design for the frontend. The frontend grows from one page to six screens in M6. The current layout, `src/app/` and `src/lib/`, has no rule for where a component, a query hook, or a form schema goes. Project-wide rule 7 of `docs/engineering-playbook.md` requires an ADR for an architecture change.

## Options considered

| Option | Why it was rejected |
| --- | --- |
| Feature folders of our own: `features/`, `components/`, `lib/` | The earlier proposal. It works, but its rules are invented here, so a learner cannot look them up and no tool checks them |
| Next.js colocation only, everything under route folders | A piece used by two screens, such as the dish card, would live in one route and be imported by another, or end up in a catch-all folder |
| Atomic design: atoms, molecules, organisms | Splits by the size of a component, not by business area, and says nothing about data fetching or state |

## What was chosen

Feature-Sliced Design 2.1, following its guide for Next.js. Route files in `apps/frontend/app/` only re-export a page or compose a layout. The layers live in `src/`: `_app`, `_pages`, `widgets`, `features`, `entities`, `shared`, where `_app` and `_pages` avoid Next.js's own folder names. Each slice exposes one `index.ts`. Code starts in the page that uses it and moves down a layer only when a second page needs it. ESLint's built-in `no-restricted-imports` enforces the layers and public APIs.

The current code moves in one pull request, R2 in `docs/roadmap.md`, before M5, with no change in behaviour. The owner accepted this on 2026-12-18.

Source: `docs/architecture/frontend.md`

## What becomes easier now

Every file has one obvious place. Reuse has a rule: move down when a second page needs it. The structure is documented outside this repository. A slice can be read and tested on its own.

## What becomes harder now

A screen lives in two places: its route file and its page slice. Folder names with an underscore look unusual. Each slice needs an `index.ts`, and the `@` alias must be set in both `tsconfig.json` and `vitest.config.ts`. One restructuring pull request before M5.

## What is now hard to reverse

After M6, every import path in the frontend follows the layers. Leaving FSD means moving and re-importing every file.

## Related

- [Architecture](../ARCHITECTURE.md)
- [Structure the backend as ports and adapters](2026-12-18-structure-the-backend-as-ports-and-adapters.md)
- [Use GraphQL](2026-11-03-use-graphql.md)
