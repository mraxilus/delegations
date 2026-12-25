// Compact session after turn that ends with sign-off, where its context is past size.
//   not Nim because engine loads module of TypeScript or JavaScript alone.
//   Automatic compaction can stop work in its middle and drop what work needs, so it is backstop.
//   Cost: reply to sign-off reaches session that holds summary alone, so each decision stands whole
//     on its issue.
//   Settings hook cannot do this, since no documented result of one starts compaction.
//   Each fault leaves session as it was, since engine skips hook that fails.
import type { EngineInterface, PromptOrigin, Register } from 'claude-code'

/** Name mod as its manifest does, since engine names it so in each command it runs. */
const NAME = 'compact-after-sign-off'

/** Open closing block of turn whose work stops (`transcripts.nim` of overseer). */
const HEADING_SIGNOFF = '## Sign-off'

/** Open line that closes turn while work goes on (`transcripts.nim` of overseer). */
const LABEL_WORKING = '**Working:**'

/** List openings of description of background command that holds no work, so compaction passes it.
 *   Compaction that engine starts by itself leaves such command running, and its end still wakes.
 *   Each role loads mod, so words name one wait alone: wait for end of check opens as
 *     `Watch for run 890`, and its result needs context.
 *   First reads whether pull requests merged, for days (`COORDINATOR.md`, Give what waits).
 *   Second is timer that delegate starts before sign-off, to go on with next item (`GUIDE.md`). */
const OPENINGS_IDLE = ['Watch for merges', 'Wake for next item']

/** List types of background work that can hold none; subagent works, whatever its description. */
const TYPES_IDLE = ['shell', 'monitor']

/** Name origin that engine gives each prompt of its own, whatever that prompt reports. */
const KIND_NOTICE: PromptOrigin['kind'] = 'task-notification'

/** List forms of notice that asks for no answer: end of work of session, or GitHub activity alone.
 *   Message of other session and scheduled task take same origin, and each asks for answer.
 *   So summary that names any of those, or form that engine changes, clears sign-off. */
const PATTERNS_NOTICE = [
  /^<task-notification>\s*<task-id>/,
  /<summary>\d+ unread notifications? \(GitHub activity on a subscribed PR: \d+\)<\/summary>/,
]

/** Decide whether message closes work; undefined where it holds neither sign-off nor working line.
 *   Last of them wins, where stop hook of koch lets sign-off win, so doubt compacts nothing.
 *   Fence holds quoted example, as that hook reads it. */
function closesWork(message: string): boolean | undefined {
  let is_fenced = false
  let is_closed: boolean | undefined
  for (const line of message.split('\n').map(it => it.trim())) {
    if (line.startsWith('```')) is_fenced = !is_fenced
    else if (is_fenced) continue
    else if (line === HEADING_SIGNOFF) is_closed = true
    else if (line.startsWith(LABEL_WORKING)) is_closed = false
  }
  return is_closed
}

/** Compact session where its last response read `tokens_min` tokens or more, and log refusal. */
async function compactFrom($: EngineInterface, tokens_min: number): Promise<void> {
  const { context } = await $.session.usage()
  if (context.tokens === undefined || context.tokens < tokens_min) return
  try {
    // Run command, since engine refuses `$.session.compact` in headless session, as cloud runs.
    await $.command.run({ command: 'compact' })
  } catch (error) {
    $.ui.log(`Compaction after sign-off is refused; got \`${String(error)}\`.`)
  }
}

/** Register hooks that compact session after sign-off, each passing its event on. */
export const register: Register = (on, options) => {
  // Hold state of last turn of main loop; reload starts it over, so reload compacts nothing.
  let is_closed = false
  let is_working = false
  let is_noticed = false // Next turn reads notice, and answers no message.

  // Keep sign-off through turn that notice starts, since act of sign-off can send that notice.
  //   GitHub reports pull request marked ready within second, so its turn starts before idle.
  //   Each other prompt clears it, whether it starts turn or enters one that runs.
  on('prompt.submit', ($, e, next) => {
    const is_notice = e.origin.kind === KIND_NOTICE && PATTERNS_NOTICE.some(it => it.test(e.text))
    if (!is_notice) is_closed = false
    if (e.turnId === undefined) is_noticed = is_notice
    return next(e)
  })

  // Clear sign-off for each other turn, as message that waited behind turn starts one alone.
  on('turn.start', ($, e, next) => {
    if (e.agentId !== undefined) return next(e)
    if (!is_noticed) is_closed = false
    is_noticed = false
    return next(e)
  })

  // Read each end of turn, since stop hook of koch can refuse sign-off and ask for one line more.
  //   That line holds neither mark, so sign-off before it stands.
  //   Event alone lists work that outlives turn, background commands included.
  //   Watch and timer are no such work, since neither leaves anything half done.
  on('classic.Stop', ($, e, next) => {
    is_closed = closesWork(e.last_assistant_message ?? '') ?? is_closed
    is_working = (e.background_tasks ?? []).some(({ type, description }) =>
      !TYPES_IDLE.includes(type) || !OPENINGS_IDLE.some(it => description.startsWith(it)))
    return next(e)
  })

  on('turn.complete', ($, e, next) => {
    if (e.agentId === undefined && e.reason !== 'answer') is_closed = false
    return next(e)
  })

  // Wait for idle session, since engine runs command between turns alone.
  on('session.state', { status: 'idle' }, async ($, e, next) => {
    const result = await next(e)
    if (!is_closed || is_working) return result
    await compactFrom($, Number(options.tokens))
    is_closed = false // One sign-off asks once, whatever comes back.
    return result
  })

  // Drop request that waited behind turn, since that turn can have left work open.
  //   Command of person or of other mod runs always.
  on('command.run', { command: 'compact' }, ($, e, next) => {
    const is_own = e.origin.kind === 'plugin' && e.origin.name === NAME
    if (!is_own || (is_closed && !is_working)) return next(e)
    return { text: 'Compaction waits for next sign-off.', isTextDisplayOnly: true }
  })
}
