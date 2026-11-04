# Writing rules

Created: 2026-10-01 · Updated: 2026-10-20

Patterns that make English prose read as machine-written, and the fix for each. They apply to every piece of English text: documentation, skill and command files, code comments, commit messages, PR descriptions. Chat stays in Vietnamese per `.claude/CLAUDE.md`; rules 20, 22, and 42 apply to it too.

Each pattern is a model's default: the wording that suits any reader and any subject. A person writes for one reader. Treat a default no table names the same way.

Rule numbers are stable ids. A removed rule leaves a gap; never renumber.

## Scope

- Component syntax from `.claude/rules/components.md` is syntax, not prose. A callout label, the Risk component's bold Decision line, and a table's shape stay as that file defines them.
- Command, skill, file, and API names keep their own spelling and case.
- Quoted text keeps its original wording. Quoting is not writing.

## Content

| # | Pattern | Fix |
| --- | --- | --- |
| 3 | Superficial -ing phrases: "highlighting...", "ensuring...", "reflecting...", "showcasing...", "fostering..." | Delete, or expand into a sentence with a real source |
| 5 | Vague attribution: "Experts believe", "Industry reports suggest", "Some critics argue" | Name the source, or delete |
| 36 | Arguing with no one: "To be clear", "I'm not saying", "A tempting approach would be" | Delete the objection or option nobody raised. Keep any real claim in it |
| 37 | Text about itself: "This function was added to replace", "The table below compares", "compiled from" | Describe the subject. Name an old version only in a changelog or migration guide |
| 38 | Vague link: "associated with", "in connection with" | Name the relationship the source gives |
| 39 | Knowledge-limit hedge: "based on available information", a guess after "details are limited" | State what the source does not show, or delete |

## Language

| # | Pattern | Fix |
| --- | --- | --- |
| 7 | AI vocabulary: additionally, bolster, crucial, deep dive, delve, enduring, enhance, fostering, garner, interplay, intricate, landscape (abstract), meticulous, pivotal, quietly, showcase, tapestry (abstract), testament, underscore, vibrant | Use the plain word |
| 8 | A fancy way to say "is": "serves as", "stands as", "boasts", "features" | Write "is" or "has" |
| 9 | Not X but Y, in any form: "not just X, but Y", "X rather than Y", "This does not mean X. It means Y.", a clipped tail ", no guessing" | State the point directly. Keep a contrast only when the reader holds the belief it corrects |
| 10 | Forcing ideas into groups of three | Use the number the content has |
| 11 | Synonym cycling: one thing called by four names in one paragraph | Pick one name and repeat it |
| 12 | False range: "from X to Y" where X and Y are not on one scale | List the topics |

## Style

| # | Pattern | Fix |
| --- | --- | --- |
| 13 | Em dashes | Never use them. Use a period or a comma. No parentheses, en dashes, or hyphens as a substitute. If a thought needs separating, end the sentence |
| 14 | A colon as a mid-sentence connector | Keep colons for a list or an example. Otherwise rewrite so the point stands alone |
| 15 | Bold on every proper noun or acronym | Bold only what the reader must not miss |
| 16 | Inline-header list: a bold label and colon that restates the line, "**Performance:** Performance improved..." | Write it as prose. A bold lead-in that ends in a period, names the item, and is followed by new detail is fine |
| 17 | Title Case headings | Sentence case |
| 18 | Decorative emoji in headings and bullets | Remove. Status markers a command defines, such as 🔴 🟡 🟢 in `/b-review`, are vocabulary, not decoration |
| 19 | Curly quotes | Straight quotes |
| 40 | Several sentences in a row open with the same subject | Merge them, or open with the action. Repetition chosen for rhythm stays |
| 41 | A first sentence that restates its heading: "## Performance", then "Speed matters." | Delete it |

## Communication

| # | Pattern | Fix |
| --- | --- | --- |
| 20 | Chatbot phrases: "I hope this helps!", "Let me know if...", "Of course!", "Certainly!", "Found the smoking gun!" | Remove |
| 22 | Sycophancy: "Great question!", "You're absolutely right!" | Answer directly |
| 42 | A reply that rebuilds the context its reader already has, so the decision lands in the last line | Lead with the decision. Keep the one fact the reader lacks and the link they need |

## Staging

