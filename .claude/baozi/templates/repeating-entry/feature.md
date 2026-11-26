# {{NAME}}

Created: {{DATE}} · Updated: {{DATE}}

<!-- kb:unfilled -->

<!-- One paragraph on what a user can do with this feature, in the user's
     words. Leave out routes, classes, and tables, because a recipe that
     names an implementation detail breaks the day the code moves. -->

## Sub-features
<!-- One short id per behavior, with one line saying what it does. The ids let
     a proof name exactly which behavior it covered, so a run that drove only
     one entry point cannot be reported as covering the feature.
     Example: `search-empty` shows a complete empty state for a query with no
     matches. -->

## How to get to it
<!-- Every entry point a user has, each as an action they take: the button
     they choose, the key they press, the command they run. List all of them,
     because a proof that drives one convenient entry point is incomplete
     when the map names others. -->

## Driving it
<!-- Start with a `Preconditions:` list of the state the app must be in. Then
     one labeled bullet per step, pairing the user's action with the exact
     command that performs it and the result that can be observed. Prefer
     stable handles (ARIA roles and names, data attributes, prompt strings)
     over coordinates and tab order. End with a Proof bullet that names the
     evidence to capture and where it goes. -->

## Failure cases
<!-- One line per way the feature must fail safely, with the result a user
     sees, such as a save the server refuses, which must show an error and
     never Saved. The live step of /baozi-build drives at least one of
     them. -->

## Gotchas
<!-- Traps that waste or invalidate a verification run: a key that types
     instead of acting while a field has focus, a debounce that needs a wait
     on a condition instead of a fixed sleep, state that one step leaves
     behind for the next. Say what to do instead. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
