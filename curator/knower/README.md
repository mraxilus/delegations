# knower

The thinking of delegates.

A delegate states its claims in the prediction of each subagent, and marks them in its reflection,
as `GUIDE.md`, Prediction, critic and reflection, gives. Knower reads each block and its claims, and
reports what the `stop` hook refuses of them. It counts the tokens and the cost of each subagent
from its transcript.

Knower writes each marked claim to the log of its project, and rolls old rows into a prior. It
scores each claim as Metaculus does, and fits a map of each form of judgement. `curator/overseer`
and `koch.nim` import knower by a relative path, and knower imports modules of overseer the same
way.

Authority replicated: none. The log, its scores and its map are the ones that the Architect ruled
on #964, #1049, #1191 and #1515. #1522 makes them a project of its own.

## Build and test

```sh
nim r koch test curator/knower  # this project alone: every suite, as one program
nim r koch check                # every check a pull request runs

cd curator/knower
nim r tools/build.nim page      # build the page into build/page/forecasts.html
nim r tools/build.nim drive     # build it, and read what Chromium draws of it
```

This needs the compiler that the project pins in `knower.nimble`, and the packages that
`nim r tools/build.nim system` names. `drive` fetches Chromium from the store of the repository.
Set `KNOWER_CHROMIUM` to use another one.

## Published pages

| Page | State | What it shows |
| --- | --- | --- |
| [Knower][home] ![][home.svg] | home | how sure each delegate is, and how often that comes true |

[home]: https://claude.ai/artifact/7yhPDdmoCd8m2VXqmVgMsN
[home.svg]: pages/pictures/knower.svg

## Status

The project holds the parse of blocks of predictions and reflections, with its suite. It holds the
count of what a subagent used, and the prices that it takes. It holds the log of claims, its prior,
its scores and the map of each form, with their suites. It measures how well delegates forecast, and
builds one page of those measures. The read of a transcript stays in `curator/overseer`, which the
parse imports.
Unreviewed by a human.