| # | Pattern | Fix |
| --- | --- | --- |
| 34 | A closer that restates or explains what came before: "That distinction matters.", "Let that sink in.", a row of fragments | Delete it. A short line stays only when it adds a fact |
| 35 | A run-up before the point: "Here's the thing", "Let's dive in", "Honestly?" | Delete the run-up and state the point |

## Filler

| # | Pattern | Fix |
| --- | --- | --- |
| 23 | Filler phrases: "in order to", "due to the fact that", "it is important to note that" | "to", "because", delete |
| 24 | Stacked hedging: "could potentially possibly be argued that it might" | One hedge: "may" |
| 25 | Generic conclusion: "The future looks bright." | State a specific plan or fact, or end without one |

## Jargon

| # | Pattern | Fix |
| --- | --- | --- |
| 26 | Abstract metaphor nouns: substrate, wedge, vector, locus, vantage, nexus, primitive (as a noun), harness (as a metaphor), surface (as in "API surface"), bedrock, scaffolding (as a metaphor), modality, paradigm, gold-plating, ratchet (as a metaphor), evacuate (for moving code), endgame, north star, flywheel | Use the concrete word: "substrate" becomes "base", "wedge in" becomes "add", "gold-plating" becomes "more than the job needs", "evacuate" becomes "move out" |

## Plain speech

| # | Pattern | Fix |
| --- | --- | --- |
| 27 | Saying how something feels instead of what it does: "SQL you can read", "types that follow your schema" | Name the mechanism or a number: "a column rename fails the build". If a sentence could appear unchanged in another project's docs, it says nothing about this one. Cut it |
| 28 | A sentence the reader has to parse twice | Split it, or drop clauses. One idea per sentence |
| 29 | Passive voice: "queries are validated" | Name the actor: "the compiler validates queries". Passive is fine only when the actor is unknown or does not matter |
| 30 | An adverb propping up a weak verb: "runs quickly", "significantly improves" | A stronger verb, or the number |
| 31 | The fancy synonym: utilize, leverage, facilitate, numerous, in the event that | use, use, help, many, if |
| 32 | Mannered prose: aphorisms ("wire it or delete it"), deep-sounding sayings ("at its core"), rhetorical fragments, personified code ("the plan holds it"), figurative verbs ("rides along", "stands on") | Say it literally |
| 33 | Over-compression: dropped articles, verbless fragments, arrows and abbreviations in prose. "Parser rejects bad date → exit 2, no write" | Whole sentences: "The parser rejects a bad date, exits with code 2, and writes nothing." Arrows stay legal in tables, index lists, and diagrams, where they are notation |

## Checked by final-check

`final-check.sh` runs once, when `/b-implement` has ticked every item of a task. It reports each line the task added to a Markdown file outside `knowledge-base/` that has an em dash, an en dash, a spaced hyphen used as a dash (rule 13), a curly quote (rule 19), or a phrase in the script data file. No check runs on a save while Claude writes. It skips code fences, indented code, inline code, text in straight double quotes outside frontmatter, and `> [!QUOTE]` blocks. Every other rule needs judgment, so the writer still owns it. When `markdownlint-cli2` is installed, it also lints those files against `.claude/rules/baoos.markdownlint.jsonc` and reports a finding in an added line the same way.

A phrase matches in any case, starting at a word boundary. A single word also matches its inflections, so `delve` catches "delves" and "delved". A rule 7 word with a technical sense, such as underscore, or one inside a product name, such as enhance in Markdown Preview Enhanced, stays off the phrase list.

The phrase list lives in `.claude/scripts/writing-phrases.tsv`, which `writing-check.sh` reads when it checks a file.

## How to apply

1. Write the text.
2. Scan it against the tables above. Rules 9, 34, 35, and 36 call for a fix on one sighting. Rules 24 and 29 count only when another pattern shares the paragraph, because a careful writer uses either on purpose.
3. Rewrite what matches. Keep the meaning and the intended tone.
4. Compare the rewrite with the original. It keeps every claim and adds no name, number, date, or quote the source lacks. When a sentence needs a missing detail, ask for it.
5. Scan again for rules 9, 10, 13, 16, and 34, which most often survive a rewrite.

To rewrite a whole file, pasted text, or a PR body, use the `bao-humanize` skill.

Adapted from the `unslop` skill in poteto's pstack (MIT License, © 2026 Lauren Tan). Rules 34 to 42 are adapted from blader's humanizer (MIT License, © 2025 Siqi Chen), which draws on Wikipedia's "Signs of AI writing".
