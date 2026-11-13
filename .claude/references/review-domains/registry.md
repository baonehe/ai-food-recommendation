# Skills

A skill is a set of review questions. The user never invokes one directly. `/baozi-review` selects them from the changed paths and the lines they add.

**A skill not listed in this table is not loaded.** Adding one is a deliberate edit here, not dropping a file into this folder.

Skills downloaded from elsewhere belong in `research-repo/` and are read, not copied. Anything in this folder was written for Baozi.

| Skill | Used by | Frontmatter | Version |
| --- | --- | --- | --- |
| requirement | /baozi-review | [requirement.md](requirement.md) | 1.0 |
| correctness | /baozi-review | [correctness.md](correctness.md) | 1.4 |
| convention | /baozi-review | [convention.md](convention.md) | 1.1 |
| design | /baozi-review | [design.md](design.md) | 1.4 |
| comments | /baozi-review | [comments.md](comments.md) | 1.0 |
| data | /baozi-review | [data.md](data.md) | 1.2 |
| api | /baozi-review | [api.md](api.md) | 1.0 |
| security | /baozi-review | [security.md](security.md) | 1.5 |
| performance | /baozi-review | [performance.md](performance.md) | 1.2 |
| scripts | /baozi-review | [scripts.md](scripts.md) | 1.0 |
| accessibility | /baozi-review | [accessibility.md](accessibility.md) | 1.1 |
| agent-config | /baozi-review | [agent-config.md](agent-config.md) | 1.0 |

## How a skill works

The skill holds the **question**, which is true in every project. The knowledge base holds the **standard**, which is different in every project. `knowledge-refs` in the frontmatter says which knowledge-base pages carry the standard.

`triggers` in the frontmatter of the file the table links selects the skill when a changed path contains one of its words, or on every review when it is `always`. The optional `content` field holds one extended regular expression. `skill-select.sh` also selects the skill when a line changed since the base matches it, case insensitively. Changed lines are the added and removed lines of `git diff -U0 <base>`, the function each hunk sits in as its header names it, and every line of an untracked file. A removed line counts, because deleting a guard is as risky as adding one. Use it for a risk that a path cannot reveal, such as an access check in a file named `utils`.

The skill keeps the question, and the project keeps the paths of its own stack. The built-in triggers in that frontmatter know common folder names, not every stack. A Rails migration in `db/migrate/` contains no `migration`, and a NestJS `@Put(` matches no built-in ERE. A project declares the rest in the `## Review triggers` table of `knowledge-base/CONVENTIONS.md`, one row per `| Domain | Paths | Content |`. Paths are words separated by spaces, matched like `triggers`. Content is one ERE, matched like `content`, with a pipe inside it written `\|`. `skill-select.sh` adds each row to the built-in triggers of the domain it names, and never removes a built-in one. It ignores a row whose domain is not in the table above, and rows inside an HTML comment. A missing page or an empty table leaves the built-in triggers alone. `/baozi-knowledge conventions` fills the table.

When a referenced page is unfilled, the skill degrades: it reports only inconsistency *within the diff itself*, and says the standard is unrecorded.
