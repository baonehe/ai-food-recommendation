export const meta = {
  name: 'baozi-review-panel',
  description: 'Review a task with one reviewer per domain, merge findings by line, verify each red finding, and write review.md',
  whenToUse: 'Run only when typed. It does the same review as /baozi-review and spends more tokens than it.',
  phases: [
    { title: 'Scope', detail: 'one agent resolves the task, the base, the mode, and the domains' },
    { title: 'Review', detail: 'one baozi-reviewer per selected domain' },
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
    base_kind: { type: 'string', enum: ['commit', 'tree', ''] },
    domains: { type: 'array', items: { type: 'string' } },
    standards: { type: 'array', items: { type: 'string' } },
  },
  required: ['task', 'stop', 'mode', 'base', 'base_kind', 'domains', 'standards'],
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
    test_gate_exit: { type: 'integer' },
    page: { type: 'string' },
    comments_line: { type: 'string' },
  },
  required: ['round', 'carried', 'fresh', 'open_red', 'yellow', 'green', 'refuted', 'gate_exit', 'test_gate_exit', 'page', 'comments_line'],
}

const taskArg = typeof args === 'string' ? args.trim() : ''

phase('Scope')
const scope = await agent(
  `You are the scope step of the /baozi-review-panel workflow. Do what steps 1, 2, 4, 5, and 6 of .claude/skills/baozi-review/SKILL.md say, and nothing else. Do not write review.md, do not review any code, and do not ask the user anything.
Task name: ${taskArg || '(none given, resolve it as step 1 says)'}
- Step 1 resolves the task. Step 2 runs diff-scope.sh and scope-check.sh. Step 4 runs skill-select.sh. Step 5 runs review-refs.sh. Step 6 runs review-delta.sh.
- Where those steps would ask the user, such as no task found, no base ref (diff-scope.sh exit 3), a scope violation (scope-check.sh exit 1), or nothing changed since the task was last touched, stop and put one sentence naming the reason in "stop". Leave mode, base, and base_kind empty and domains and standards as empty lists.
- Otherwise "stop" is an empty string, "task" is the resolved task name, "mode" and "base" are the first and second fields of review-delta.sh, "base_kind" is "tree" when it prints a third field tree and "commit" otherwise, "domains" is every skill name skill-select.sh selected, and "standards" is one line per page review-refs.sh printed, each in the form "<page> -> /baozi-knowledge <command>".`,
  { label: 'scope', phase: 'Scope', schema: SCOPE_SCHEMA },
)

if (!scope) {
  return { stopped: true, reason: 'The scope agent returned nothing.', next: '→ Next: /baozi-review' }
}
if (scope.stop) {
  return { stopped: true, reason: scope.stop, next: '→ Next: /baozi-review' }
}
if (!scope.domains.length) {
  return { stopped: true, reason: 'No review domain was selected.', next: '→ Next: /baozi-review' }
}

const deltaCommand = `sh .claude/scripts/review-delta.sh . ${scope.task} --diff`
const deltaRule = scope.mode === 'delta'
  ? `This is a delta review, Round 2 or later. Read only the output of ${deltaCommand}, which holds what changed since base ${scope.base}${scope.base_kind === 'tree' ? ", the last round's Tree snapshot" : ''}. New findings come only from lines that diff changed. The comments domain still reads every comment the whole change added.`
  : `This is a full review. The whole change is the diff: git diff ${scope.base}..HEAD, plus plain git diff for uncommitted work.`

