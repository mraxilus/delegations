// Hold when sign-off compacts session, and each case that starts no compaction.
//   not Nim because test kit of engine loads TypeScript or JavaScript alone.
//   Events are those engine raises, with test in place of engine beneath mod.
//   Cost: stand-in takes call that engine of session refuses, so live run holds rest.
import type { CommandRunResult, On, TurnCompleteReason } from 'claude-code'
import { expect, test, type TestBody } from 'claude-code/testing'

const TOKENS_DEFAULT = 400_000
const SIGNOFF = 'Two pull requests are ready.\n\n## Sign-off\n\n**Role:** curator\n'
const WORKING = 'The review runs.\n\n**Working:** the review, about 9 min.'
const REPLY = 'I read the queue, and it holds nothing new.'
const SHELL = { id: 'b1', type: 'shell', status: 'running', description: 'Timer' }
const AGENT = { id: 'a1', type: 'subagent', status: 'running', description: 'Review' }

type Test = Parameters<TestBody>[0]

/** Stand for engine beneath mod: context of `tokens`, and count of compactions asked. */
function standEngine(
  on: On,
  { tokens, answer = () => ({ text: 'Compacted' }), runBefore = async () => {} }: {
    tokens?: number
    answer?: () => CommandRunResult
    runBefore?: () => Promise<void>
  },
): { count: number; log: string[] } {
  const seen = { count: 0, log: [] as string[] }
  on('session.usage', async () => {
    await runBefore() // Mod reads usage before it asks, so this runs ahead of its command.
    return { value: { startedAt: 0, context: { window: 1_000_000, tokens }, rateLimits: [] } }
  })
  on('command.run', { command: 'compact' }, () => {
    seen.count += 1
    return answer()
  })
  on('ui.log', (_, e) => {
    seen.log.push(JSON.stringify(e))
    return { value: undefined }
  })
  on('classic.Stop', () => ({}))
  on('turn.start', (_, e) => ({ turnId: e.turnId }))
  on('turn.complete', (_, e) => ({ text: e.answer }))
  on('session.state', (_, e) => ({ status: e.status }))
  return seen
}

/** Raise one turn of main loop: its start, each end that stop hook sees, its close, then idle. */
async function runTurn(
  $: Test,
  messages: readonly string[],
  { reason = 'answer', tasks = [], is_idle = true }: {
    reason?: Exclude<TurnCompleteReason, 'refusal'>
    tasks?: (typeof SHELL)[]
    is_idle?: boolean
  } = {},
): Promise<void> {
  await $.session.state({ status: 'busy' })
  await $.turn.start({ text: 'Go on.', turnId: 't1' })
  for (const message of messages) {
    await $.classic.Stop({
      stop_hook_active: false, last_assistant_message: message, background_tasks: tasks,
    })
  }
  await $.turn.complete({
    answer: messages.at(-1) ?? '', durationMs: 1, isAborted: reason === 'aborted', turnId: 't1',
    reason,
  })
  if (is_idle) await $.session.state({ status: 'idle' })
}

test('sign-off at size compacts once, after session is idle', async ($, on) => {
  const seen = standEngine(on, { tokens: TOKENS_DEFAULT })
  await runTurn($, [SIGNOFF], { is_idle: false })
  expect(seen.count).toBe(0)
  await $.session.state({ status: 'idle' })
  expect(seen.count).toBe(1)
  await $.session.state({ status: 'idle' })
  expect(seen.count).toBe(1)
})

test('sign-off that stop hook refused stands, where reply after it has no mark', async ($, on) => {
  const seen = standEngine(on, { tokens: TOKENS_DEFAULT })
  await runTurn($, [SIGNOFF, REPLY])
  expect(seen.count).toBe(1)
})

