# crier

The renderer of findings. It prints each finding of a tool in one of the two forms of STYLE.md
§3. A reader at a terminal gets blocks, and a pipe or a log gets one line for each finding. It
also prints the rows of fixes, the table and the closing sentence of a run. Knoller,
`curator/audit` and `koch.nim` import crier by a relative path.

Authority replicated: none. The form is the one that the Architect ruled on #1002, #1127 and
#1139, and #1016 makes it a project of its own.

## Build and test

```sh
nim r koch test curator/crier  # this project alone: every suite, as one program
nim r koch check               # every check a pull request runs
```

This needs the compiler that the project pins in `crier.nimble`.

## Published pages

None. Crier publishes no page.

## Status

The project holds the renderer that knoller, audit and koch print each finding through, with its
suite and the suite of its imports.
Unreviewed by a human.
