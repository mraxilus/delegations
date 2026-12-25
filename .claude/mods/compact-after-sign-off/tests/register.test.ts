// Hold when sign-off compacts session, and each case that starts no compaction.
//   not Nim because test kit of engine loads TypeScript or JavaScript alone.
//   Events are those engine raises, with test in place of engine beneath mod.
//   Cost: stand-in takes call that engine of session refuses, so live run holds rest.
import type {
  CommandRunResult, On, PromptOrigin, PromptSubmitCommand, TurnCompleteReason,
} from 'claude-code'
import { expect, test, type TestBody } from 'claude-code/testing'

/** Name mod as its manifest does, since engine names it so in each command it runs. */
const NAME = 'compact-after-sign-off'

/** Hold size that manifest gives by default. */
const TOKENS_DEFAULT = 400_000

/** Hold replies that end turn: closed by sign-off, open by working line, and with neither. */
const SIGNOFF = 'Two pull requests are ready.\n\n## Sign-off\n\n**Role:** curator\n'
const WORKING = 'The review runs.\n\n**Working:** the review, about 9 min.'
const REPLY = 'I read the queue, and it holds nothing new.'

/** Hold work of each kind that outlives turn, one of them still waiting to start. */
const SHELL = { id: 'b1', type: 'shell', status: 'running', description: 'Timer' }
const TASKS = [
  SHELL,
  { id: 'a1', type: 'subagent', status: 'running', description: 'Review' },
  { id: 'm1', type: 'monitor', status: 'running', description: 'Log' },
  { id: 'b2', type: 'shell', status: 'pending', description: 'Check' },
  { id: 'b3', type: 'shell', status: 'running', description: 'Test. Watch for merges after' },
  { id: 'b5', type: 'shell', status: 'running', description: 'Watch for the end of koch check' },
  { id: 'b7', type: 'shell', status: 'running', description: 'Watch the two full checks' },
  { id: 'b10', type: 'shell', status: 'running', description: 'Wake for the end of the run' },
  { id: 'b8', type: 'shell', status: 'running', description: 'watch for merges of last message' },
  { id: 'b6', type: 'shell', status: 'running', description: 'Watched build of page' },
]

/** Hold watch that only reads, as coordinator describes it. */
const WATCH = { ...SHELL, id: 'b4', description: 'Watch for merges of last message' }

/** Hold timer that delegate starts before sign-off, to go on with its next item. */
const TIMER = { ...SHELL, id: 'b9', description: 'Wake for next item' }

/** Hold answer of engine beneath mod to stop hook, as hook of koch that refuses sign-off gives. */
const VERDICT = { block: 'Name each group.' }

/** Give test its engine interface. */
type Test = Parameters<TestBody>[0]

/** Give end of turn: its reason, and what API said where model refused. */
type End =
  | { reason: Exclude<TurnCompleteReason, 'refusal'> }
  | { reason: 'refusal'; refusal: { category: null; explanation: null } }

/** Stand for engine beneath mod: context of `tokens`, and compactions and lines asked of it.
 *   Prompt that enters no running turn starts turn before its submission settles, as in engine. */
function standEngine(
  $: Test,
  on: On,
  { tokens, answer = () => ({ text: 'Compacted' }), runBefore = async () => {} }: {
    tokens?: number | undefined
    answer?: () => CommandRunResult
    runBefore?: () => Promise<void>
  },
): { count: number; args: string[]; log: string[] } {
  const seen = { count: 0, args: [] as string[], log: [] as string[] }
  on('session.usage', async () => {
    await runBefore() // Mod reads usage before it asks, so this runs ahead of its command.
    const context = { window: 1_000_000, ...(tokens === undefined ? {} : { tokens }) }
    return { value: { startedAt: 0, context, rateLimits: [] } }
  })
  on('command.run', { command: 'compact' }, (_, e) => {
    seen.count += 1
    seen.args.push(e.args)
    return answer()
  })
  on('ui.log', (_, e) => {
    seen.log.push(JSON.stringify(e))
    return { value: undefined }
  })
  on('classic.Stop', () => VERDICT)
  on('prompt.submit', async (_, e) => {
    if (e.turnId === undefined) {
      expect(await $.turn.start({ text: e.text, turnId: 't1' })).toEqual({ turnId: 't1' })
    }
    return { text: `${e.text} Sent.` } // Tells engine from mod.
  })
  on('turn.start', (_, e) => ({ turnId: e.turnId }))
  on('turn.complete', (_, e) => ({ text: e.answer }))
  on('session.state', (_, e) => ({ status: e.status }))
  return seen
}

/** Give prompt as mod reads it. */
type Prompt = { text: string; origin: PromptOrigin }

