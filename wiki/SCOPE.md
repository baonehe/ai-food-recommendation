# Scope

Created: 2026-11-03 · Updated: 2026-11-03

## What this product does
<!-- kb:optional -->

A mini project that recommends dishes with AI. The backend owns the dish and price data, and the LLM may not invent a dish or a price. The problem statement, target users, and MVP features are not written yet, because Step 1 of the playbook is still open.

Source: `AI-Food-Recommendation-Engineering-Playbook.md`

## Our part of the work

Both frontend and backend. The whole repository is ours, including `apps/frontend`, `apps/backend`, and `docs`.

## Production access

Yes. We deploy the frontend to Vercel and the backend to Render, and we read the production logs ourselves. No deployment exists yet.

## Expected load
<!-- kb:optional -->

A mini project for learning and demos, with a few concurrent users and one backend process.
