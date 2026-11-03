export const meta = {
  name: 'b-review-panel',
  description: 'Review a task with one reviewer per domain, merge findings by line, verify each red finding, and write review.md',
  whenToUse: 'Run only when typed. It does the same review as /b-review and spends more tokens than it.',
  phases: [
    { title: 'Scope', detail: 'one agent resolves the task, the base, the mode, and the domains' },
    { title: 'Review', detail: 'one bao-reviewer per selected domain' },
    { title: 'Merge', detail: 'findings on the same path and line become one' },
    { title: 'Verify', detail: 'one verifier per red finding tries to refute it' },
    { title: 'Write', detail: 'one agent writes review.md and runs the gate' },
  ],
}

const GRADES = ['🔴', '🟡', '🟢']
const RANK = { '🔴': 0, '🟡': 1, '🟢': 2 }

const SCOPE_SCHEMA = {
  type: 'object',
  properties: {
    task: { type: 'string' },
    stop: { type: 'string' },
    mode: { type: 'string', enum: ['full', 'delta', ''] },
    base: { type: 'string' },
    domains: { type: 'array', items: { type: 'string' } },
    standards: { type: 'array', items: { type: 'string' } },
  },
  required: ['task', 'stop', 'mode', 'base', 'domains', 'standards'],
}

const FINDINGS_SCHEMA = {
  type: 'object',
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          grade: { type: 'string', enum: GRADES },
          domain: { type: 'string' },
          path: { type: 'string' },
          line: { type: 'integer' },
          text: { type: 'string' },
        },
        required: ['grade', 'domain', 'path', 'line', 'text'],
      },
    },
  },
  required: ['findings'],
}

const VERDICT_SCHEMA = {
  type: 'object',
  properties: {
    refuted: { type: 'boolean' },
    reason: { type: 'string' },
    at: { type: 'string' },
  },
  required: ['refuted', 'reason', 'at'],
}

const WRITE_SCHEMA = {
  type: 'object',
  properties: {
    round: { type: 'integer' },
    carried: { type: 'integer' },
    fresh: { type: 'integer' },
    open_red: { type: 'integer' },
    yellow: { type: 'integer' },
    green: { type: 'integer' },
    refuted: { type: 'integer' },
    gate_exit: { type: 'integer' },
    page: { type: 'string' },
    comments_line: { type: 'string' },
  },
  required: ['round', 'carried', 'fresh', 'open_red', 'yellow', 'green', 'refuted', 'gate_exit', 'page', 'comments_line'],
}

const taskArg = typeof args === 'string' ? args.trim() : ''

phase('Scope')
const scope = await agent(
  `You are the scope step of the /b-review-panel workflow. Do what steps 2, 3, 5, 6, and 7 of .claude/commands/b-review.md say, and nothing else. Do not write review.md, do not review any code, and do not ask the user anything.
Task name: ${taskArg || '(none given, resolve it as step 2 says)'}
- Step 2 resolves the task. Step 3 runs diff-scope.sh and scope-check.sh. Step 5 runs skill-select.sh. Step 6 runs review-refs.sh. Step 7 runs review-delta.sh.
- Where those steps would ask the user, such as no task found, no base ref (diff-scope.sh exit 3), a scope violation (scope-check.sh exit 1), or nothing changed since the task was last touched, stop and put one sentence naming the reason in "stop". Leave mode and base empty and domains and standards as empty lists.
- Otherwise "stop" is an empty string, "task" is the resolved task name, "mode" and "base" are the first and second fields of review-delta.sh, "domains" is every skill name skill-select.sh selected, and "standards" is one line per page review-refs.sh printed, each in the form "<page> -> /b-knowledge <command>".`,
  { label: 'scope', phase: 'Scope', schema: SCOPE_SCHEMA },
)

if (!scope) {
  return { stopped: true, reason: 'The scope agent returned nothing.', next: '→ Next: /b-review' }
}
if (scope.stop) {
  return { stopped: true, reason: scope.stop, next: '→ Next: /b-review' }
}
if (!scope.domains.length) {
  return { stopped: true, reason: 'No review domain was selected.', next: '→ Next: /b-review' }
}

const deltaRule = scope.mode === 'delta'
  ? `This is a delta review, Round 2 or later. Read only git diff ${scope.base}..HEAD, plus plain git diff for uncommitted work. New findings come only from lines that diff changed. The comments domain still reads every comment the whole change added.`
  : `This is a full review. The whole change is the diff: git diff ${scope.base}..HEAD, plus plain git diff for uncommitted work.`

phase('Review')
const reviewed = await pipeline(
  scope.domains,
  (domain) => agent(
    `You review task ${scope.task} for one domain only: ${domain}.
Read .claude/skills/requesting-code-review/review-domains/${domain}.md in full, then every page in its knowledge-refs that exists and is filled. Pages not recorded: ${scope.standards.length ? scope.standards.join('; ') : 'none'}. For a domain whose page is not recorded, apply it in degraded mode and report only inconsistency within the diff itself.
Read knowledge-base/tasks/${scope.task}/requirement.md and check the diff against the task's stated behavior.
${deltaRule}
Put the domain's questions to the diff and nothing else. Return each finding with its grade, the domain "${domain}", the path, the line number, and the text.
- A finding needs a path and a line. No location, no finding.
- A 🔴 finding names how it fails: after the finding, a clause starting "so" names the input or state and the wrong outcome. Read the callers first. When no failure can be named, grade it 🟡 at most.
- 🔴 means it violates a recorded standard, breaks behaviour, or is a vulnerability. Everything else is 🟡 or 🟢. A 🔴 tied to a recorded standard names the knowledge-base page and line.
- Do not grade on personal preference. Zero findings is a valid answer. Never raise a grade to have something to report.
- Do not fix anything and do not write any file.`,
    { label: `review: ${domain}`, phase: 'Review', agentType: 'bao-reviewer', schema: FINDINGS_SCHEMA },
  ),
)

