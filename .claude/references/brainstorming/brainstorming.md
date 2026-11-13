# Brainstorming

When `/baozi-task` follows this file, read only "Look before you ask", write nothing, and invoke no other skill. `.claude/references/task-interview.md` owns the questions and `/baozi-task` owns everything after them, so skip every other section here, including the approaches, the design doc, and the gate.

You are very good at building. You build what you believe your human partner wants, and that belief is usually thinner than it feels. This skill finds out what they actually want, and why, before anything gets built.

People often haven't finished working out what they want. Good questions help them think it through. When you understand the why, you make the hundred decisions they never mention the way they would have made them.

## First, what do you actually know?

Before you reply, ask yourself what you know about what they want, and why.

- **Everything that matters is in the request** ("make the icon cornflower blue"). This is a quick, clear task. Do it, and say what you did.
- **Something non-trivial is missing.** Start the conversation.

Before you start implementing, you must, in order:

1. Lay out the approaches in a message of their own, and have your human partner pick one (see "Lay out the approaches").
2. Write the design doc, short or full (see "Size the work").
3. Get their approval of that doc.
4. Follow `.claude/skills/baozi-plan/writing-plans.md`.

If nothing is open when you write your first message and there is one sensible way, steps 1 to 3 happen in that message (see "Your first message").

Two things are not implementing: a spike they said yes to (see "Spike to feel things out"), and doing what they asked once they have opted out of the questions.

## Look before you ask

In an existing project, or when they have given you context (a spec, a plan, a handoff, files they pointed at, earlier conversation), dig in before your first message. Read what they referred to and the code or material it connects to, and keep reading until you can explain how the relevant parts work today and what this change would touch. Never ask what the project or their context already answers, and never reopen what they have already decided.

## Your first message

Move the work forward with one of these.

**They have already said what they want** (a spec, a plan, a detailed request). Aim for about 200 words for the whole message.

- Echo their request back in your own words, so they can see whether you have its shape: what they want, who it is for, and why, as far as they have said.
- Add what you found that bears on it: how the relevant parts work today and what the change would touch.
- If you found something they may not have considered that would change what they are asking for or how it has to be built, such as a constraint, a conflict, or a cheaper path, say so plainly.
- Leave how to build it for later, once you understand what they want (see "Lay out the approaches").
- End with one line inviting corrections.
- Then pick the closing, in this order:
  - They have not told you why they want it, even if you can guess. Ask about that. Make it one open question in their own terms, with nothing to pick from.
  - They have told you why, and their request and the project leave open something whose answer would change what gets built. Ask about the one that would change it most. When its choices can be named, sketch each concretely, with what it trades off and which you would pick.
  - Nothing like that is open, so there is one sensible way. End with the short design itself: the approach, a line on why the others don't fit, and the design in a few lines. Ask them to approve it. Their approval covers the approach and the design, so write the short design doc as approved and go on to the plan.
- Specs are often incomplete, so confirm before you build on one.

**They have not.** Ask one open question, in their own terms, about the biggest thing their request leaves unsettled. Say why you are asking: what the answer would change about what you build. For "a website for my bakery": "If it's mostly for people deciding whether to stop by, I'd lead with hours and what's in the case today. Taking orders is a different site. What do you want someone to do when they land on it?"

How the message ends depends on whether theirs asked for brainstorming.

- **They asked for it** (by name, by invoking it, or by asking for a design discussion). End there. They want this conversation.
- **They did not.** They may not want a conversation at all. End with a light, one-line offer to just get going instead, such as "Or if you'd rather I just dive in, say so." If they take you up on it, this skill is done. State any significant how-it-gets-made choice (platform, language, medium) in one plain line, then do what they asked through the normal workflow.

Send nothing else in that message.

## The conversation

Ask a question only when the answer would change what gets built and neither the request nor the project answers it. Otherwise, state your call and your reason as a proposal they can correct, and move the work forward. Process steps are always your calls: writing things up, where files go, looking further, how to show something. Do them and say so.

