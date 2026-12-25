# knower

The thinking of delegates. A delegate states its claims in the prediction of each subagent, and
marks them in its reflection, as `GUIDE.md`, Prediction, critic and reflection, gives. Knower
reads each block and its claims, and reports what the `stop` hook refuses of them. It writes each
marked claim to the log of its project, and rolls old rows into a prior. It scores each claim as
Metaculus does, and fits a map of each form of judgement. `curator/overseer` and `koch.nim` import
knower by a relative path, and knower imports modules of overseer the same way.

Authority replicated: none. The log, its scores and its map are the ones that the Architect ruled
on #964, #1049, #1191 and #1515. #1522 makes them a project of its own.

## Build and test

```sh
nim r koch test curator/knower  # this project alone: every suite, as one program
nim r koch check                # every check a pull request runs
```

This needs the compiler that the project pins in `knower.nimble`, and `protoc`, which
`tools/build.nim` declares.

## Published pages

None. Knower publishes no page.

## Status

The project holds the parse of blocks of predictions and reflections, with its suite. It holds
the log of claims, its prior, its scores and the map of each form, with their suites. The read of
a transcript stays in `curator/overseer`, which the parse imports.
Unreviewed by a human.
