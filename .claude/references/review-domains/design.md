---
name: design
triggers: always
knowledge-refs: ARCHITECTURE.md modules
---

# Design

## Vocabulary

- A **module** is a named unit that owns behaviour or data behind a boundary.
- An **interface** is the surface callers use to reach a module.
- A **deep module** has a small interface that hides substantial complexity. A **shallow module** exposes nearly as much complexity as it hides.
- A **seam** is a place where behaviour can vary without its callers changing.
- An **adapter** is an implementation that translates one boundary or protocol to another.

## Blocking 🔴

- Does a layer call something `ARCHITECTURE.md` says it must not?
- Is business logic placed where the architecture says it does not belong?
- Does a change that regenerates a file from a template or source (docs, generated code, config) overwrite a section a human had edited by hand, instead of preserving it?
- Does the change alter a shared contract, such as a public function signature, a shared type, a wire format, or a config default, with no Blast radius entry in `plan.md` naming what it could break?
- Does a change planned as a refactor alter behaviour a caller can observe, such as a return value, an error, or a side effect?

## Should fix 🟡

- Does a new interface have just one implementation, with no recorded boundary or imminent second implementation that justifies it? Name the simpler concrete module shape.
- Would deleting this new module, layer, or wrapper remove complexity without losing a behaviour or a recorded boundary? State what callers would use instead.
- Does a name hide what the code does or what a value means (Mysterious Name), so a reader must inspect the implementation?
- Are values that always travel together split across parameters or files (Data Clumps)?
- Are domain values plain strings or numbers whose validity every caller must remember (Primitive Obsession)?
- Does the same switch on a type or state recur in several places (Repeated Switches), so adding one case requires several edits?
- Does one rule change require edits across many modules (Shotgun Surgery)?
- Does code reach through a chain of objects to get the value or behaviour it needs (Message Chains), which ties it to the whole chain?
- Does a middle layer only forward calls without adding a policy (Middle Man)?
- Does a subtype inherit behavior it cannot honor or does not use (Refused Bequest)?

These eight smells are judgement calls. When `CONVENTIONS.md` permits one, cite that rule and raise no finding.

- Is this logic duplicated somewhere that already exists? Name the file.
- Does one function carry more than one reason to change?
- Would a caller have to know this function's internals to use it correctly?
- Can a changed type hold a state the business rules forbid, such as a shipped order with no address, where the type could make that state impossible to build?
- Can code outside a changed type break its invariant, through a public field, a setter, or a mutable collection it hands out?
- Is a module reaching into another module's internals rather than its interface?
- Is a function's cyclomatic complexity high enough that a reader can't hold its branches in their head at once?
- Was code removed or simplified without checking why it existed (caller, edge case, git blame) first?
- Is this changeset too large to review in one sitting (roughly 1000+ changed lines, or a single logical change bolted to an unrelated one)? Name a way to split it: stacked, by file group, horizontal (shared code first), or vertical (thin full-stack slice).
- Does this change push an already-large file further past a healthy size (~1000 total lines) instead of decomposing it first?
- Does adding a new dependency solve something the existing stack already solves, or is it unmaintained, unlicensed for this project, or carrying known vulnerabilities?
- Is a table, list, or count that a script can compute typed by hand, or does a doc, command map, or comment no longer match the code it describes?

## Suggestion 🟢

- When an interface, abstraction, or module is justified by a recorded project standard, say which standard settles the question and do not raise a preference finding.

- Is there a shape that would make the next similar change smaller?
- Is anything here unused, or written for a requirement that does not exist?
- Is there code nobody owns but something still depends on, sitting with neither an owner nor a deprecation plan?
