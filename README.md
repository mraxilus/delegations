# Delegations

The third repository in a chain. [explorations](https://gitlab.com/mraxilus/explorations)
tries ideas, [replications](https://gitlab.com/mraxilus/replications) rebuilds work worth
understanding, and delegations makes quick progress on prototypes without the Architect
writing code directly. The Architect decides every design, and language models write every
line, under [CONSTITUTION.md](CONSTITUTION.md) and [STYLE.md](STYLE.md). They record what was
decided, what was rejected and what it costs, in the `PROVENANCE.md` of each project. The
words that the repository uses for itself are in [GLOSSARY.md](GLOSSARY.md).

Overarching theme: methods of communication.

[Delegations](https://claude.ai/artifact/6GF2uGVac5PPzAhY5Cnf1c) is the page of the repository. It
links the home page of each project that publishes pages, and only the Architect can open it.

## Domains

| Folder | Name | Theme |
|--------|------|-------|
| abstand | abstand | Music. |
| bangu | bangu | Language. |
| common | common | Modules that projects of every domain import. |
| ronri | ronri | Computing. |
| sincopa | síncopa | Dance and movement. |

## Layout

```text
README.md  LICENSE.md  CONSTITUTION.md  STYLE.md  EXAMPLES.md  CURATOR.md  COORDINATOR.md
CONTRIBUTOR.md  GUIDE.md  AGENTS.md  CLAUDE.md  GLOSSARY.md  koch.nim  koch.nim.cfg  koch.nims
delegations.nimble  .gitignore  .gitattributes  .github/  .claude/  .githooks/
curator/README.md                        curator projects: overseer, teacher, any other
curator/<project>/                       README.md  PROVENANCE.md  GLOSSARY.md  <project>.nimble
                                         src/  tests/  [tools/build.nim  pages/  mockups/
                                         atlas.config  atlas.lock  nim.cfg  package.json]
contributor/README.md                    contributor projects, grouped by domain
contributor/<domain>/README.md           domain theme
contributor/<domain>/<project>/          same shape as a curator project
```

## Use a project in another repository

Atlas gives you every project of this repository with one line, and nothing to build by hand. Run
it in the folder of your own project:

```sh
atlas init                                                  # once, where Atlas has no project
atlas use "https://github.com/mraxilus/delegations#head"    # every project, at one commit
```

Then import a project by its name, as `import crier` or `import knoller/pins`. Atlas writes the
search path into your `nim.cfg` itself. To run a tool, name its source, and Nim builds it on the
first run alone:

```sh
nim r --hints:off deps/delegations/curator/assayer/src/assayer.nim tests/test_matrix.nim
```

- **`#head` follows `main`, and `#<commit>` holds one commit.** Write one of them. With the address
  alone, Atlas stays at the first commit of the current version.
- **Commit your nimble file and your `nim.cfg`, and never `deps/`.** In a fresh clone,
  `atlas install` restores the rest. With `#head`, it takes the newest commit, whatever
  `atlas.lock` says.
- **Leave `--noexec` out, and run `atlas install` after `atlas rep`.** An install hook writes the
  modules that you import, and those two skip it.
- **Where your `atlas.config` names another folder, write it in place of `deps`.** Remove an older
  override of one project, as `knoller`, first.
- **Each project takes the module of its name, and the modules below it.** So `import crier` finds
  the project, and not a `crier.nim` that another search path of yours holds.
- **A project can lag another one that it uses, and then not build at `#head`.** `koch check` names
  each such project but `pga_benchmark` and `pga_visualiser`, and its next pull request takes the
  change. Until then, name an earlier commit with `#<commit>`.
- `pga_benchmark` and `pga_visualiser` also need the library `pga` on your search path. That
  library is in another repository, and it is no package yet.

`delegations.nimble` is the whole package. It holds no list of projects and no copy of code: its
hook reads the folders.

## Roles

- The **coordinator** delegate starts the other delegates and presents to the Architect, in
  one place, everything that waits on them. It decides nothing and writes no file. At most one
  root coordinator works at a time. It starts from [COORDINATOR.md](COORDINATOR.md). The
  Architect trials it over each project, curator and contributor.
- A **curator** delegate keeps the rules, the root files and the curator projects, and never
  writes code inside a contributor project. It starts from [CURATOR.md](CURATOR.md).
- A **contributor** delegate builds one project and touches nothing outside its folder. It
  starts from [CONTRIBUTOR.md](CONTRIBUTOR.md).
- Each harness reads `AGENTS.md` first, the entry file. It sends each delegate first to Claims
  and evidence, the last article of the constitution. Then it sends the delegate to the file of
  its role, whose section Read first is the one reading order of the role.
- [GUIDE.md](GUIDE.md) is the how-to that they share. Every word they write for a person is
  Simplified Technical English, and the guide gives the rules.

## Issues

Issues carry what the two roles say to each other, in both directions, without the Architect
standing between them. A contributor blocked by a rule opens one to ask for the rule to
change. A curator who reads a project and finds something opens one to say what it found. It
may not edit the source of a contributor. Either way the answer is written on the issue, and
the Architect decides.

They also carry the queue of each delegate, because a delegate ends and takes its intentions
with it. The project record says what **is**, and an issue says what is **queued**. An issue links
the record rather than restates it.

Every delegate posts as the same account, so each issue carries a label that says whose it
is. The label is the role string that the branch names. It is `curator` for the rules, the
checks, the merge process and the root files. It is `curator/<project>` or
`contributor/<domain>/<project>` for one project. A delegate finds its work by a filter on
its own label. Role labels are added and never removed, so when an answer hands work across,
the label of the other role joins the first.

One label marks a state instead. `architect` sits on each issue or pull request that waits on
the Architect, and comes off when the wait ends.

## Branches and checks

`main` is protected, and the Architect merges pull requests by hand. Branches mirror paths.
`contributor/<domain>/<project>/<name>` and `curator/<project>/<name>` may change only that
project, and `curator/<name>` is rules and root work.

Each pull request runs the checks of [`check.yml`](.github/workflows/check.yml), and branch
protection lets it merge only when each check that runs is green. `nim r koch check` runs the
same checks locally, against a fresh `origin/main`, before each push. The
[checks reference of `CURATOR.md`](CURATOR.md#checks-reference) gives each subcommand of koch, with
what it reads and what it does. The header of [`check.yml`](.github/workflows/check.yml)
describes each job of that workflow.

`role.yml` runs beside it on every pull request, and again whenever a label changes. Its first
job labels the pull request with the role that the branch names. Its second job holds the
opening role line and the labels to that role. It also holds the title to the grammar of a
commit, and the body to the form of the template.

The other workflows watch the rest. `watch.yml` opens an issue labelled `curator` when a run
on `main` concludes failure. `head.yml` runs the `head` subcommand of each project daily, and keeps
one issue open for each project while that subcommand fails. `nim.yml` asks nim-lang.org weekly for
each later release of Nim. It keeps one issue open while the pin of `curator/overseer` lags the
latest release of its series.

`npm.yml` asks npm weekly for advisories. It keeps one issue open for each project whose lock holds
a package that an advisory names.

`draft.yml` returns a ready pull request to draft when a push lands on it. `architect.yml`
removes the label `architect` from an issue or pull request that closes. `posts.yml` comments
once on an issue or a comment that lands with no role line. `ledger.yml` reads daily what
GitHub records of the rules that no check reaches:

- a pull request ready without a green run;
- a `Closes #N` that never fired;
- an issue or pull request without its role line or label;
- an issue whose title opens with a commit prefix;
- an issue or pull request closed with the `architect` label still on it;
- the rulesets of `main` and of every branch, and the merge settings, against the list in
  `CURATOR.md`.

`koch.nim` drives everything, as a compiled Nim program, in the shape that the repository of
Nim itself uses. `./koch` alone lists every subcommand with its effect. `nim r koch list-packages`
prints what a machine needs installed before any of it runs. That is the packages of koch
itself and of every project, one to a line, so it pipes straight into a package manager. With the
path of one project and `--windows`, it adds what a build for Windows needs. Any Nim that builds
koch is the only thing it cannot name for you.

The pinned compiler of each project is resolved from `PATH`, from a cache, or from a
download. So one machine runs the suites of every project, whatever they pin. Dependencies
are held for each project with Atlas. Lock files are committed, and checkouts never are.

## Licence

[Prosperity Public License 3.0.0](LICENSE.md).
