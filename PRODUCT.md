# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

People who choose what to eat and give the product a profile: area, budget per meal, cuisines, spice level, diet, allergies, foods they avoid, meal times, dining mode, and nutrition goal. The profile is tied to an account.

The owner has not yet confirmed who the primary user is, in what situation they use the product, or what job they are doing. Step 1 of `AI-Food-Recommendation-Engineering-Playbook.md` ("define the problem statement and target users") is still open. The owner builds the project to learn.

## Product Purpose

The product recommends dishes with AI. It is a mini project for learning and demos, with a few concurrent users and one backend process. Success criteria are not defined yet and belong to Step 1 of the playbook.

## Positioning

The backend owns the dish and price data. The LLM turns a free-text question into filters and writes a friendly explanation, and it may pick only dishes from the candidate list that the service returns. A dish or a price comes only from the database. Allergy and diet are hard filters in the service, so a dish with the user's allergen is never recommended and the LLM never states that a dish is free of an allergen.

Source: `knowledge-base/ARCHITECTURE.md`, `knowledge-base/GLOSSARY.md`.

## Operating Context

Local development runs through Docker Compose. The planned deployment is the frontend on Vercel and the backend on Render, and no deployment exists yet. Login is planned through Supabase Auth with email and password. The profile is planned as required at the first login and editable at any time.

## Capabilities and Constraints

- The interface copy is Vietnamese. The page copy that exists today is English placeholder text and has not been translated.
- A price belongs to one dish at one restaurant. A dish has no price on its own.
- Terms with a fixed meaning are Profile, Hard filter, Candidate list, and Price. `knowledge-base/GLOSSARY.md` defines them.
- Each engineering phase adds at most one or two new technologies, because the purpose is learning.
- Undecided: the primary user and success criteria (Step 1), the AI agent's name and voice, and the design system (Step 2).

## Brand Commitments

- "AI Food Recommendation" is the working name of the repository. It is not a binding brand name.
- The AI agent will get a personal profile that the owner writes and hard-codes later. The profile sets the agent's name, its tone of voice, and related traits. None of it is defined yet.

## Evidence on Hand

- An Excel file of restaurants, dishes, and prices exists with the owner. It is not in the repository, and its path and columns are not recorded here.
- The repository holds no real restaurant, dish, price, user, or testimonial data. Future work must not invent any of them.
- The set of 20 to 30 sample questions with expected results, planned in Step 1 of the playbook, does not exist yet.

## Product Principles

- The database is the only source of dishes and prices, and the AI never adds one.
- A user's allergy or diet is never traded for relevance.
- The backend chooses the dishes and the AI explains the choice.
- The interface speaks Vietnamese and, once the owner defines it, in the voice of the AI agent's profile.
- The product stays small enough to learn from, with at most one or two new technologies per phase.

## Accessibility & Inclusion

WCAG 2.2 AA is the recorded standard, from `knowledge-base/CONVENTIONS.md`. Users with allergies depend on clear and exact information about what a dish contains.
