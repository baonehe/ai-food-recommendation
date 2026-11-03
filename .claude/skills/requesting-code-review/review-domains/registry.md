# Skills

A skill is a set of review questions. The user never invokes one directly. `/b-review` selects them from the changed paths and the lines they add.

**A skill not listed in this table is not loaded.** Adding one is a deliberate edit here, not dropping a file into this folder.

Skills downloaded from elsewhere belong in `research-repo/` and are read, not copied. Anything in this folder was written for baoOS.

| Skill | Used by | Runs when a changed path contains | Or a changed line matches | Version |
| --- | --- | --- | --- | --- |
| requirement | /b-review | always | none | 1.0 |
| correctness | /b-review | always | none | 1.4 |
| convention | /b-review | always | none | 1.1 |
| design | /b-review | always | none | 1.4 |
| comments | /b-review | always | none | 1.0 |
| data | /b-review | `migration` `repositor` `.sql` `/models/` `/entities/` | none | 1.2 |
| api | /b-review | `/api/` `/controllers/` `/routes/` `/handlers/` | none | 1.0 |
| security | /b-review | `/api/` `auth` `login` `password` `token` `permission`, dependency manifests and lockfiles | access checks, roles, tokens, secrets, routes, auth decorators, middleware, request handlers, id and owner comparisons | 1.5 |
| performance | /b-review | `/api/` `repositor` `/services/` `/components/` | outbound HTTP calls, queries | 1.2 |
| scripts | /b-review | `.sh` `/hooks/` `/scripts/` `Dockerfile` `.github/` | none | 1.0 |
| accessibility | /b-review | `/components/` `.tsx` `.jsx` `.vue` `.svelte` `.html` `.css` `.scss` | none | 1.1 |
| agent-config | /b-review | `.claude/` `.mcp.json` `CLAUDE.md` `AGENTS.md` | `ANTHROPIC_BASE_URL`, `enableAllProjectMcpServers`, `mcpServers` | 1.0 |

## How a skill works

The skill holds the **question**, which is true in every project. The knowledge base holds the **standard**, which is different in every project. `knowledge-refs` in the frontmatter says which knowledge-base pages carry the standard.

`triggers` selects the skill when a changed path contains one of its words, or on every review when it is `always`. The optional `content` field holds one extended regular expression. `skill-select.sh` also selects the skill when a line changed since the base matches it, case insensitively. Changed lines are the added and removed lines of `git diff -U0 <base>`, the function each hunk sits in as its header names it, and every line of an untracked file. A removed line counts, because deleting a guard is as risky as adding one. Use it for a risk that a path cannot reveal, such as an access check in a file named `utils`.

The skill keeps the question, and the project keeps the paths of its own stack. The built-in triggers above know common folder names, not every stack. A Rails migration in `db/migrate/` contains no `migration`, and a NestJS `@Put(` matches no built-in ERE. A project declares the rest in the `## Review triggers` table of `knowledge-base/CONVENTIONS.md`, one row per `| Domain | Paths | Content |`. Paths are words separated by spaces, matched like `triggers`. Content is one ERE, matched like `content`, with a pipe inside it written `\|`. `skill-select.sh` adds each row to the built-in triggers of the domain it names, and never removes a built-in one. It ignores a row whose domain is not in the table above, and rows inside an HTML comment. A missing page or an empty table leaves the built-in triggers alone. `/b-knowledge conventions` fills the table.

When a referenced page is unfilled, the skill degrades: it reports only inconsistency *within the diff itself*, and says the standard is unrecorded.
