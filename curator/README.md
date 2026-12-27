# curator

Curator projects: one folder for each project directly under this one. Each name keeps the theme
below, and matches `[a-z][a-z0-9_]*`. Each name also stands in `PROJECTS_CURATOR` of
`overseer/src/domains.nim`, so that `curator/<project>` reads as the rest branch of the project.
Each project carries README.md, PROVENANCE.md, GLOSSARY.md, `<project>.nimble` and `tests/`.

The name of a project is a person, named by what the person does: one short noun, as `crier`. The
Architect rules on each name (#1565, #1935).

`overseer` is the tooling that checks the whole repository.

`teacher` is the domain-neutral worked example of the project shape. It shows every mechanism that
the audit enforces, and a new project copies it.

`wayfarer` holds the portable charter, for one delegate who works alone in another repository. No
project imports it.

`knoller` holds the fixers of `koch fix` and the checks of the static pass that read one file
alone. It holds the compiler that serves each pin too. `overseer` imports it by a relative path.

`crier` holds the renderer of findings. It prints each finding of a tool in one of the two forms of
STYLE.md §3. Knoller, `overseer` and `koch.nim` import it by a relative path.

`knower` holds the thinking of delegates. That is the parse of their blocks, the log of their
claims, its prior, the score of each claim and the map of each form. `overseer` and `koch.nim`
import it by a relative path, and it imports modules of `overseer` the same way.

`assayer` runs each test file under each configuration of its testament header, with all the
runs in parallel. It requires knoller as a package, for the compiler of each pin, and its
`atlas.lock` pins the commit of knoller that it builds with.

`tallier` is for the profiler that each project can import. Its purpose is to give times and counts
in standard data forms, and to leave their look to each importer. `overseer` imports its guard by a
relative path, to count the probes of each project.

`tailor` is for the settings of a person, and for the ways to give a command. Its purpose is to keep
each setting in a file that a person can export and import. It is also to let each way of input
reach each command.

`bouncer` checks each identifier against its type, as a TypeID over a UUID. `knower` imports it
by a relative path, for the TypeIDs of each row of a log of claims.

Work on a project from branch `curator/<project>/<name>`, and rest on `curator/<project>`. Work on
the rules and the root files from `curator/<name>`, and rest on `curator`. See
[CURATOR.md](../CURATOR.md).