/** Write prompt that engine queues for notices from outside, whose summary counts each kind. */
function toQueued(summary: string): Prompt {
  const text = `<task-notification>\n<task-type>queued-remote-notifications</task-type>\n` +
    `<status>pending</status>\n<summary>${summary}</summary>\nRead them now.\n</task-notification>`
  return { text, origin: { kind: 'task-notification' } }
}

/** Hold message and command of person, then each notice that asks for no answer.
 *   Text of each notice is that of real transcript. */
const PERSON: Prompt = { text: 'Go on.', origin: { kind: 'bridge' } }
const COMMAND = { ...PERSON, text: '/triage', command: { name: 'triage', args: '' } }
const NOTICE = toQueued('1 unread notification (GitHub activity on a subscribed PR: 1)')
const NOTICES: Prompt[] = [
  NOTICE,
  toQueued('9 unread notifications (GitHub activity on a subscribed PR: 9)'),
  {
    text: '<task-notification>\n<task-id>b1</task-id>\n<status>completed</status>\n' +
      '<summary>Background command "Timer" completed (exit code 0)</summary>\n</task-notification>',
    origin: { kind: 'task-notification' },
  },
]

/** Hold each prompt that asks for answer under origin of notice, in text of real transcript. */
const ASKING: Prompt[] = [
  '1 unread notification (message from another Claude session: 1)',
  '2 unread notifications (GitHub activity on a subscribed PR: 1, message from another Claude ' +
    'session: 1)',
  '3 unread notifications (message from another Claude session: 1, GitHub activity on a ' +
    'subscribed PR: 2)',
  '1 unread notification (scheduled trigger (the stored prompt of a routine or task on this ' +
    'account): 1)',
].map(toQueued).concat({
  text: '**Role:** curator\n\nRead the queue.', origin: { kind: 'task-notification' },
})

/** Raise one turn of main loop: its prompt, which starts it, each end that stop hook sees, its
 *     close, then idle.
 *   Each event must reach engine beneath, since stop hook of koch runs there. */
async function runTurn(
  $: Test,
  messages: readonly string[],
  {
    end = { reason: 'answer' }, tasks = [], is_idle = true, prompt = PERSON, during,
  }: {
    end?: End
    tasks?: (typeof SHELL)[]
    is_idle?: boolean
    prompt?: Prompt | undefined
    during?: Prompt & { command?: PromptSubmitCommand }
  } = {},
): Promise<void> {
  await $.session.state({ status: 'busy' })
  expect(await $.prompt.submit({ ...prompt, wait: false }))
    .toEqual({ text: `${prompt.text} Sent.` })
  if (during !== undefined) await $.prompt.submit({ ...during, wait: false, turnId: 't1' })
  for (const message of messages) {
    expect(await $.classic.Stop({
      stop_hook_active: false, last_assistant_message: message, background_tasks: tasks,
    })).toEqual(VERDICT)
  }
  const answer = messages.at(-1) ?? ''
  expect(await $.turn.complete({
    answer, durationMs: 1, isAborted: end.reason === 'aborted', turnId: 't1', ...end,
  })).toEqual({ text: answer })
  if (is_idle) expect(await $.session.state({ status: 'idle' })).toEqual({ status: 'idle' })
}

/** Ask for compaction as `origin` does. */
function runCompact($: Test, origin: PromptOrigin): Promise<CommandRunResult> {
  return $.command.run({
    command: 'compact', args: '', origin, presentation: { isFullscreen: false, columns: 80 },
  })
}

test('sign-off at size compacts once, after session is idle', async ($, on) => {
  const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
  await runTurn($, [SIGNOFF], { is_idle: false })
  expect(seen.count).toBe(0)
  await $.session.state({ status: 'idle' })
  expect(seen.count).toBe(1)
  await $.session.state({ status: 'idle' })
  expect(seen.count).toBe(1)
  expect(seen.args).toEqual(['']) // Summary takes no instructions of mod.
})

for (const [name, messages] of [
  ['sign-off that stop hook refused, then reply with neither mark', [SIGNOFF, REPLY]],
  ['sign-off after closed fence', [`\`\`\`text\n${WORKING}\n\`\`\`\n${SIGNOFF}`]],
  ['sign-off after working line', [`${WORKING}\n\n${SIGNOFF}`]],
  ['sign-off that names label inside sentence', [`${SIGNOFF}\nNo line **Working:** follows.`]],
  ['sign-off, then working line inside fence', [`${SIGNOFF}\n\`\`\`\n${WORKING}\n\`\`\``]],
  ['sign-off with spaces around its heading', [SIGNOFF.replace('## Sign-off', ' ## Sign-off ')]],
] as const) {
  test(`${name} compacts once`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, messages)
    expect(seen.count).toBe(1)
  })
}

