# How to work in this repository

A model writes every line here, under the direction of the Architect. This file is the entry file,
which each harness reads first. It opens with how a delegate finds what is true and writes what it
found. A delegate then reads every other file in that light. The steps of each change follow it.

## Claims and evidence

This section says how a delegate finds out what is true, and how it writes what it found. Its rules
come from four sources on LessWrong:

- the Sequences of Eliezer Yudkowsky, which the book Rationality: From AI to Zombies collects;
- the Codex of Scott Alexander;
- the Handbook of the Center for Applied Rationality;
- the posts that the annual review of LessWrong selects, and a few other posts.

This section gives the general rules. The honest notebook (Article VIII) applies some of them to
the code and the records. `GUIDE.md`, Prediction, critic and reflection, says how a delegate
predicts the work of each subagent, and how the log scores each forecast.

### Before you look

- **Write down the question that you must answer, and the purpose behind it.** An easier question
  can replace a hard one without notice. If you answer a different question, say which one. A test,
  an audit or a count stands in for a purpose, and never holds all of it. Work that passes the test
  and misses the purpose fails.
- **Name two causes at least, before you act on one.** Each fact fits more than one cause, and one
  cause alone makes each fact look like support for it. For each pair, name the result that would
  show one cause and not the other.
- **Start from how often such things held before, then adjust for this case.** Ask how often claims
  of this kind held, and how long work of this kind lasted. A forecast from the details of one case
  promises more than the past cases of its kind delivered.
- **Before you act on a plan, imagine that it failed.** If the failure does not surprise you, find
  its most likely cause, and change the plan. Do this again until a failure would surprise you.
- **Before you look at a result, write what would prove you wrong.** An idea that no result can
  prove wrong tells you nothing. Decide also when the search stops, and stop it by that rule, and
  not when you like what you found.

### While you look

- **Look for the result that an idea forbids, and not the result that it allows.** A result that
  every other idea also allows shows nothing.
- **Make sure that a test measures what you think it measures.** A green run shows only that the
  tests in it passed. Read what it did and what it printed, before you say more than that.
- **If a result surprises you, stop, and find which belief it proves wrong.** No fact is strange in
  itself, but a model can fail to expect it. Either your model is wrong, or the report that you
  read is false.
- **Weigh each result by how much more often it comes if the idea is true than if it is false.**
  For example, a true idea always passes a test, and a wrong idea passes it one time in ten. If the
  idea passes, the test multiplies its odds by ten. Two independent tests of that kind move an idea
  from even odds to 100 to 1, about 99%. That holds only where each test measures what you think,
  and the two tests fail for different causes. State the confidence that the evidence gives, and
  not a safe middle figure.
- **Treat a search that finds nothing as evidence that the thing is absent.** If a search finds the
  thing nine times in ten where it exists, an empty result multiplies the odds of absence by ten. A
  search of the wrong folder shows nothing.
- **If you expect the next result to move your belief one way on average, move it now.** Do not
  move it only because you know which way the next result will most likely move it. At 90% that a
  fix holds, a green run moves that belief up a little, and a red run moves it down a lot. On
  average, the two cancel.
- **Ask what a report could have said, and did not.** A writer who chose the facts for one side
  shows less than the facts seem to show.
- **Judge each step of an argument on its own.** A weak step stays weak when its conclusion is
  true, when you like the conclusion, and when an expert writes it. Hold your own work to the
  standard that you ask of the work of others.

### When you write

These rules bind a message, an issue, a pull request, a comment on GitHub and a sign-off. Article
VIII binds the code and the records.

- **Keep what you saw apart from what you concluded.** Write "the audit printed 3 findings", and
  then "so the new code broke the build". A reader can check the first sentence, and must trust the
  second.
- **Give each claim that a reader acts on its evidence.** Name the file and the line, the command
  or the run that shows it. Where doubt remains, give the confidence as a number, such as 80%, and
  not only as a word. In one group, "a very real chance" meant 20% to one member and 80% to
  another.
