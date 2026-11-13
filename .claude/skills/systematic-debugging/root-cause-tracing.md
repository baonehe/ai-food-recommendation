# Root cause tracing

## Overview

Bugs often manifest deep in the call stack (git init in wrong directory, file created in wrong location, database opened with wrong path). Your instinct is to fix where the error appears, but that's treating a symptom.

**Core principle:** Trace backward through the call chain until you find the original trigger, then fix at the source.

## When to use

**Use when:**

- Error happens deep in execution (not at entry point)
- Stack trace shows long call chain
- Unclear where invalid data originated
- Need to find which test/code triggers the problem

## The tracing process

### 1. Observe the symptom

```text
Error: git init failed in ~/project/packages/core
```

### 2. Find immediate cause

**What code directly causes this?**

```typescript
await execFileAsync('git', ['init'], { cwd: projectDir });
```

### 3. Ask: What called this?

```typescript
WorktreeManager.createSessionWorktree(projectDir, sessionId)
  → called by Session.initializeWorkspace()
  → called by Session.create()
  → called by test at Project.create()
```

### 4. Keep tracing up

**What value was passed?**

- `projectDir = ''` (empty string!)
- Empty string as `cwd` resolves to `process.cwd()`
- That's the source code directory!

### 5. Find original trigger

**Where did empty string come from?**

```typescript
const context = setupCoreTest(); // Returns { tempDir: '' }
Project.create('name', context.tempDir); // Accessed before beforeEach!
```

The fix made `tempDir` a getter that throws when read before `beforeEach`. Defense in depth then added a check at each layer: `Project.create()` validates the directory, `WorkspaceManager` rejects an empty one, a `NODE_ENV` guard refuses `git init` outside the temp dir, and a stack trace is logged before `git init`.

## Adding stack traces

When you can't trace manually, add instrumentation:

```typescript
// Before the problematic operation
async function gitInit(directory: string) {
  const stack = new Error().stack;
  console.error('DEBUG git init:', {
    directory,
    cwd: process.cwd(),
    nodeEnv: process.env.NODE_ENV,
    stack,
  });

  await execFileAsync('git', ['init'], { cwd: directory });
}
```

**Run and capture:**

```bash
npm test 2>&1 | grep 'DEBUG git init'
```

**Analyze stack traces:**

- Look for test file names
- Find the line number triggering the call
- Identify the pattern (same test? same parameter?)

## Finding which test causes pollution

If something appears during tests but you don't know which test:

Use the bisection script `find-polluter.sh` in this directory. It runs the tests and checks the path from the working directory, so run it from the project root:

```bash
bash .claude/skills/systematic-debugging/find-polluter.sh '.git' 'src/**/*.test.ts'
```

Runs tests one-by-one, stops at first polluter. See script for usage.

## Key principle

**NEVER fix just where the error appears.** Trace back to find the original trigger.

## Stack trace tips

- **In tests:** use `console.error()`, not logger, since logger may be suppressed
- **Before operation:** log before the dangerous operation, not after it fails
- **Include context:** directory, cwd, environment variables, timestamps
- **Capture stack:** `new Error().stack` shows the complete call chain