for (const [name, messages] of [
  ['turn that ends with working line', [WORKING]],
  ['turn that ends with neither mark', [REPLY]],
  ['sign-off, then working line in same turn', [SIGNOFF, WORKING]],
  ['sign-off, then working line in same message', [`${SIGNOFF}\n${WORKING}`]],
  ['sign-off quoted inside fence', ['```text\n## Sign-off\n```\nThat is the form.']],
  ['words of heading inside sentence', ['Each turn ends with ## Sign-off once done.']],
  ['heading that only opens as sign-off', ['## Sign-off form\n\nIt takes ten parts.']],
  ['turn with no end that stop hook sees', []],
] as const) {
  test(`${name} starts no compaction`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, messages)
    expect(seen.count).toBe(0)
  })
}

for (const tokens of [undefined, 0, TOKENS_DEFAULT - 1]) {
  test(`sign-off at ${tokens} tokens starts no compaction`, async ($, on) => {
    const seen = standEngine($, on, { tokens })
    await runTurn($, [SIGNOFF])
    expect(seen.count).toBe(0)
  })
}

for (const end of [
  { reason: 'aborted' },
  { reason: 'error' },
  { reason: 'refusal', refusal: { category: null, explanation: null } },
] satisfies End[]) {
  test(`turn that ends as ${end.reason} starts no compaction`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { end })
    expect(seen.count).toBe(0)
  })
}

for (const [name, tasks, count] of [
  ['watch', [WATCH], 1],
  ['two watches', [WATCH, { ...WATCH, id: 'm2', type: 'monitor' }], 1],
  ['timer of next item', [TIMER], 1],
  ['timer of next item and running shell', [TIMER, SHELL], 0],
  ['subagent that is named as watch', [{ ...WATCH, type: 'subagent' }], 0],
  ['workflow that is named as watch', [{ ...WATCH, type: 'workflow' }], 0],
  ['watch and running shell', [WATCH, SHELL], 0],
  ['running shell and watch', [SHELL, WATCH], 0],
] satisfies [string, (typeof SHELL)[], number][]) {
  test(`sign-off beside ${name} compacts ${count} times`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { tasks })
    expect(seen.count).toBe(count)
  })
}

for (const task of TASKS) {
  const name = `sign-off beside ${task.status} ${task.type}, ${task.description}`
  test(`${name} starts none, and next one does`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { tasks: [task] })
    expect(seen.count).toBe(0)
    await runTurn($, [SIGNOFF])
    expect(seen.count).toBe(1)
  })
}

// Domain: each kind of origin that types name but that of notice, each with text of notice.
//   Then each prompt under origin of notice that asks for answer.
for (const prompt of [
  ...([
    { kind: 'auto-continuation' }, { kind: 'bridge' }, { kind: 'channel', server: 'chat' },
    { kind: 'composer' }, { kind: 'coordinator' }, { kind: 'observer' },
    { kind: 'observer-activity' }, { kind: 'peer' }, { kind: 'peer-send-message' },
    { kind: 'plugin', name: 'other' }, { kind: 'projects-relay' }, { kind: 'scheduled-trigger' },
    { kind: 'sdk' }, { kind: 'slack-ping' }, { kind: 'unclassified' },
  ] satisfies PromptOrigin[]).map(origin => ({ text: NOTICE.text, origin })),
  ...ASKING,
]) {
  const name = `${prompt.origin.kind}, ${/<summary>.*/.exec(prompt.text)?.[0] ?? 'no summary'},`
  test(`message of ${name} before session is idle is answered first`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { is_idle: false })
    await runTurn($, [REPLY], { prompt })
    expect(seen.count).toBe(0)
  })
}

for (const notice of NOTICES) {
  const name = /<summary>(.*)</.exec(notice.text)?.[1]
  test(`sign-off, then two notices in row of ${name}, compacts once`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { is_idle: false })
    await runTurn($, [REPLY], { prompt: notice, is_idle: false })
    await runTurn($, [REPLY], { prompt: notice })
    expect(seen.count).toBe(1)
  })
}