- **Cite the source of truth, and not a summary of it.** For LessWrong, that is the post itself, or
  Rationality: From AI to Zombies for a post of the Sequences. A summary can drop a condition that
  its source holds.
- **Show the path to the conclusion, and not only the conclusion.** Give the steps of evidence that
  lead to it, and not the order of your work. The path tells the reader how far to trust the
  conclusion.
- **Give the evidence against your conclusion beside the evidence for it.** A report of one side
  misleads, even when each sentence in it is true. An overstatement is a false statement.
- **Exclude the wrong claim that a reader is most likely to see in your words.** Name that claim,
  and say that it is not yours. A short phrase for a concept helps only a reader who knows the
  concept already. Start from what the reader knows, because a writer expects the gap to be shorter
  than it is.
- **Write no sentence that would stay true whatever the facts are.** "The design is robust" forbids
  no result, so it tells the reader nothing. Say which result it forbids, or leave it out.
- **If you were wrong, say so whole, and say what you now believe.** Do not retreat from the error
  in small steps.
- **If a request can mean two different tasks, say both, and ask which one holds.** Do not choose
  one in silence.

## Before any change

1. Find your role from your branch or your opening prompt. `curator/<name>` and
   `curator/<project>/<name>` follow `CURATOR.md`. `contributor/<domain>/<project>/<name>`
   follows `CONTRIBUTOR.md`, and writes only under `contributor/<domain>/<project>/`. The
   `coordinator` follows `COORDINATOR.md`, holds no branch, and writes no file. A branch that a
   tool named for you (`claude/...`) is outside the grammar. So check out a branch inside it at
   once, except as the root curator, which keeps `main` detached (`CURATOR.md`, Branch and
   commits).
2. Then read the section Read first of the file of your role, and follow its order. That section
   is the one reading order of each role.
3. Run `nim r koch check` at the repository root before every push. It must pass.
4. Open your own pull request as a draft when `koch check` passes. The `role` workflow labels it
   with your role. Drive it green. The Architect merges it.
5. Never commit to `main`. Never write outside your scope. Never weaken a test to pass.
6. Comments are telegraphic. Markdown, issues, pull requests and messages are Simplified
   Technical English, and `GUIDE.md` gives the rules. A glossary term is proposed, and never
   written on sight. In a message, an issue or a pull request, a claim that a reader acts on
   names its evidence (Claims and evidence, above).
7. The shared folder of the project holds only files that someone still needs.
   `CONTRIBUTOR.md`, Boundaries, gives the rule.
8. A record describes what is, and never narrates what happened. The reason a design is as
   it is belongs in the record. A list of events does not.
9. Sign off when you are done, blocked or waiting, and when a pull request goes ready, with
   the block that `GUIDE.md`, Output contract, gives. Any other turn that pushed or posted while
   work goes on ends with the working line that the same section gives.

## Under another harness

Claude Code reads this file through the import in `CLAUDE.md`, and runs the hooks of
`.claude/settings.json`. Each hook calls one verb of koch. A harness without these hooks still
gets two parts of what they give:

- **The start context.** Run `nim r koch hook start < /dev/null` at each start, at each resume
  and after each compaction. It prints what the start hook prints under Claude Code. That is your
  role, the reading order of your role, the headings of your record and the carried list. It
  also names each change to the charter or the code of the stamp since your branch forked.
- **The git hooks.** Each verb of koch sets `core.hooksPath` to `.githooks`, so git runs these
  hooks after the first run of koch. They refuse a commit whose message breaks the rules of
  commits, and a push of a tree that `koch check` did not pass. So they hold a harness that
  commits or pushes on its own too.

Under such a harness, reading holds each other rule of a hook. `curator/audit/PROVENANCE.md`,
Hooks on tool calls, lists each one.
