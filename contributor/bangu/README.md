# bangu

Language.

The page [Delegations › Bangu](https://claude.ai/artifact/Anf9yuA6LAu1i3SzETepbg)
shows each project.

One folder for each project sits directly under this one. Each one carries README.md,
PROVENANCE.md, GLOSSARY.md, `<project>.nimble` and `tests/`. To start one, follow
[CONTRIBUTOR.md](../../CONTRIBUTOR.md) on branch `contributor/bangu/<project>/<name>`.

## The names of the projects

Each project of `bangu` takes the lojban name of a role that tends trees, as the Architect ruled
on 2026-11-15 (#920). The tree is the tree of each sentence, which the parser builds. The README
of each project says its role. A path writes the apostrophe of a lojban word as `h`, since a Nim
module name must be a Nim identifier.

- `tsicrepu`, from `tsiju crepu`: the seed collector. It writes recorded speech as syllables, with
  a capital for stress, and marks each sound that it finds unclear. It will also hear speech as
  it arrives (#919).
- `ricysoho`, written `ricyso'o`, from `tricu sombo`: the silviculturist, who plants trees. It
  parses lojban, and builds the tree of each sentence.
- `rickuhi`, written `ricku'i`, from `tricu kurji`: the arborist, who takes care of trees. It
  judges what the grammar cannot see, and finds the sumti that each `ri` repeats. It also lists the
  repairs of one word for each sentence that the parser marks (#918).
- `rictadni`, from `tricu tadni`: the dendrologist, who studies trees. It tags things with lojban
  words, and reduces each tag to the words of its tanru.
- `rictaigau`, from `tricu tarmi gasnu`: the topiarist, who gives trees their form. It takes over
  the editor of `ricyso'o`, in which a person writes lojban and sees the tree of each sentence
  (#1643).

So the seed collector gathers the sounds, the silviculturist plants the tree of each sentence, and
the arborist tends it. The topiarist gives it its form while a person writes, and the dendrologist
studies the tree of each tag.

## What `ri` repeats

By [section 7.6](https://lojban.github.io/cll/7/6/) of The Complete Lojban Language (CLL), each
`ri` repeats the last complete sumti before it. Sumti take their order from where each one
begins, so a sumti inside another one is more recent than the sumti that holds it. After
`lo tcidu be lo se ciska`, `ri` repeats the inner `lo se ciska`, and not the whole sumti.
A sumti that holds the `ri` is not complete yet, so `ri` never repeats it. `ri` skips most
other cmavo of `KOhA`, such as `mi`, and each letter word of `BY`, but not `ti`, `ta` or `tu`.
An earlier `ri` stands for the sumti that it repeats.

If `ri` would repeat a sumti that you do not mean, write the one that you mean in full. Or put
`goi ko'a` after it where it first stands, and write `ko'a` from then on (CLL 7.5). `ra` repeats
a recent sumti and `ru` an older one, and the reader must guess which (CLL 7.6). A check of
grammar passes a `ri` that repeats a sumti that you do not mean. So find what each `ri` repeats
in each record or comment that you write. `references` of `rickuhi` finds it by these rules, and
[its README](rickuhi/README.md) gives the command.