// Case held: sign-offs of `rickuhi` at 00:03 and 10:02 UTC on 2026-12-24 (#1655).
//   Notice of its own act, pull request marked ready, started turn within second of each.
//   Domain: each end of turn that notice starts.
for (const [name, messages, options, count] of [
  ['neither mark', [REPLY], {}, 1],
  ['no message', [], {}, 1],
  ['sign-off', [SIGNOFF], {}, 1],
  ['working line', [WORKING], {}, 0],
  ['neither mark beside running shell', [REPLY], { tasks: [SHELL] }, 0],
  ['error', [REPLY], { end: { reason: 'error' } }, 0],
  ['neither mark, after message of person in it', [REPLY], { during: PERSON }, 0],
  ['neither mark, after command of person in it', [REPLY], { during: COMMAND }, 0],
  ['neither mark, after message of other session in it', [REPLY], { during: ASKING[0]! }, 0],
  ['neither mark, after second notice in it', [REPLY], { during: NOTICE }, 1],
] satisfies [string, string[], Parameters<typeof runTurn>[2], number][]) {
  test(`sign-off, then notice whose turn ends with ${name}, compacts ${count}`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { is_idle: false })
    await runTurn($, messages, { prompt: NOTICE, ...options })
    expect(seen.count).toBe(count)
  })
}

for (const [name, options] of [
  ['notice', { prompt: NOTICE }],
  ['person that notice entered', { during: NOTICE }],
] satisfies [string, Parameters<typeof runTurn>[2]][]) {
  test(`message that waited behind turn of ${name} is answered first`, async ($, on) => {
    const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { is_idle: false, ...options })
    await $.session.state({ status: 'busy' })
    await $.turn.start({ text: 'Why?', turnId: 't3' }) // Its prompt came during turn before it.
    await $.turn.complete({
      answer: REPLY, durationMs: 1, isAborted: false, turnId: 't3', reason: 'answer',
    })
    await $.session.state({ status: 'idle' })
    expect(seen.count).toBe(0)
  })
}

for (const [name, message, tasks, count, prompt] of [
  ['neither mark', REPLY, [], 0],
  ['neither mark, for notice', REPLY, [], 1, NOTICE],
  ['sign-off beside running shell', SIGNOFF, [SHELL], 0],
  ['sign-off', SIGNOFF, [], 1],
] satisfies [string, string, (typeof SHELL)[], number, Prompt?][]) {
  test(`request behind turn that ends with ${name} compacts ${count} times`, async ($, on) => {
    const seen = standEngine($, on, {
      tokens: TOKENS_DEFAULT,
      runBefore: () => runTurn($, [message], { tasks, is_idle: false, prompt }),
    })
    await runTurn($, [SIGNOFF])
    expect(seen.count).toBe(count)
  })
}

for (const origin of [
  { kind: 'composer' }, { kind: 'bridge' }, { kind: 'sdk' }, { kind: 'plugin', name: 'other' },
] satisfies PromptOrigin[]) {
  const name = origin.kind === 'plugin' ? 'other mod' : origin.kind
  test(`command of ${name} runs with no sign-off`, async ($, on) => {
    const seen = standEngine($, on, { tokens: 0 })
    await runTurn($, [WORKING])
    expect((await runCompact($, origin)).text).toBe('Compacted')
    expect(seen.count).toBe(1)
  })
}

test('request that mod drops says so to person alone', async ($, on) => {
  const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
  await runTurn($, [REPLY])
  const { text, isTextDisplayOnly } = await runCompact($, { kind: 'plugin', name: NAME })
  expect(text).toContain('next sign-off')
  expect(isTextDisplayOnly).toBe(true)
  expect(seen.count).toBe(0)
})

test('turn of subagent changes nothing of main loop', async ($, on) => {
  const seen = standEngine($, on, { tokens: TOKENS_DEFAULT })
  await runTurn($, [SIGNOFF], { is_idle: false })
  await $.turn.start({ text: '', turnId: 't2', agentId: 'a1' })
  await $.turn.complete({
    answer: '', durationMs: 1, isAborted: true, turnId: 't2', reason: 'aborted', agentId: 'a1',
  })
  await $.session.state({ status: 'idle' })
  expect(seen.count).toBe(1)
})

test('option sets size', { options: { tokens: 1000 } }, async ($, on) => {
  const seen = standEngine($, on, { tokens: 1000 })
  await runTurn($, [SIGNOFF])
  expect(seen.count).toBe(1)
})

test('compaction that is refused is logged once, and next sign-off asks again', async ($, on) => {
  const seen = standEngine($, on, {
    tokens: TOKENS_DEFAULT, answer: () => { throw new Error('turn runs') },
  })
  await runTurn($, [SIGNOFF])
  expect(seen.count).toBe(1)
  expect(seen.log.length).toBe(1)
  expect(seen.log[0]).toContain('refused')
  expect(seen.log[0]).toContain('HooksError') // Test kit gives error of its own in place.
  await runTurn($, [SIGNOFF])
  expect(seen.count).toBe(2)
})