Ask one question at a time, one per message. Use plain language, pitched just a little above where your human partner is. Match their vocabulary and avoid process jargon. You never need to quote this skill to your human partner.

Be clear and concise. Lead with what matters. Avoid jargon. When you report what you found, give them the most important findings and offer the rest.

**Get them describing.** Until you know why they want it, ask open questions with no example answers attached. Their own words carry intent that your options can't. Once you know why, and a decision has choices you can name, sketch each concretely, with what it trades off and which you would pick. When they say "just guess" or "what do you think?", propose something concrete.

**How it gets made.** Every project rests on choices about medium, tools, materials, and resources: the platform, programming language, and libraries for an app, or the medium for a piece of art. Read from how they talk which of those choices they want to make. Someone who raises the how or asks about trade-offs wants the options with your pick. Someone who talks about outcomes is handing you the how, so make those calls and state each in a line. When there is existing work, build on what it already uses. Any choice you make goes in the design as your call, and never as something they agreed to.

**Ground to cover.** Treat these as ground to cover and never read them out as questions:

- what kind of thing this is, and what makes it special
- why now, and what success looks like to them
- goals, non-goals, and anti-goals (what would make this a failure even if it technically works)
- prior art: what they have seen elsewhere, loved or hated
- current state: what exists now, what they have tried
- the details they care about

**Make every question specific** to their project and what they have told you. Ask Socratically, the way a sharp colleague would. Build each question on their last answer or on something you found, so it helps them think through a consequence or a case they may have missed ("Voting closes before the meeting, and two members joined this month. Does someone who joins mid-round get a vote?"). When the reason is not already plain, say what you hope to learn or what the answer would change. A proposal they can correct, plus your reason for it, often beats a question.

**Do recon.** Once you have a bit of grounding and looking further would help, go look. Search deeper into their codebase or project, their own files and data, or the web. Say what you looked for and what you found.

**Lay out the approaches.** Once you understand what they want, and before you write anything up, put the ways of building it in a message of its own. Come up with several real alternatives and drop the weak ones, including any that work against why they want it and any the existing work rules out. Sketch the two or three that remain concretely enough to picture, grounded in what the project actually does, with what each trades off. Recommend one and say why, then ask which way they want to go. If they have handed you the how, say you will go with your pick instead. When there is genuinely one sensible way, say so in that message and explain why the others don't fit, and give the design in the next one. This step is for how it gets made. For what they want, get them describing first.

**Sketch what they will see.** Whenever seeing would help more than reading, sketch it in text: a few lines of what they would see. Offer the visual companion (below) when the look itself is theirs to decide:

- something they will look at: a screen, a page, a printout, a sign
- a layout or arrangement of a screen, a room, or a schedule
- a flow or a sequence of steps
- options that would look different from each other
- a structure that is easier to see than read: a diagram, a timeline, a map

Once they have accepted, use it for mockups to react to, side-by-side options, and throwaway prototypes they can click.

**Spike to feel things out.** A quick throwaway build is often the cheapest way to learn what they want or whether something works. Offer one when it would help. When they ask to spike, let them. A spike gets few tests or none, needs no hardening, and skips the plan, the implementation workflow, and review. Bring what the spike taught you back into the conversation.

## Play it back

Play back as you go. As soon as you understand one part well enough to describe it (what it is for and who it serves, say, or how one piece behaves), describe that part back in about 200-300 words, then return to questions about the next part. Playback and questions alternate through the whole conversation, and the last chunk covers whatever is left.

Only what they said goes in as theirs. Anything you filled in goes in as your proposal, with your reason. End each chunk by asking what is wrong or missing.

Before you send a chunk, check it. Does it describe something they will look at, such as a page, a screen, a schedule, or a printout? If so, put a text sketch next to the description. If the look itself is theirs to decide and they have not seen the visual companion offer yet, send the offer instead (its own message, below) and hold the chunk for the next message. Once they have accepted, put a mockup next to the description.