const failedDomains = scope.domains.filter((d, i) => !reviewed[i])
if (failedDomains.length) {
  log(`${failedDomains.length} domain reviewer returned nothing: ${failedDomains.join(', ')}`)
}

phase('Merge')
const raw = reviewed.filter(Boolean).flatMap((r) => r.findings)
const byLine = new Map()
for (const f of raw) {
  const key = `${f.path}:${f.line}`
  const seen = byLine.get(key)
  if (!seen) {
    byLine.set(key, { ...f, others: [] })
    continue
  }
  const stricter = RANK[f.grade] < RANK[seen.grade]
  const winner = stricter ? f : seen
  const loser = stricter ? seen : f
  const others = seen.others.slice()
  if (loser.domain !== winner.domain && !others.includes(loser.domain)) others.push(loser.domain)
  byLine.set(key, { ...winner, others })
}
const merged = [...byLine.values()].map((f) => ({
  grade: f.grade,
  domain: f.domain,
  path: f.path,
  line: f.line,
  text: f.others.length ? `${f.text} (also raised by ${f.others.join(', ')})` : f.text,
}))
log(`${raw.length} findings from ${scope.domains.length - failedDomains.length} reviewers merged into ${merged.length}`)

phase('Verify')
const reds = merged.filter((f) => f.grade === '🔴')
const verdicts = await pipeline(
  reds,
  (f) => agent(
    `Decide whether this 🔴 finding on task ${scope.task} is real.
Finding: (${f.domain}) ${f.path}:${f.line}: ${f.text}
Read the code at that location and its callers. The change under review is git diff ${scope.base}..HEAD plus uncommitted work.
You may refute the finding only by showing, at a file:line, the code that makes the named failure impossible. Put that file:line in "at" and the reason in "reason". When you are unsure or cannot check, set refuted to false and leave "at" empty. Do not edit any file.`,
    { label: `verify: ${f.path}:${f.line}`, phase: 'Verify', schema: VERDICT_SCHEMA },
  ),
)
const refutations = new Map()
reds.forEach((f, i) => {
  const v = verdicts[i]
  if (v && v.refuted === true && /\S+:\d+/.test(v.at || '')) {
    refutations.set(`${f.path}:${f.line}`, v.reason)
  }
})
log(`${refutations.size} of ${reds.length} red findings refuted`)

const decided = merged.map((f) => {
  const reason = refutations.get(`${f.path}:${f.line}`)
  return f.grade === '🔴' && reason !== undefined ? { ...f, refuted: true, reason } : f
})
const openRed = decided.filter((f) => f.grade === '🔴' && !f.refuted).length

phase('Write')
const written = await agent(
  `Write the review.md for task ${scope.task}, then run the gate and the page script.
Do what step 9 of .claude/commands/b-review.md says, including its delta-mode bullet, with these values:
- Skills: ${scope.domains.join(' · ')}
- Reviewer: b-review-panel
- Mode: ${scope.mode}, base ${scope.base}. Round and Commit follow step 9: Round is 1, or one more than the Round in the review.md this run replaces.
- Standards not recorded: ${scope.standards.length ? scope.standards.join('; ') : 'none'}
Findings from this run, as JSON. Write every one under its grade as "- [ ] (domain) path:line: text". A finding with "refuted": true is written ticked as "- [x] (domain) path:line: text · false positive: <reason>".
${JSON.stringify(decided, null, 2)}
Then run sh .claude/scripts/review-gate.sh . ${scope.task} and fix review.md until it does not exit 3. Then run sh .claude/scripts/review-html.sh . ${scope.task}. A non-zero exit from review-html.sh goes into "page" as the word failed and does not stop you.
Return the Round you wrote, how many findings you carried over from the last round, how many are new, the open 🔴, 🟡, and 🟢 counts in the file, how many findings are ticked as false positives, the last exit code of review-gate.sh, the page path, and the Comments: line the comments domain produced, or an empty string when it produced none.`,
  { label: 'write review.md', phase: 'Write', schema: WRITE_SCHEMA },
)

if (!written) {
  return { stopped: true, reason: 'The write agent returned nothing, so review.md may not exist.', next: '→ Next: /b-review' }
}

const round = written.round
const next = openRed === 0
  ? '→ Next: /b-ship'
  : round >= 3
    ? '→ Next: ask the user'
    : '→ Next: /b-implement-review-fix'

return {
  task: scope.task,
  skills: scope.domains,
  reviewer: 'b-review-panel',
  mode: scope.mode,
  base: scope.base,
  round,
  carried: written.carried,
  fresh: written.fresh,
  counts: { red: openRed, yellow: written.yellow, green: written.green, refuted: refutations.size },
  gate_exit: written.gate_exit,
  comments: written.comments_line,
  page: written.page,
  failed_domains: failedDomains,
  next,
}
