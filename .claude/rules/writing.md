# Writing rules

Created: 2026-10-01 · Updated: 2026-11-06

These patterns make English prose read as machine-written. They apply to all English text: docs, skill and command files, code comments, commit messages, PR descriptions. Rules 20, 22, and 42 apply to chat in any language too.

Each pattern is a model's default wording, the kind that fits any reader. Write for one reader, and treat a default no table names the same way.

Rule numbers are stable ids. A removed rule leaves a gap; never renumber.

## Scope

- Component syntax from `.claude/rules/components.md` stays as that file defines it.
- Command, skill, file, and API names keep their own spelling and case.
- Quoted text keeps its original wording.

## Content

| # | Pattern | Fix |
| --- | --- | --- |
| 3 | An -ing tail: "highlighting...", "ensuring...", "showcasing..." | Delete, or make it a sentence with a real source |
| 5 | Vague attribution: "Experts believe", "Industry reports suggest" | Name the source, or delete |
| 36 | Arguing with no one: "To be clear", "A tempting approach would be" | Delete the objection nobody raised. Keep any real claim in it |
| 37 | Text about itself: "This function was added to replace", "The table below compares" | Describe the subject. Name an old version only in a changelog or migration guide |
| 38 | Vague link: "associated with", "in connection with" | Name the relationship |
| 39 | Knowledge-limit hedge: "based on available information" | Say what the source does not show, or delete |

## Language

| # | Pattern | Fix |
| --- | --- | --- |
| 7 | AI vocabulary: additionally, bolster, crucial, deep dive, delve, enduring, enhance, fostering, garner, interplay, intricate, landscape (abstract), meticulous, pivotal, quietly, showcase, tapestry (abstract), testament, underscore, vibrant | Use the plain word |
| 8 | "serves as", "stands as", "boasts", "features" in place of "is" | Write "is" or "has" |
| 9 | Not X but Y, in any form: "not just X, but Y", "X rather than Y", "This does not mean X. It means Y.", a clipped tail ", no guessing" | State the point. Keep a contrast only when the reader holds the belief it corrects |
| 10 | Groups of three by habit | Use the count the content has |
| 11 | One thing called by several names in one paragraph | Pick one name and repeat it |
| 12 | "from X to Y" where X and Y share no scale | List the topics |

## Style

| # | Pattern | Fix |
| --- | --- | --- |
| 13 | Em dashes | Never. Use a period or a comma, and no parentheses, en dashes, or hyphens in their place |
| 14 | A colon joining two clauses | Keep colons for a list or an example |
| 15 | Bold on every name or acronym | Bold only what the reader must not miss |
| 16 | A bold label that restates its line: "**Performance:** Performance improved..." | Write prose. A bold lead-in that ends in a period and is followed by new detail is fine |
| 17 | Title Case headings | Sentence case |
| 18 | Decorative emoji in headings and bullets | Remove. Status markers a command defines, such as 🔴 🟡 🟢, stay |
| 19 | Curly quotes | Straight quotes |
| 40 | Several sentences in a row open with the same subject | Merge them, or open with the action |
| 41 | A first sentence that restates its heading | Delete it |

## Communication

| # | Pattern | Fix |
| --- | --- | --- |
| 20 | Chatbot phrases: "I hope this helps!", "Let me know if...", "Certainly!" | Remove |
| 22 | Sycophancy: "Great question!", "You're absolutely right!" | Answer directly |
| 42 | A reply that rebuilds context the reader has, so the decision lands last | Lead with the decision. Add only the fact and link the reader lacks |

## Staging

| # | Pattern | Fix |
| --- | --- | --- |
| 34 | A closer that restates what came before: "That distinction matters.", "Let that sink in." | Delete it. Keep a short line only when it adds a fact |
| 35 | A run-up: "Here's the thing", "Let's dive in", "Honestly?" | Delete it |

## Filler

| # | Pattern | Fix |
| --- | --- | --- |
| 23 | "in order to", "due to the fact that", "it is important to note that" | "to", "because", delete |
| 24 | Stacked hedges: "could potentially possibly be argued" | One hedge, "may". Counts only when another pattern shares the paragraph |
| 25 | Generic conclusion: "The future looks bright." | State a plan or a fact, or stop |

## Jargon

| # | Pattern | Fix |
| --- | --- | --- |
| 26 | Metaphor nouns: substrate, wedge, vector, locus, vantage, nexus, primitive (noun), harness (metaphor), surface ("API surface"), bedrock, scaffolding (metaphor), modality, paradigm, gold-plating, ratchet (metaphor), evacuate (moving code), endgame, north star, flywheel | The concrete word: substrate is "base", wedge in is "add", gold-plating is "more than the job needs", evacuate is "move out" |

## Plain speech

| # | Pattern | Fix |
| --- | --- | --- |
| 27 | How it feels instead of what it does: "SQL you can read" | Name the mechanism or a number. Cut a sentence that would fit any project's docs |
| 28 | A sentence that needs two reads | Split it. One idea per sentence |
| 29 | Passive voice: "queries are validated" | Name the actor, unless it is unknown or does not matter. Counts only when another pattern shares the paragraph |
| 30 | An adverb propping up a verb: "runs quickly" | A stronger verb, or the number |
| 31 | utilize, leverage, facilitate, numerous, in the event that | use, use, help, many, if |
| 32 | Mannered prose: aphorisms, "at its core", personified code ("the plan holds it"), figurative verbs ("rides along") | Say it literally |
| 33 | Over-compression: dropped articles, verbless fragments, arrows in prose | Whole sentences. Arrows stay in tables, index lists, and diagrams |

## Checks

`final-check.sh` catches rules 13 and 19 and the phrases in `.claude/scripts/writing-phrases.tsv`. A rule 7 word with a technical sense, such as underscore, or one inside a product name stays off that list. Every other rule needs judgment. To rewrite a whole text, use the `baozi-humanize` skill.

Adapted from the `unslop` skill in poteto's pstack (MIT License, © 2026 Lauren Tan). Rules 34 to 42 are adapted from blader's humanizer (MIT License, © 2025 Siqi Chen), which draws on Wikipedia's "Signs of AI writing".
