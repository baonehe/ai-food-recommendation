---
name: accessibility
triggers: /components/ .tsx .jsx .vue .svelte .html .css .scss
knowledge-refs: CONVENTIONS.md
---

# Accessibility

## Blocking 🔴

- Does the change fail a WCAG level that `CONVENTIONS.md` says the UI must meet?
- Can a keyboard user reach and operate every new interactive element with Tab, Enter, Space, and Escape, or does it respond only to a mouse click or hover?
- Does a button, link, icon-only control, or form field have no accessible name: no visible text, no `<label>`, no `aria-label`?
- Does an image that carries meaning have no `alt` text?
- Is colour the only thing that tells the user a state, such as an error, a required field, or the selected tab?
- Is `outline: none` or `outline: 0` set on a focusable element with no other visible focus style in its place?
- Does a dialog or drawer open without moving focus into it, let Tab reach the page behind it, or close without returning focus to the control that opened it?
- Does a drag interaction, such as reordering, resizing, or a slider, have no click or keyboard alternative (WCAG 2.2 SC 2.5.7)?
- Does the change touch the UI while the task's `test-report.md` has nothing under `## Browser check`, so nobody looked at it in a real browser?

## Should fix 🟡

- Does text fall below a 4.5:1 contrast ratio against its background (3:1 for large text), or does a control's border or icon fall below 3:1 (SC 1.4.3, SC 1.4.11)? Measure the ratio. Never judge contrast by eye.
- Can a sticky header, cookie banner, or chat widget cover the element that has focus (SC 2.4.11)?
- Is a pointer target smaller than 24×24 CSS pixels, with no spacing around it that makes up the difference (SC 2.5.8)?
- Does a motion, parallax, or auto-playing animation run with no `prefers-reduced-motion` check?
- Is a `div` or `span` given a click handler and a `role` where a native `button`, `a`, or `input` would do the job with no extra code?
- Does a `role` or `aria-*` attribute contradict the element it sits on, or point at an `id` that does not exist?
- Does a form error appear only visually, with no `aria-describedby` or live region that tells a screen reader it appeared?
- Does a multi-step form ask again for something the user already entered in an earlier step (SC 3.3.7)?
- Does a decorative image have non-empty `alt` text that a screen reader will read aloud?

## Suggestion 🟢

- Would a 44×44 pixel target make a control that people tap often easier to hit?
- Does the heading order skip a level, so a screen-reader user who moves by heading loses the page's structure?