for (const [name, messages] of [
  ['turn that ends with working line', [WORKING]],
  ['turn that ends with neither mark', [REPLY]],
  ['sign-off, then working line in same turn', [SIGNOFF, WORKING]],
  ['sign-off, then working line in same message', [`${SIGNOFF}\n${WORKING}`]],
  ['sign-off quoted inside fence', ['```text\n## Sign-off\n```\nThat is the form.']],
  ['words of heading inside sentence', ['Each turn ends with ## Sign-off once done.']],
  ['turn with no end that stop hook sees', []],
] as const) {
  test(`${name} starts no compaction`, async ($, on) => {
    const seen = standEngine(on, { tokens: TOKENS_DEFAULT })
    await runTurn($, messages)
    expect(seen.count).toBe(0)
  })
}

for (const tokens of [undefined, 0, TOKENS_DEFAULT - 1]) {
  test(`sign-off at ${tokens} tokens starts no compaction`, async ($, on) => {
    const seen = standEngine(on, { tokens })
    await runTurn($, [SIGNOFF])
    expect(seen.count).toBe(0)
  })
}

for (const reason of ['aborted', 'error'] as const) {
  test(`turn that ends as ${reason} starts no compaction`, async ($, on) => {
    const seen = standEngine(on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { reason })
    expect(seen.count).toBe(0)
  })
}

for (const task of [SHELL, AGENT]) {
  test(`sign-off beside running ${task.type} starts none, and next one does`, async ($, on) => {
    const seen = standEngine(on, { tokens: TOKENS_DEFAULT })
    await runTurn($, [SIGNOFF], { tasks: [task] })
    expect(seen.count).toBe(0)
    await runTurn($, [SIGNOFF])
    expect(seen.count).toBe(1)
  })
}

test('message that starts turn before session is idle is answered first', async ($, on) => {
  const seen = standEngine(on, { tokens: TOKENS_DEFAULT })
  await runTurn($, [SIGNOFF], { is_idle: false })
  await runTurn($, [REPLY])
  expect(seen.count).toBe(0)
})

for (const [name, message, tasks, count] of [
  ['neither mark', REPLY, [], 0],
  ['sign-off beside running shell', SIGNOFF, [SHELL], 0],
  ['sign-off', SIGNOFF, [], 1],
] as const) {
  test(`request behind turn that ends with ${name} compacts ${count} times`, async ($, on) => {
    const seen = standEngine(on, {
      tokens: TOKENS_DEFAULT,
      runBefore: () => runTurn($, [message], { tasks: [...tasks], is_idle: false }),
    })
    await runTurn($, [SIGNOFF])
    expect(seen.count).toBe(count)
  })
}

test('command that person types runs with no sign-off', async ($, on) => {
  const seen = standEngine(on, { tokens: 0 })
  await runTurn($, [WORKING])
  await $.command.run({
    command: 'compact', args: '', origin: { kind: 'bridge' },
    presentation: { isFullscreen: false, columns: 80 },
  })
  expect(seen.count).toBe(1)
})

test('turn of subagent changes nothing of main loop', async ($, on) => {
  const seen = standEngine(on, { tokens: TOKENS_DEFAULT })
  await runTurn($, [SIGNOFF], { is_idle: false })
  await $.turn.start({ text: '', turnId: 't2', agentId: 'a1' })
  await $.turn.complete({
    answer: '', durationMs: 1, isAborted: true, turnId: 't2', reason: 'aborted', agentId: 'a1',
  })
  await $.session.state({ status: 'idle' })
  expect(seen.count).toBe(1)
})

test('option sets size', { options: { tokens: 1000 } }, async ($, on) => {
  const seen = standEngine(on, { tokens: 1000 })
  await runTurn($, [SIGNOFF])
  expect(seen.count).toBe(1)
})

test('compaction that is refused is logged once, and next sign-off asks again', async ($, on) => {
  const seen = standEngine(on, {
    tokens: TOKENS_DEFAULT, answer: () => { throw new Error('turn runs') },
  })
  await runTurn($, [SIGNOFF])
  expect(seen.count).toBe(1)
  expect(seen.log.length).toBe(1)
  expect(seen.log[0]).toContain('refused')
  await runTurn($, [SIGNOFF])
  expect(seen.count).toBe(2)
})
