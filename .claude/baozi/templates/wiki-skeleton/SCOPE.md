---
tier: required
retired:
  - old: "## What this product does, and for whom"
    new: "## What this product does"
  - old: "## Who uses it, and what a bad day looks like for each"
  - old: "## What we own, and how far"
    new: "## Our part of the work"
  - old: "## Where our work stops, and what we are explicitly not responsible for"
  - old: "## Who approves the work, and who decides a business rule"
---
# Scope

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

## What this product does
<!-- kb:optional -->
<!-- One paragraph in plain language. Written from the project's own README
     or docs, with a pointer to them, never asked. Left blank when no doc
     says it. -->

## Our part of the work
<!-- Backend, frontend, or both. When the repository holds more than our
     part, name the folders or services that are ours.
     Example: Backend only. apps/api and packages/db are ours; apps/web
              belongs to the frontend team -->

## Production access
<!-- Whether we can deploy to production or read its data and logs. When we
     cannot, say who does it for us.
     Example: No. We merge to dev, and the client's ops team deploys and
              reads the production logs -->

## Expected load
<!-- kb:optional -->
<!-- The traffic or concurrency the product is built for, so a review can
     judge a change against it. Left blank when nobody has said.
     Example: An internal tool used by 20 staff, one process
     Example: A public API at about 50 requests a second at peak, four
              worker processes -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