phase('Review')
const reviewed = await pipeline(
  scope.domains,
  (domain) => agent(
    `You review task ${scope.task} for one domain only: ${domain}.
Read .claude/references/review-domains/${domain}.md in full, then every page in its knowledge-refs that exists and is filled. Pages not recorded: ${scope.standards.length ? scope.standards.join('; ') : 'none'}. For a domain whose page is not recorded, apply it in degraded mode and report only inconsistency within the diff itself.
Read knowledge-base/tasks/${scope.task}/requirement.md and check the diff against the task's stated behavior.
${deltaRule}
Put the domain's questions to the diff and nothing else. Return each finding with its grade, the domain "${domain}", the path, the line number, and the text.
- Read the "## Rules" section of .claude/skills/baozi-review/SKILL.md before you grade, and apply every rule in it to each finding.
- Do not fix anything and do not write any file.`,
    { label: `review: ${domain}`, phase: 'Review', agentType: 'baozi-reviewer', schema: FINDINGS_SCHEMA },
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
Read the code at that location and its callers. The change under review is ${scope.mode === 'delta' ? `the output of ${deltaCommand}` : `git diff ${scope.base}..HEAD plus uncommitted work`}.
Read step 9 of .claude/skills/baozi-review/SKILL.md and decide by the rule it gives the verifier. Its ticking and gate run are not yours. When you refute the finding, put the refuting file:line in "at" and the reason in "reason". When the finding stands, set refuted to false and leave "at" empty. Do not edit any file.`,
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

phase('Write')
const written = await agent(
  `Write the review.md for task ${scope.task}, then run the gate and the page script.
Do what step 8 of .claude/skills/baozi-review/SKILL.md says, including its delta-mode bullet, with these values:
- Skills: ${scope.domains.join(' · ')}
- Reviewer: baozi-review-panel
- Mode: ${scope.mode}, base ${scope.base}. Round, Commit, and Tree follow step 8: Round is 1, or one more than the Round in the review.md this run replaces.
- Standards not recorded: ${scope.standards.length ? scope.standards.join('; ') : 'none'}
Findings from this run, as JSON. Write every one under its grade as "- [ ] (domain) path:line: text". For each finding with "refuted": true, run sh .claude/scripts/review-tick.sh . ${scope.task} <path:line> fp "<reason>" after writing the findings, with its reason from the JSON. Add --text "<fragment>" before fp when two findings share the line.
${JSON.stringify(decided, null, 2)}
Then run sh .claude/scripts/review-gate.sh . ${scope.task} and fix review.md until it does not exit 3. Then run sh .claude/scripts/review-html.sh . ${scope.task}. A non-zero exit from review-html.sh goes into "page" as the word failed and does not stop you.
Count the open 🔴 findings in the written file, carried over ones included. When that count is 0, run sh .claude/scripts/test-gate.sh . ${scope.task} and return its exit code as test_gate_exit. Otherwise return -1 as test_gate_exit.
Return the Round you wrote, how many findings you carried over from the last round, how many are new, the open 🔴, 🟡, and 🟢 counts in the file, findings carried over from the last round included, how many findings are ticked as false positives, the last exit code of review-gate.sh, test_gate_exit, the page path, and the Comments: line the comments domain produced, or an empty string when it produced none.`,
  { label: 'write review.md', phase: 'Write', schema: WRITE_SCHEMA },
)

if (!written) {
  return { stopped: true, reason: 'The write agent returned nothing, so review.md may not exist.', next: '→ Next: /baozi-review' }
}

const round = written.round
const fileRed = written.open_red
const next = fileRed === 0
  ? (written.test_gate_exit === 0 ? '→ Next: /baozi-ship' : '→ Next: /baozi-test')
  : round >= 3
    ? '→ Next: ask the user'
    : '→ Next: /baozi-implement-review-fix'

return {
  task: scope.task,
  skills: scope.domains,
  reviewer: 'baozi-review-panel',
  mode: scope.mode,
  base: scope.base,
  round,
  carried: written.carried,
  fresh: written.fresh,
  counts: { red: fileRed, yellow: written.yellow, green: written.green, refuted: refutations.size },
  gate_exit: written.gate_exit,
  test_gate_exit: written.test_gate_exit,
  comments: written.comments_line,
  page: written.page,
  failed_domains: failedDomains,
  next,
}
