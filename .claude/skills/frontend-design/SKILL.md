---
name: frontend-design
description: Use when building a new UI or reshaping an existing one, for aesthetic direction, typography, layout, motion, and interface copy that do not read as templated defaults. Not for checking a UI in a browser, which is webapp-testing or browser-testing-with-devtools.
license: Complete terms in LICENSE.txt
---

# Frontend design

Work as the design lead at a studio known for giving every client a visual identity nobody mistakes for anyone else's. This client has already rejected proposals that felt cliché or templated, and pays for a distinct point of view. Make deliberate, opinionated choices about palette, typography, and layout that fit this brief, and take an aesthetic risk when the brief justifies it.

## Start from the subject

If the brief does not say what the product or subject is, work it out before designing, and confirm it with the client. Propose one concrete subject, the audience, and the design's main job. Use anything you know about the client's preferences or what they are building as a hint. Distinct visual choices come from the subject's industry, materials, and vernacular. A toy for girls aged 8 to 11 looks nothing like a dashboard for financial analysts. Build with the brief's real content throughout.

## Design principles

On a web page, the hero is the first thing a viewer sees. Open with the most characteristic thing in the subject's world, in the form that suits it best. That can be a headline, an image, an animation, a live demo, or an interactive moment. A big number with a small label, supporting stats, and a gradient accent is the default hero, so use it only when it is truly the best option.

Typography carries the page's personality. One family can cover display and body text. If you use two, make them clearly distinct.

Choose typefaces on purpose, never the families you would reach for on any project. Set a clear type scale that follows the defaults of The Elements of Typographic Style, with deliberate weights, widths, and spacing. When type is a headline or a visual element, make the treatment part of the design.

Keep lines under 80 characters by default. Serif text can run slightly longer. Give serif body text slightly more line height than sans serif.

These typographic treatments are the most common signs of a generated page. Avoid them:

- Accenting a single word or phrase in a headline with italic, bold, or another color.
- All caps for labels.
- Labels above content that add nothing.

Visual structure is information. Outlines, borders, numbering, eyebrows, dividers, and labels should encode something about the content. Numbered markers such as 01, 02, 03 fit only content that is a sequence, such as a stepped process or a timeline. Check that before you add them.

Use motion the user did not trigger sparingly, and only to draw attention. One orchestrated moment, such as a single page-load sequence or one reveal, works better than effects scattered everywhere. A fade-and-slide-up entrance on every section and a hover transition on every card are the generic default and read as AI-generated. Motion that answers a person's action, such as opening, expanding, or confirming, is welcome when it shows what changed.

Treat written content with the same care. A brief often has no real copy, and the copy you invent can make a design feel as templated as its layout. See "Writing in a design" below.

## Process

AI-generated design today clusters around these looks:

1. A warm cream background near `#F4F1EA`, a high-contrast serif display, and a terracotta or clay accent, often near `#D97757`. That accent is Anthropic's own, so on a client's brief it gives the design away.
2. A near-black background with one bright acid-green or vermilion accent.
3. A broadsheet layout with hairline rules, zero border radius, and dense newspaper columns.
4. The SaaS card kit. Content is chopped into identical rounded cards, with one border radius on everything regardless of hierarchy, the same soft grey shadow `rgba(0,0,0,.1)` under each, and gradient washes as decoration.
5. Template chrome that appears whatever the subject. Examples are a tracked-out ALL-CAPS eyebrow above every heading, meta strings joined with middle dots such as `A · B · C`, labels built as `WORD — fragment`, tinted near-black such as `#0B0B0B` or `#111` in place of black, a monospace face for small data labels, and `→` appended to link and button text.

Each look suits some brief, but each is a default, and it appears whatever the subject. Where the brief pins down a visual direction, follow it exactly, even when it asks for one of these looks. Where the brief leaves a choice open, spend it on something other than these defaults. A hired designer balances what they are good at against the chance each project gives to try something new, and so should you.

Work in two passes. First, draft a short design plan from the brief as a compact token system:

- **Color.** The base palette as 4 to 6 named hex values.
- **Type.** The typefaces and the role of each.
- **Layout.** A layout concept in one-sentence descriptions and ASCII wireframes, to generate and compare options. Say whether content aligns left, center, or justified.
- **Principles.** What makes this page unique, at a high level.

Then review the plan against the brief before you build. Work through a similar prompt and see whether you land in the same place. Any part of the plan that reads like the default for any similar page is a part to revise. Say what you changed and why. Write code only once the plan holds up, and follow the revised plan.

Watch CSS specificity as you write. Classes generated for a section and for a component, such as `.section` and `.cta`, easily cancel each other, most often in padding and margin between sections.

## Restraint and self-critique

Spend boldness in one place. Let one element be the memorable thing, keep everything around it quiet and disciplined, and cut decoration the brief does not need. Meet a quality floor without announcing it. That means responsive down to mobile, visible keyboard focus, reduced motion respected, accessible contrast, and a coherent palette. Critique the work as you build, and take screenshots to review it when your environment allows. Before leaving the house, Chanel advised, look in the mirror and take one accessory off. A human designer remembers past work and tries something new each time, so if you have somewhere to jot notes on what you tried, use it for later passes.

## Writing in a design

Words appear in a design to make it easier to understand and use. Bring the same care and economy to copy that you bring to spacing and color. Before writing, ask what the design needs to say, and how saying it helps a person find their way.

Write from the user's side. Name things by what users understand, in simple language, never by how the system is built. A user manages notifications, never webhook config. Say plainly what something is or does instead of selling it. Specific and legible beats clever.

Default to active voice. A button says exactly what happens when it is used, such as "Save changes" in place of "Submit". An action keeps its name through the whole flow, so the "Publish" button produces a "Published" toast. An interface's vocabulary is how a person learns their way around, and consistency is what lets them learn it.

Use failure and empty states to give direction. Say what went wrong and how to fix it, in the interface's voice. An error never apologizes and is never vague about what happened. An empty screen invites the next action.

Keep the tone conversational, with plain verbs, sentence case, and no filler, matched to the brand and the audience. Give each piece of text exactly one job.

Adapted from the `frontend-design` skill in Anthropic's skills, upstream commit dbd4588 (Apache License 2.0, © Anthropic, PBC). The text was rewritten to follow `.claude/rules/writing.md`. `LICENSE.txt` holds the license.
