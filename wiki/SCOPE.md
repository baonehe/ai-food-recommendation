# Scope

Created: 2026-11-03 · Updated: 2026-12-18

## What this product does
<!-- kb:optional -->

baozi-food, a mini project where Baozi, a chat agent, suggests dishes in Ho Chi Minh City from the user's profile, location, and time. The backend owns the dish and price data, and the agent may not invent a dish or a price.

Source: `docs/PRD.md`

## Our part of the work

Both frontend and backend. The whole repository is ours, including `apps/frontend`, `apps/backend`, and `docs`.

## Production access

Yes. We deploy the frontend to Vercel and the backend to Render, and we read the production logs ourselves. No deployment exists yet.

## Expected load
<!-- kb:optional -->

A mini project for learning and demos, with a few concurrent users and one backend process.