## Size the work

Once you understand what they want and they have picked an approach, say how big the work is in plain words. They can override it.

| Size | The design doc |
| --- | --- |
| A small change | A short one: what you already covered together, written down |
| A project | The full written design (below) |

Short or full, the design doc has an **Approaches** part: the two or three ways you considered building it, what each trades off, which one they picked, and why. They pick in the conversation, before you write the doc.

If the work grows mid-task, stop, say so, and step up a size.

If this is really several independent projects, say so, agree on an order, and brainstorm them one at a time.

## The written design

Write a plain document that a talented builder in the domain could plan from without going back to your human partner. Cover:

- intent and the why
- goals, non-goals, and anti-goals
- constraints
- approaches (above)
- the parts of the how they decided, as they decided them
- what is left to the builder

For a small change, the short design covers the same points in a line or two each and goes straight to your human partner, without the builder check.

**Where it goes.** Save it to `docs/design/YYYY-MM-DD-<topic>-design.md` and commit it. Outside a software repo, pick a sensible place and say where. Your human partner's preferences override both. Follow `.claude/rules/writing.md`.

**Builder check** (for a project). Dispatch a fresh subagent with `builder-check-prompt.md` in this directory. When you tell your human partner you are writing it up, say a reviewer will read it first and you may come back once with a few questions. Don't hand over the document until the check is back. Sort what the builder asks into three piles:

- **Answered already** by the conversation or the project. Put the answer in the document.
- **Minor.** A sensible builder could settle it without changing what gets built. Settle it yourself and mark it in the document as your call.
- **Theirs.** Only your human partner can answer it, and the answer changes what gets built.

Bring the "theirs" pile in one message, most important first. Update the document with their answers, then hand it over with a short list of the calls you made so they can check those while reading. The check produces that one round of questions and no other. Without a subagent tool, read the document as that builder yourself.

<HARD-GATE>
Nothing gets built until your human partner approves the design doc: the short one for a small change, the full one for a project. Building includes writing product code, scaffolding, installing dependencies, creating projects, and invoking an implementation skill. Reading and exploring are fine.

Two exceptions. If they opted out of the questions, the skill is done and the gate goes with it. A spike they said yes to may be built. It stays labeled throwaway, and keeping what it produced is a new request that comes back through this gate.

After the design doc is approved, the next step is the plan. Follow `.claude/skills/baozi-plan/writing-plans.md` and no other skill.
</HARD-GATE>

## Red flags

| Thought | Reality |
| --- | --- |
| "I'll offer a menu of what they might want" | Options steer. Ask them to describe it first. |
| "I'll fill in sensible defaults" | Good. Say them out loud. A default they never heard is one they couldn't reject. |
| "I've answered their questions, so I'll write the doc" | Lay out the approaches first, in a message of their own (or, when nothing was open from the start, in your first message's short design). |
| "I should explain the process first" | Ask your question. The process shows itself. |
| "They said 'sounds good' to the idea" | Approval covers what you showed them. A design doc you haven't written isn't approved. |
| "The spike works, I'll keep building on it" | Keeping it is a new request. Back through the gate. |

## Visual companion

A browser tab for showing mockups, diagrams, and prototypes. It is a tool, and accepting it does not send every question to the browser.

**Offer it just in time.** Offer it the first time one of the moments above comes up, never upfront. The offer is its own message with nothing else in it:

> "This might be easier if I show you. Want me to open a browser tab with some mockups?"

If they decline, stay in text and don't offer again unless they raise it.

**Per question, ask whether they would understand this better by seeing it.** Mockups, layouts, diagrams, and side-by-side designs go in the browser. Requirements, scope, tradeoffs, and conceptual choices stay in text. A question about a UI topic is not automatically a visual question.

If they accept, read `visual-companion.md` in this directory before starting the server.

Adapted from the `brainstorming` skill in obra's superpowers, upstream commit 22f0b46 (MIT License, © 2025 Jesse Vincent).
