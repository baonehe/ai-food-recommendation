# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

People in Ho Chi Minh City who decide where to eat. Each account has its own profile, history, and conversations. The owner is the first user, and sample scenarios come from the owner's real meals. The owner builds the project to learn.

Source: `docs/PRD.md`.

## Product Purpose

Baozi, a chat agent, suggests one to three dishes that are open, nearby, and within budget, says why, and refines the suggestion as the user talks. It is a mini project for learning and demos, with a few concurrent users and one backend process. Success criteria are in `docs/PRD.md`: zero hard-constraint violations, at least 80% of quality scenarios met, a first suggestion within 10 seconds at p95, OpenAI spend at most $5 a month, and real use by the owner.

## Positioning

The backend owns the dish and price data. The agent sees dishes only through backend tools, and the tools apply every hard constraint and every relaxation cap. The agent returns dish IDs and an explanation, and the UI builds each dish card from the database. A dish or a price comes only from the database, and the agent never states a price or says that a dish lacks an ingredient.

Source: `docs/PRD.md`, `wiki/decisions/2026-12-18-recommend-through-an-agent.md`, `wiki/GLOSSARY.md`.

## Operating Context

Local development runs through Docker Compose. Production runs the frontend on Vercel and the backend on Render in Singapore, with Supabase in Singapore; `docs/deploy.md` has the details. Login is planned through Supabase Auth with email and password. The profile is required at first login and editable at any time. The app uses the browser location when the user allows it, and default areas otherwise. Areas are the 168 new wards and communes, and old district names still work. When the AI fails or a spend limit is reached, the backend answers without the LLM.

## Capabilities and Constraints

- The interface copy is Vietnamese. The page copy that exists today is English placeholder text and has not been translated.
- A price is the range of one dish at one restaurant. A dish has no price on its own.
- Terms with a fixed meaning are defined in `wiki/GLOSSARY.md`, including Profile, Hard constraint, Limited constraint, Preference, Candidate list, Price, Session, Choice, and Fallback.
- The data has no ingredients, so the MVP has no allergy or nutrition settings. It has no spice setting either: the MVP stores and returns the spice level of a dish, but does not use it in the profile, the search, or the agent.
- Each engineering phase adds at most one or two new technologies, because the purpose is learning.
- Undecided: the design system (Step 2) and the OpenAI model (Step 3).

## Brand Commitments

- The product is named baozi-food, written in lowercase. The repository keeps its name `ai-food-recommendation`.
- The agent inside the product is named Baozi. It calls itself "tui", calls the user "bạn", and speaks cheerfully, in at most three sentences per reply.
- Whatever the voice, Baozi never states a price, never says a dish lacks an ingredient, never promises a restaurant is open, and never claims to be a person.

## Evidence on Hand

- The owner keeps the link to a public Google Sheet of Ho Chi Minh City restaurants compiled by a third party. On 2026-12-18 it had 445 rows, about 434 restaurants in 18 districts, one signature dish per row, and no coordinates. It is not in the repository and must not be.
- The repository holds no real restaurant, dish, price, user, or testimonial data. Future work must not invent any of them. Test fixtures use restaurants with plainly fake names.
- 27 quality eval scenarios, approved by the owner, are in `docs/eval-scenarios.md`.

## Product Principles

- The database is the only source of dishes and prices, and the agent never adds one.
- Safety lives in the backend tools, not in the prompt. The agent cannot turn off a hard constraint.
- The product never claims to know what a dish contains. Every result tells the user to ask the restaurant about allergies.
- The interface speaks Vietnamese, in Baozi's voice.
- The product stays small enough to learn from, with at most one or two new technologies per phase.

## Accessibility & Inclusion

WCAG 2.2 AA is the recorded standard, from `wiki/CONVENTIONS.md`. Users with allergies depend on the product being honest that it does not know what a dish contains.
