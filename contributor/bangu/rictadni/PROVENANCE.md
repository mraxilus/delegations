# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-10-24 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a contributor project, from the brief of the Architect. A tag is a gismu or a lujvo that
describes a thing which somebody tags. A search finds every tagged thing by a gismu, or by an
English word that leads to one. The system uses only the compound and parsable nature of lojban.

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition, 1997,
from the Logical Language Group. The text used is the edition at `lojban.github.io/cll`, which is
the first edition with errata. This project reads each word through `ricyso'o`, which
replicates chapters 3 and 4, and the fold of chapters 5, 7, 9, 12 and 15. This project replicates
the tag of 4.5 and 4.11 itself. It also replicates what a group does to a run of tanru units in
chapters 5, 12 and 15. The suites carry the names of those chapters, and each assertion cites its
section or example.

The Architect ruled that the project writes the name of the language in lowercase, as lojban.
In lojban, a capital letter marks irregular stress (CLL 3.9), and the name has none. A title
keeps its capital, as The Complete Lojban Language does. So do the word lists, the notice of the
group, and a name in code such as `Notation.Lojban`, whose case Article V sets. Verified by
`suites/test_suggestions.nim`, for each line of the report and of the system text.

## Reading through ricysoho

**This project reads lojban through the package `ricysoho`, and holds no copy of its modules.**
`ricysoho` is the package of the project `ricyso'o`, which reads any lojban that the rules of CLL
admit, as the Architect ruled. The letters, the forms and the lujvo stand there, with the words
and rafsi of the gismu list. So do the reader of a word, its rendering and the fold of a tanru,
each with its suite. This project holds the policy of a tag, the English of the gismu list, the
whole lujvo list, and the runs that search ranks by. The Architect ruled that the tagger alone
restricts words.

**This project requires the parser as a package, at one commit of `main` that `atlas.lock`
pins.** Each module that reads lojban imports the umbrella of the parser by the name of its
package. Atlas clones this repository into `dependencies/ricysoho`, and `nim.cfg` names the
folder of the parser in that clone. So no import and no search path leads out of the folder of
this project. A move of the folder of the parser then changes no module here while the lock
stays. The Architect ruled this route on #920, so that the curator can move both folders.

Verified by the move of both folders, `7d1eec65` of #944, with the lock at `0d6eaaeb`. It renames
each file of this project, and changes only the line of `atlas.lock` that names the nimble file,
by `git diff -M 7d1eec65^1 7d1eec65` on 2026-11-19. Its push run of `check` passes the suites of
this project.

No code here names the folder of this project or its nimble file. Verified by hand with
`git grep -E 'rictadni\.nimble|bangu/rictadni|\.\./rictadni' -- '*.nim'` in this folder,
2026-11-19.
Only a doc comment of `suites/test_build.nim` names the folder, where it quotes its case.
Verified by `suites/test_build.nim`, which copies a project under 34 folder names: the old name, the
new one and 32 seeded names.

**The profiler `tallier`, the settings of `tailor` and the save of `glazier` come from the same
clone, at the same commit.** Atlas takes one package from one repository, so two requirements on
this repository find no release that suits both. So `nim.cfg` names the folders
`contributor/common/glazier`, `contributor/common/tailor` and `contributor/common/tallier` of the
clone, and `rictadni.nimble` names the parser alone. That Atlas finds no such release is verified by
hand with `atlas install`, 2026-12-25. Cost: the pin of one moves the others.

- Origin: this repository on GitHub, `https://github.com/mraxilus/delegations`, in the folder
  `contributor/bangu/ricysoho`. The commit is `3bf6ab6792327ac7b9a133a7ad94b51859a1c684` of
  `main`, dated 2027-01-02. The licence is the Prosperity Public License 3.0.0, as
  `ricysoho.nimble` gives it.
- Cost: the parser gives its messages in Lojban. So a report of `tagger` on a broken index holds a
  Lojban sentence. The subcommands `lists` and `head` print one where a list is missing, and
  `translations` where a fetch fails. Each of them, and `page` with Alice, prints one where
  `sha256sum` fails.
- `atlas.config` maps the name `ricysoho` to that address, with the folder as `?subdir=`,
  since a requirement reads no folder. `curator/assayer` requires knoller the same way.
  `curator/assayer/PROVENANCE.md`, Package, gives each form that Atlas 0.14.7 refuses, verified
  there and not here.
- `tools/lists.nim` imports `tools/lists` of the parser, which stands outside its `srcDir`, so
  no search path reaches it by the name of the package. It imports that module from the clone, by
  a relative path that stays inside this project. `tools/page.nim` imports `tools/translations`
  and `tools/lines` the same way, which read and lay out the text of Alice (Tag page).
- `tools/page.nim` holds its own list of works for the menu, and the routine that reads them. An
  import may take what parses, and no code that builds a page, as D1 on #1058 ruled (#2033). Cost:
  each copy names its original, and takes its fixes by hand.
- The tag page also imports `style`, `sidebar` and `samples` of `ricysoho`, which the parser keeps
  off its umbrella for the pages of other projects.
- Rejected: an import by relative path into the folder of the parser. A move of either folder
  breaks each such import, and the curator writes no code inside this project.
- Rejected: copies of the modules, which Article II.9 refuses where no constraint forces them.
- Rejected: an import of each module that the tagger needs, which compiles faster (Figures) but
  reaches past the umbrella that the parser presents.
- Cost: a change to the parser reaches this project only when the lock moves to a newer commit.
  So a change to the parser selects no suite of this project, and a move of the lock selects them.
  Verified by hand with `nim r koch list-projects` at `3b692a0c`, 2026-11-19. A probe commit that
  changes a source of the parser plans `ricysoho` alone. One that changes `atlas.lock` plans this
  project.
- Cost: `atlas.config`, `nim.cfg`, `tools/lists.nim`, `tools/page.nim` and `suites/test_names.nim`
  name the folder of the parser as the clone holds it. So a move of the lock past a move of the
  parser changes all five.
- Cost: the clone holds the whole repository, 55 MiB by `du -sh dependencies/ricysoho` on
  2026-11-19, against no clone for an import by path.
- Cost: `atlas changed` warns that the remote of the clone differs from the address in the lock,
  since the clone has no query. It still exits 0, so the restore of koch passes. Verified by hand
  with Atlas 0.14.7, 2026-11-15.
- Cost: the umbrella compiles every module of the parser, the grammar among them, so each compile
  from an empty cache takes longer (Figures).
- Verified by hand at `3b692a0c`, 2026-11-19: with no `dependencies/`, `nim r koch fetch-deps
  contributor/bangu/rictadni` restores the lock with no finding, and `nim r koch test
  contributor/bangu/rictadni` then passes. `nim check --processing:filenames --listFullPaths:on`
  reads the parser only from the clone, and nothing from its folder in the tree, for
  `src/rictadni.nim`, `suggester` and `suites/test_tags.nim`. `tools/build.nim` reads none of it.
- Verified by hand with `git grep -E '\.\./(lojban_parser|ricysoho)/' -- '*.nim'` in this folder,
  2026-11-19: none names either. At `0d6eaaeb`, where each import went by path, the same pattern
  finds each one in `contributor/bangu/lojban_tagger`.

**This project names its own types and constants apart from those of the parser.** The parser
exports `Reading` and `Refusal` for one word, so the types of a tag take the qualifier `Tag`, as
`ReadingTag` and `RefusalTag`. The parser also exports `EntryGismu` from a module named
`entries`, as this project does, and no qualifier tells two modules of one name apart. So the
English entry of the gismu list is `EntryGismuEnglish`. The parser exports `HEADER`, the
directives that open its NIF, so the lines that open each NIF here are `HEADER_NIF`. Verified by
`test_names.nim`, over each type, constant and variable that the umbrella of the parser exports.

Rejected: `index.HEADER` at each use, which leaves each later module that imports both to meet
the clash. The lists of the parser stay off its umbrella, so the two `LIST_GISMU` meet only where
a module imports both lists. Nim reads `LETTERS` and the `Letters` of `std/strutils` as one name,
so the code writes `ricysoho.LETTERS`. Verified by hand with Nim 2.4.0, 2026-11-07: an
`EntryGismu` of this project, and an unqualified `LETTERS`, each stop the compile as an ambiguous
identifier. At `831d902d`, a bare `HEADER` stops the compile of `suites/test_index.nim` the same
way, verified by hand with Nim 2.4.0 on 2026-11-11. `Reading` and `Refusal` fall under the same
rule (expected).

## Word lists

**The lists are the public-domain lists of the Logical Language Group, as Debian packages them.**
The source is `gismu.txt` and `lujvo.txt` of the package `lojban-common`, version 1.5+dfsg.1-4.
The header of `gismu.txt` dates it 9/26/94. The group placed this material in the public domain.
It asks that a derived work state the facts of its derivation and give the address of the group.
The header of each rendered module does both.

**The lists are committed as typed Nim, and a converter renders them.** `nim r tools/build.nim
lists` reads both files, checks the SHA-256 of each against a pin of `ricysoho`, and
writes `src/rictadni/lists/gismu.nim` and `lujvo.nim`. Each is a module of typed constants,
and its header names that subcommand, as the rule of data asks (CONTRIBUTOR.md, Data). The compiler
checks each field against the types of `entries.nim`.

**A field that every line holds takes `{.requiresInit.}`, so an entry that lacks one does not
compile.** The marked fields are the word, keyword and definition of a gismu, and the word,
notation, parts and gloss of a lujvo. The hint is empty by right, so it stays unmarked. The zero
value of the notation is `Lojban`, so an entry with no notation would claim the notation of
lojban for an English line. Verified by `suites/test_lists.nim`, which holds that an entry
without each marked field does not compile.

Cost: `mapIt` declares `var it`, so it does not compile over an entry, and the suites read fields
by `collect` or a loop. Each seq of entries gives the warnings `UnsafeSetLen` and `UnsafeDefault`
of Nim 2.2.12 and 2.4.0. `newSeq` of entries also gives `ProveInit`, which Nim says will become an
error, so the suites use `newSeqOfCap`. Verified by hand with `nim check` of the stub on
2026-11-03, and with a probe of `mapIt` and `newSeq` on both compilers on 2026-11-04.

Rejected: the text files as they are, because the checker
reads no `.txt`. Rejected: JSON, which the Architect asked to stop using by default, and which
checks no field. Rejected: a read of the package at compile time, which would make every build
need the package. The Architect ruled that the lists change seldom, so a commit is right.

**A daily `head` subcommand watches the source.** It renders both modules again from the installed
package, and compares the digests and the text with what is committed. Where Debian moves a list,
`head` fails, and `lists` refuses until somebody moves the pin. Verified by hand on this machine,
2026-11-07: `head` exits 0 against `lojban-common` 1.5+dfsg.1-4.

**The converter keeps the fields that tagging, search and `read` use.** From `gismu.txt` it keeps
the word, the keyword, the hint and the definition, by fixed columns. The columns were
measured over every line, and no character falls between two fields. From `lujvo.txt` it keeps the
word, the parts and the gloss. It drops the textbook lesson, the frequency, the notes and the
place structures.

Cost: a subcommand that wants one of those changes the converter and both lists in
one commit. Verified by `suites/test_lists.nim`, on lines copied from both files.

**The gismu list keeps the English of each word, and the parser keeps its rafsi.** The Architect
ruled that the parser keeps the rafsi of each gismu and cmavo, and that the English stays here.
Both converters keep each line of one `gismu.txt`, so entry `i` here is the English of `Word(i)`
of the parser. The converter takes the reader of each source and both pins from
`ricysoho/tools/lists.nim`, so one pin serves both lists.

A static check of `english.nim` holds both lists to one order, word for word. So a list that moves
on one side alone stops the build. Verified by hand on 2026-11-07 with Nim 2.4.0, on a copy outside
the tree. One changed word stops the compile at the check of each entry. One dropped entry stops it
at the check of the count.

**Rendering keeps every character of each field.** A string too long for one line is split after
a run of spaces, so its pieces join back into the field exactly. The definitions of `co'a`,
`co'u`, `sirji` and `za'o` hold runs of spaces, and the suite holds them against lines copied from
`gismu.txt`. Verified by `suites/test_lists.nim`, which also compares the whole committed list
with the installed file where `lojban-common` is present.

**The lujvo list writes a tanru in two notations, and the converter keeps both.** Most lines name
the parts in lojban, after a colon. Other lines name them by English keywords of gismu, after
`#`, as `ci'erkei#system+play`. For those lines, the English index reads the gismu from the word
itself. Lines of other shapes are left out, and the rendered header counts them. The phrase in
place of a word, the line with no gloss, and the comma inside a tanru are such shapes.

## Tags

**A tag is the words of its tanru, never its spelling.** 4.5 says that the rafsi chosen do not
change a lujvo. So `brivla`, `brivalsi`, `bridyvla` and `bridyvalsi` read as one tag,
`bridi+valsi`. The order of the words stays, because a tanru is a modifier, then a head. `$`
renders the form that 4.12 scores lowest, and the first in order of choice on a tie. Verified by
`suites/test_tags.nim`.

**A lujvo that holds a rafsi of a cmavo is a tag, and keeps its cmavo.** The Architect ruled that
`selci'a` is a tag, which acts as `ciska` in search, and ranks first where somebody searches for
`selci'a` itself. So the tag keeps `se`, and `gismu` gives the words that search matches on.

A cmavo alone is no tag. Neither is a lujvo that ends in a cmavo, because 4.11 step 2 ends a tanru
in a gismu. A tag with no gismu would match every resource. Verified by `suites/test_tags.nim`.

**This project folds case and drops commas before the parser reads, and it refuses `h`.** A
capital marks irregular stress, which no brivla carries (3.1, 3.9). A comma marks a syllable
break, and no two words differ by a comma alone (3.3). 3.3 also says that the letter `h` does not
stand for the apostrophe.

The fold of case is a choice of this project, since CLL writes no capital in a brivla. A space or
a period inside the text is refused as a letter, because a tag is one word. Verified by
`suites/test_tags.nim`.

**The reader of the parser reads each word, and a tag takes words of the list alone.** The reader
reads by the rules of CLL alone, whether a list holds the word or not. This project then refuses
a gismu that the list lacks as `Unlisted`, and a rafsi that no list assigns as `Rafsi`. It refuses
the 4-letter rafsi that several gismu share as `Ambiguous`. It refuses a cmavo of the list, and a
lujvo that ends in a cmavo, as `Cmavo`. Verified by `suites/test_tags.nim`.

**A refusal says why.** Each refusal is one reason from `RefusalTag`, with a detail that ends in
the offending text. The reader may refuse the text, or read it as no gismu nor lujvo. Then the
refusal is `Hyphen` where its letters split into rafsi that 4.11 joins with other hyphens. The
detail is then the form that 4.11 gives, as `patyta'a` for `patta'a`, and `ro'inre'o` for
`ro'ire'o`, which 4.6 reads as two cmavo. Every other such text is refused as `Shape`.

Cost: the class that the reader gives goes unnamed in the report, as for a cmavo that no list
holds, a cmene or a fu'ivla. Verified by `suites/test_tags.nim` and `suites/test_commands.nim`.

## What cmavo bind

**A tag folds into tanru units by the fold of `ricyso'o`.** A tanru unit is one word with the
cmavo that bind it, as the grammar of CLL names it (21.2, rule 152). The Architect ruled that the
project uses that name (#768). The provenance of the parser holds each rule of the fold, and the
suite `test_tanru_units.nim` of `ricyso'o` holds them. Search ranks by these units (Index and
search), so each cost of the fold shows in the rank:

- `co` inverts the order of a tanru (5.8), but the fold keeps the written order. So the rank does
  not see a run across `co`. Verified by `suites/test_search.nim`.
- The fold reads every tag as a lujvo, so a tag read from tanru text follows 12.11 too.
- 13.13 makes a lujvo with `pev` figurative as a whole, and the fold binds nothing to `pe'a`. So
  `pevyselci'a` ranks for `selci'a`. Verified by `suites/test_search.nim`.
- Rule 152 of 21.2 makes a number and its MOI one tanru unit. The fold keeps each digit as a tanru
  unit of its own. So the term `pavmomci'a` ranks the tag `relpavmomci'a`, whose number is
  21, not 1. Verified by hand with `tagger find` on 2026-11-07. That such tags are rare is assumed.

## English

**English leads to gismu through keywords and glosses.** The keyword and the hint of each gismu
lead to that gismu. The gloss of each lujvo leads to the words of its tanru, cmavo included, and
search matches them on their gismu. The Architect chose these sources. Rejected: the words of the
definitions, which lead `book` to `papri` and to every place structure that mentions a book.
Verified by `suites/test_english.nim`.

**What an English word leads to is a meaning, and not a sense.** The Architect ruled so on #2108
(D3). Rejected: *sense*, the word of WordNet. A sense belongs to one word, and a line of the lists
often holds that word inside a phrase. So `dog` leads to the line `howl [of dog]` too, which says
nothing of what a dog is. Cost: *meaning* is also an everyday word, and it heads the columns of some
tables here.

The lists give 10,112 pairs of an English word and a line that holds it. In 3,878 of them, which is
38%, the word stands alone, as one whole part of the English of that line. A comma, a semicolon or a
slash ends a part. The text in brackets is dropped first, and then a first `to` of each part.
Counted with a program outside the tree over `MEANINGS`, 2026-12-31.

**Seventeen lines of the lujvo list disagree with their own spelling.** Thirteen name the earlier
owner of a rafsi, as `mumcte` names `re` where the list now gives `mum` to `mu`. Four name a
compound cmavo or an English word, as `dazmoipru` names `da'amoi`. A meaning takes the parts that
the line names, and the suite pins each such line by name, so a change to the list shows.

**Function words lead nowhere.** The tokenizer folds case, splits at each character outside `a`
to `z`, and drops tokens of one letter. It also drops the words of `WORDS_FUNCTION`, such as
`the` and `of`, so a phrase is never narrowed by glue. The search for those words is binary, so a
static check fails the build where the list falls out of order. Cost: the list is a judgement, not
a standard, and a word that it holds cannot be searched alone.

## Index and search

**What carries tags is a resource, and the page and the README call it a thing.** The Architect
ruled the word on #2108 (D3), where the card links each source. Papers on tags and Amazon Web
Services call what carries a tag a resource. RFC 3986 (1.1) takes the word for whatever a URI can
identify. Rejected: *entity*, which DataHub says.

A visitor of the page knows *thing* already, and needs no term. Cost: one concept has two words,
since the page, its sections here, the probes and some tests say *thing*.

**The index is one text file of NIF, as the Architect ruled in #1673D2.** Each line after the
header is one resource: its name, then each tag as a tanru, as `datni+vreji`. Confidence and form
gives the form. The reader refuses the whole file at the first fault, and names the text at fault,
the number of its node, or its byte. A writer that kept part would drop the rest of the index on its
next write.

Adding no tag changes nothing, so no resource is ever left without a tag. Verified by
`suites/test_index.nim`.

**Each tag keeps the gloss and the confidence of the suggestion that it came from.** The search
reads the gloss, and the card of the page shows both. A tag that a person typed has neither. So a
later tool can show first the tags that nobody was sure of.

A tag that a resource holds stays as it is when it is added again. So a suggestion never makes a
typed tag look doubtful. Cost: a newer gloss and confidence of a held tag are dropped, and `untag`
then `tag` takes them. Verified by `suites/test_index.nim`.

**The reader also takes each index file of the form before NIF.** There, each line holds a name, a
tab, then the tags. The first change writes the file as NIF, and nothing writes the old form. Cost:
a `tagger` before 0.2.0 refuses the file after that. Verified by `suites/test_index.nim`, over
random files of the old form, and by `suites/test_tagger.nim` through the binary.

Rejected: the old form with a number beside each tag. The rule of data moves a format to NIF or
Protocol Buffers when its shape changes (CONTRIBUTOR.md, Data). Rejected: Protocol Buffers, whose
binary a person cannot read or edit.

Cost: no tool splits the file at a tab, but the lines that `tagger` prints still split there. Cost:
NIF escapes an apostrophe and a bracket, so `Alice's` reads `Alice\27s` in the file. Cost: a larger
file takes longer to read (Figures).

Cost: the reader of `ricyso'o` keeps no line, so a fault in a file edited by hand is named without
its line. Cost: a file cut at the end of a line reads as fewer resources, as the old form did. A
length or a checksum in the file would refuse that cut, and each edit by hand too.

**A term becomes sets of gismu, and a resource meets the term where it holds one set whole.** A
lojban term gives one set, the gismu of its tanru. An English term gives one set for each meaning
that it leads to. So `vreji` finds a resource tagged `datnyvei`, and `datnyvei` finds what `datni`
and `vreji` tag together.

Cost: order and relation are lost, so the tanru `patfu mamta` and the lujvo `mampa'u` find each
other. Verified by `suites/test_search.nim`.

**An English term also meets a resource where the gloss of one of its tags holds each word of the
term.** A suggestion tags a text on a wind as `brife`, glossed wind, and the gismu list calls
`brife` a breeze. So `wind` finds that text by the gloss alone. Of the simulated searches of groups,
88% find the thing so, and 58% find it by gismu alone (Confidences and searches).

The gloss counts as the gismu do. It adds no rank, and a resource that both find counts once. Each
word of the term must stand whole in one gloss, in any case. A lojban term reads no gloss, since it
names its gismu itself. Verified by `suites/test_search.nim`, against an oracle that splits each
gloss by `toTokens`, where the search reads the gloss in place.

- **Rejected: the gloss as one more meaning of its gismu, for each resource.** The sense of one text
  would then name that gismu in each other text.
- **Rejected: the gloss only for a word that the lists lead nowhere.** Of the same searches, 80%
  would find the thing, and `wind` would not, since the lists lead it to `brife kluza`.
- **Cost:** each search lists 0.78 wrong things, and not 0.60, over an index of 22 things. Of 3,800
  searches that find the thing by gismu alone, 80 put it later with the gloss, and 60 of them no
  longer first.
- **Cost:** a resource that a person tags by hand has no gloss, so its gismu alone find it. A tag of
  an index that kept no glosses gets one only after `untag`, since a held tag stays as it is.
- **Cost:** the index file grows by a third, and each copy of a tag copies one text more. An act
  that changes or reads the index takes 24 to 40% more words of memory. `tests/costs_page.nim`
  counts that over 200 things, whose tags each hold a gloss and a confidence, 2027-01-01. Profile of
  the tag page gives the time that a person waits.
- **Cost:** no test reads how well the gloss of a real suggestion fits what a person types.

**An English word that finds nothing is read by its forms: `volcanoes` by `volcano`, and `chore` by
the gloss `chores`.** The first form is the word itself, and then come its base forms, that of the
longest ending first. A form finds what the lists give for it, and each gloss with a word of that
form. The first form that finds something counts, and the report names it.

The endings are those that Morphy of WordNet detaches. The table is that of `wordnet.py` of NLTK,
read at its branch `develop` on 2027-01-02. Verified by `suites/test_english.nim`, over each word of
the lists and over random glosses. Verified by `suites/test_search.nim` too, against an oracle that
splits each gloss. Each of 16 breaks of the code fails a suite (by hand, 2027-01-02).

- So a word that finds something finds what it did, and only an empty answer changes.
- **Rejected: the forms of each word, also of one that finds something.** They find no more, put
  fewer things first, and list more wrong ones (Confidences and searches).
- **Rejected: base forms of the word alone, and not of the gloss.** `programs` would then find a
  text glossed `program`, and `program` no text glossed `programs`. They find less too.
- **Rejected: a stemmer, as that of Porter.** It gives stems that are no words, as `happi` for
  `happy` (recalled). So the lists and each gloss would need stems of their own.
- **Cost:** some base forms are other words. Morphy takes `-er` and `-est` from adjectives alone,
  and the table takes them from each word. So `beer` finds a text on a `bee`, and `seed` one that
  `see` finds. Each found nothing before, and the report says which form search took. Without both
  endings, search finds 89.7% of its things, and not 90.5%.
- **Cost:** WordNet lists some words one by one, and those keep their form here. They double a
  letter, as `running`, or change inside, as `mice` and `knives`. Words in `-y` are so too, as
  `studied` and `happiest`. A phrase, as `rabbit holes` in one term, keeps its form as well.
- **Cost:** in a query of several terms, a word that now finds something adds to the count of terms.
  Of 5,248 searches that put their thing first, 61 no longer do.
- **Cost:** a word that finds nothing walks the index once more, and twice where a form finds
  something. So a plural takes 1.8 ms in the menu over 1,000 things, and 1.3 ms without. Over 10,000
  things, it takes 10 to 11 ms, and 4 to 6 ms without. Each is the middle one of 72 searches, in
  Chromium 158 on a Linux machine of four cores, with both pages in turn, 2027-01-02.

**A query shows each resource that one of its terms finds, and the resources that meet the most
terms come first.** The Architect ruled so (D5 c on #779). The resources that meet every term come
first, then the resources that meet one term fewer, and so on down to one term. So a term that
finds nothing does not empty the result. Over the tags of Alice's Adventures in Wonderland, as a
person types them, `rabbit hole` and `cheshire cat` find the book, though `hole` and `cheshire` find
nothing.

The resources that meet every term are what the conjunction of the terms finds, in the same order.
Verified by `suites/test_search.nim`, against an oracle of the conjunction that shares no code
with `find`. Verified by `suites/test_commands.nim` for the book.

Each term counts once for each time that the query names it. Verified by `suites/test_search.nim`.
Cost: every term counts the same, so a resource that meets two wide terms comes before a resource
that meets one narrow term. Cost: the search tests every resource against every term, with no stop
at the first term that it fails (Figures).

**A tag folds into tanru units only where a term ranks.** One gismu ranks nothing, and nor does an
English term. On the page, that fold would take 3.2 of the 4.6 million words of a search over 200
things. `tools/guard.nim` of `tallier` counted both at `d4de0b70`, 2026-12-31.

The words of a resource stand in one list that serves each resource in turn. Rejected: no list, with
each gismu sought in the tags. An English word of 107 meanings then takes 7.13 million instructions,
against 5.18 million with the list, over 200 things. One lujvo takes 3.45 million, against 3.51
million. `koch count-costs` counted both forms at `570dbdaf`, 2026-12-31.

The report names each term that finds nothing in the index, because the output does not show it. It
also counts the things that a term finds by a gloss alone. Otherwise a thing with `brife` would
stand under a line that leads `wind` to other gismu. Verified by `suites/test_commands.nim`.

In a query of several terms, the report of a term with a cmavo says where its rank applies. The
output line of a resource does not say how many terms it meets, so its form stays the same for
other tools. Verified by `suites/test_commands.nim`.

**A lojban term that holds a cmavo ranks first each resource with a tag that holds its tanru units
unbroken.** The Architect ruled that a search for `selci'a` lists first each resource with a tag
that holds `se` right before `ciska`, wherever the pair stands. The net result of the cmavo around
the pair decides, and a longer term ranks by an unbroken run too. A search for `ciska` gives no
priority. So the search finds what the gismu find. Then it puts first each resource with a tag whose
tanru units hold those of the term in order, with nothing between them.

So `selci'a`, `selci'avei` and `veirselci'a` rank for `selci'a`. `selselci'a`, `terselci'a` and
`nalselci'a` do not, because their cmavo convert or negate `se ciska`. A term whose cmavo all fold
away ranks nothing, as a gismu does. The rank orders the resources that meet the same number of
terms. Each of its two tiers keeps the order of the index. Verified by `suites/test_search.nim`.

A group that cmavo bind changes a run inside it in three ways, and then the run does not rank. A
run that ends where the group ends holds its head, which a conversion converts (5.11) and an
abstraction turns to an event (12.12). A negation denies every part of the group (15.4). A group
that the run leaves open must end where the run ends. Verified by
`suites/test_runs.nim` and `suites/test_search.nim`.

The runs read the role of each cmavo from its selma'o in the cmavo list of the parser. KE opens a
group, KEhE closes it, and NA and NAhE deny. Verified by `suites/test_runs.nim`.

So the term `selci'avei` does not rank `selselci'avei`, which 12.11 reads as the converse of
`selci'avei`. The term `selci'a` does not rank `selkemveiselci'a` or `nalkemselci'avei`. A modifier
inside a converted group keeps its places, so the term `selci'a` ranks `selselci'avei`.

The test is a run of tanru units, and not a part of the grouped tanru, because a lujvo often
leaves its grouping out. Lujvo makers often leave `ke` out (4.10, 12.11), so the rafsi hold only
the run. Cost: the term `selci'avei` ranks a tag of `vreta se ciska vreji`, where `vreta` groups
with `se ciska` first (5.3). Verified by `suites/test_search.nim`.

**An English term ranks nothing, because the ruling on the rank names a term typed in lojban.**
The Architect ruled so (#768), since an English word can lead to several meanings. So `writing`
leads to several meanings, among them a writing desk and a joke, and only the joke,
`xajmi+se+finti`, holds a cmavo. A rank by that meaning would put jokes first, which the user may
not mean. Rejected: a rank by each meaning that holds a cmavo. Verified by
`suites/test_search.nim`.

## Suggestion

**The tool suggests each gismu that a search might use.** One tag for each text, such as
`selmacygu'e` for Alice's Adventures in Wonderland, finds that text by one tanru alone. So the
Architect ruled that the tool suggests each tag that a person might use to find a work, or other
content, in a database. That person may not remember its title or its names, and a word of form,
such as book, counts. Verified by `suites/test_suggestions.nim`, which holds the prompt.

**The model decides how many gismu a text needs, up to 32.** The Architect chose this over a hard
cap of ten tags, and over a threshold in an embedding space. The prompt states 32 as a cap and not
as a target, and asks for the most likely search first. The tool reads the first 32 elements of
an answer, and the report counts the rest, which the tool never reads. A user who wants fewer tags
cuts the ordered output, for example with `head -n 10`. Verified by `suites/test_suggestions.nim`,
which holds the prompt, and reads each count of elements from 0 to 64.

**A suggested tag is one gismu, because the search matches gismu across tags.** The Architect
ruled that the tool suggests gismu alone, while `tagger` still reads lujvo in tags and in search.
A resource meets a term where each gismu of one meaning of the term stands in any of its tags
(`search.nim`). So gismu tags, each apart, meet an English word whose meaning holds several gismu.
The prompt asks for each gismu of such an idea, and the reader drops each lujvo and each cmavo.

Verified by hand with `binaries/tagger find` on 2026-10-31, over one thing with the tags `cukta`,
`nixli`, `ractu`, `kevna`, `nobli`, `traji`, `turni` and `mlatu`. The terms `book`, `girl`, `cat`
and `rabbit` find it. So do `queen` and `king`, through the meanings `nobli+traji+turni` and
`nobli+traji`. Open questions names the terms that find nothing.

**The schema asks for a list of tags, each a gismu with its gloss and its confidence.** The next
section gives the confidence. A pattern of five letters,
built from the letters of `tags.nim`, holds each gismu. The schema has no `maxItems`, because
structured outputs of Claude refuse an array constraint past `minItems` of 0 or 1 with status 400.
The same page lists a simple pattern with a quantifier, such as `{5}`, as supported. Verified by
reading `https://platform.claude.com/docs/en/build-with-claude/structured-outputs`, JSON Schema
limitations, on 2026-10-31.

Cost: a model that reaches for a lujvo or a cmavo must give five letters. So it may give an
unlisted word, which the reader drops, or a listed gismu of another sense, which the reader keeps.
How often either occurs is unmeasured.

Each object of the schema is closed, because Claude and the strict mode of OpenAI both need it.
Each property is required, because the strict mode of OpenAI needs it, and `openrouter` and `chat`
ask for that mode. Claude itself allows optional properties. Verified by reading the page above and
`https://developers.openai.com/api/docs/guides/structured-outputs` on 2026-10-31. One schema
serves all three services, which `suites/test_suggestions.nim` holds.

**An element of the answer that is no gismu of the list drops alone.** The report names the
element by its position and by its reason, and the tool keeps the rest of the answer. A word that
the reader refuses keeps the reason of the reader. A cmavo, a lujvo and an element that is no
object of the schema drop with a reason of their own. A gismu that an earlier element kept drops
as `Duplicate`, so each gismu prints once.

Rejected: a refusal of the whole answer. The tool makes no retry, and the key is for sparing use,
so one bad element would then waste a paid answer. A reply that fails as a whole still fails as
one. Its status, a refusal, a cut, or an answer with no elements can each cause that. Verified by
`suites/test_suggestions.nim`, over each kind of dropped element at each position among kept
gismu, and over every sequence of up to three dropped elements.

**The output holds one gismu to a line, in the order of the answer.** The README passes the output
to `tagger tag` with no quotes, so the shell splits the lines into words. A gismu has five letters,
so no space and no glob character can enter. The flag `--nif` prints the form of the next section
instead.

The report goes to standard error. It names each refusal, then the count of elements that the tool
did not read. Then it names each gismu with its gloss and its confidence. Each string that the model
controls is made printable before it reaches the report.

Where the tool keeps a gismu, the report names the model once, and the model asked where the two
differ. The tool exits 0 where it keeps a gismu, and 1 where it keeps none. Verified by
`suites/test_suggester.nim`, which builds the binary and drives it.

**The system text holds the gismu list, and it is the same bytes on every request.** It gives
each gismu of the list, with its keyword and its hint, so the model sees what the reader accepts.
It holds no cmavo, because no tag may be one. `claude` and `openrouter` mark the text for the
cache, and `chat` caches nothing. Rejected: the definitions too, at five times the size. Verified
by `suites/test_suggestions.nim`.

Cost: the text goes with each request, and the cache helps only within its lifetime. It is 24,398
bytes by one command on 2027-01-01:
`nim r --hints:off --path:src --eval:'import rictadni/suggestions; echo PROMPT_SYSTEM.len'`.
The list with cmavo gave 24,918 bytes at `bf9c82d8` on 2026-10-31, by the same command with the
module `lojban_tagger/suggestions`. On `claude`, each of 36 live replies on 2027-01-01 writes or
reads 13,353 tokens of cache. They count all up to the mark on the system text, so they include what
the API adds for the schema.

**The passage is data inside one element.** Its `&`, `<`, `>` and `"` are escaped, so it can
never close the element. The URL in the element keeps its scheme, host, port and path, so no user
part, query or fragment reaches the service or the report. Cost: a token that a URL holds in its
path, as a share link does, reaches the service and the report. Cost: the page request itself
sends the whole URL to the page host, and to any http proxy. Verified by
`suites/test_suggestions.nim`.

**A text of at most 64 bytes that reads as a tag asks no service.** The tool prints the gismu of
that tag, each once and in order, leaves out its cmavo, and reads no key. A longer text goes to
the service as a passage. A tag of more than six words fails as `Long`. Verified by
`suites/test_suggestions.nim` and `suites/test_suggester.nim`.

Cost: the tool counts the words after `readTag`, so the cap of six words saves none of the time
of the reading. It saves only the time to list and print the gismu and the report. For 18 words,
that took 2.81 µs at most over four runs on Nim 2.2.12 (Figures). Open questions asks about it.

Cost: `tagger read` and `tagger tag` have no cap of words. `$` is the render of `ricyso'o`,
which searches the choices of rafsi by dynamic programming. Its time grows linearly with the words
of the tag (PROVENANCE of `ricyso'o`). The lujvo of 18 words in `TEXT_GIVEN_LONG` renders in
under 0.1 ms in release (Figures).

**The tool speaks the wire format of each of three services.**

- `claude` speaks the Messages API of Anthropic.
- `openrouter` speaks Chat Completions with the routing and cache fields of OpenRouter.
- `chat` speaks Chat Completions with standard fields alone, for any compatible server. Its
  body is a project choice, because no OpenAI reference of Chat Completions was read.

**`claude` and `openrouter` ask Sonnet 5.5 at effort `xhigh` where no setting names one.**
The Architect ruled it on #1047, from the grid of Live replies. It keeps as many gismu of Opus 5.5
at `medium` as Opus keeps again, at about two thirds of the cost of Opus at `medium`.
`LUT_MODEL_BY_SERVICE` and `EFFORT_DEFAULT` of `suggestions.nim` hold it. Rejected: Opus 5.5 at
`high`, which keeps the most gismu at about 1.7 times the cost.

Verified by hand with `binaries/suggester` on 2026-11-26. With no model and no effort set, the
replay of an exchange of Sonnet at `xhigh` from the grid matched.

Cost: Sonnet at `xhigh` spends thinking tokens, and Opus at `medium` spent none. Its answer takes
5.3 to 15.4 s, with a median of 7.2 s. That is the time between two exchange files of one run, over
33 answers under the present prompt in a cloud sandbox, 2027-01-01. The time of Opus at `medium` is
unmeasured. Sonnet at `max` reached the limit of 16,000 output tokens on the article of the grid.
Sonnet at `xhigh` stayed under it in 36 answers of the present prompt, with at most 2,240 output
tokens.

Cost: the default effort also applies to a model that a setting names without an effort.
So `RICTADNI_MODEL` alone now runs at `xhigh`, and spends more than at `medium`. On `openrouter`,
the body asks each provider to take the effort, and no live run tried `xhigh` there.

Cost: the fallback of Sonnet 5.5 goes to Sonnet 5, and it retries a refusal of `cyber` or
`frontier_llm` alone. A refusal of `bio`, `reasoning_extraction` or `general_harms` comes back as
a refusal. Verified by reading the reference of the Claude API in the skill `claude-api`, section
Migrating to Claude Sonnet 5.5, Safeguards and fallback, on 2026-11-26.

The settings come from the environment and from a file on each run (Command line). Verified by
`suites/test_suggestions.nim` against documented shapes. One live reply of `claude` agrees (Live
replies).

**JSON appears only on the wire of each service, which forces it.** An exchange file holds those
bytes unchanged. The rule of data keeps JSON on the wire of an outside service that speaks it alone
(CONTRIBUTOR.md, Data). No exported routine takes or returns a `JsonNode`, so the compiler checks
each field past `suggestions.nim`, which reads each reply. Verified by hand with `grep` over the
source of the project, 2026-11-04.

**`claude` asks for a fallback model on refusal.** The body sends `fallbacks: "default"` and its
beta for each model but `claude-haiku-5-5`. The documentation says that a model with no fallback
runs alone, and that `claude-haiku-5-5` takes none. Cost: a refusal in a billed category is
billed beside the fallback request. Verified by `suites/test_suggestions.nim`, whose table cites
the page for each row.

**`openrouter` names one session, and `claude` can name a workspace.** A fixed `session_id` keeps
the cached system text on one endpoint of OpenRouter, where the passage alone would route each
request apart. Its documentation says so, and no run measured a hit of the cache. The session is
`rictadni`, the name of the project, as the Architect ruled on #946. So the first request after
the rename can miss the cache once.

**Replay still takes an exchange recorded under the old session, `lojban_tagger`.** The stamp of
an exchange and the compare of replay read the whole request, and the body of OpenRouter names
the session. So where the request has no file, replay reads the same request under the old
session (`requestsRead`). Record mode writes under the new request alone. Verified by
`suites/test_suggester.nim`, over a file of the old session and the old format line.

A Claude key that no workspace scopes needs `anthropic-workspace-id`, which `RICTADNI_WORKSPACE`
gives. The workspace goes in a header, never in the body, so the exchange replays under any
workspace. Verified by `suites/test_suggestions.nim` and `suites/test_suggester.nim`.

**There is no retry.** The key is for sparing use. So a reply that fails as a whole goes to the
user, who may run again, and a bad element of the answer drops alone. The report names every cut
and every repair of the text, and the passage element tells the model of each cut. Cost: a
failure that passes, such as an overload, still needs a second run. Verified by
`suites/test_suggestions.nim`.

**The tool reads pages with its own reader, in one pass.** Script, style, iframe and noscript are
raw text to their own end tag, and a comment ends as the HTML tokenizer ends it. The reader
refuses a page with no visible character, so the tool never sends it. Cost: only 23 named
references are decoded, so `&eacute;` stays as written. Rejected: `std/htmlparser`, which Nim
2.2 deprecates, and which recurses and keeps script text. Verified by
`suites/test_suggestions.nim`.

**The encoding comes from the bytes before any label.** A byte order mark wins over each label,
and a page whose mark or header names UTF-16 is refused. Otherwise the header names the label,
or a meta element does, as steps 1, 3 and 4 of the prescan of HTML 13.2.3.2 read it. Cost: the
prescan reads no UTF-16 declaration and no XML encoding, so a UTF-16 page with no mark or header
reads as UTF-8. Cost: a meta value that names no encoding is taken, where HTML reads on to the
next meta. Verified by `suites/test_suggestions.nim`.

**The tool decodes two groups of labels.** It decodes the UTF-8 group and the windows-1252 group,
as the WHATWG Encoding Standard names them. A page cut at its cap drops the character that the
cut split, and never counts it as ill-formed. Verified by `suites/test_suggestions.nim`.

## Confidence and form

**Each suggestion has a confidence: how many of 100 searches for the text name that gismu.** The
Architect asked for a confidence on #1673. The prompt names that event, so a count of real searches
could prove a confidence wrong. Rejected: the chance that the gismu fits the text, since a gismu can
fit a text that nobody searches for by it.

**The prompt says that one search holds one to three words.** It tells the model that the
confidences of one answer stay below 300 together. Rejected: the chance of each tag alone, with no
such bound, which the model states about twice too high (Confidences and searches). Cost: one word
can name several gismu, as `queen` names `nobli`, `traji` and `turni`. So the true sum can pass 300.
The limit of three words is a choice of the project too, and no count of real searches stands behind
it.

The schema gives 23 whole percents: 1, 2, 3, 5, 7, and each step of 5 from 10 to 95. Most gismu of a
text stand in few searches, so the steps are finer there. Structured outputs of Claude refuse
`minimum` and `maximum`, and take an `enum` of numbers. They also keep the order of required
properties, so the model writes the gismu and the gloss before it judges them. Verified by reading
`https://platform.claude.com/docs/en/build-with-claude/structured-outputs/schema-rules` on
2026-12-24, and by 36 live answers of Sonnet 5.5 on 2027-01-01, which each read whole.

**The reader takes a whole percent from 1 to 99, and keeps the gismu without one otherwise.** A
server of `chat` can ignore the schema, and the page sends none, so either can give any value. A
fraction such as `0.8` counts as none, because it can mean 80% or less than 1%. The report then says
that the gismu has no confidence. The tool never sorts by the confidence, so the order of the answer
stands. Verified by `suites/test_suggestions.nim`.

Cost: a confidence is what the model states, and a model played the people who tested it
(Confidences and searches). Cost: an exchange replays only under the prompt and the schema that it
was recorded with, so each change of the prompt retires it.

**Suggestions and resources have one form for programs, a text of the NIF data format.**
`nif.nim` writes and reads it. `suggester --nif` prints suggestions, and `tagger tag <name> -` and
the served page read them. The index file holds resources, and `tagger --nif` prints them:

| NIF | Meaning |
|---|---|
| `(stidi "cukta" "book" 80)` | a suggestion: the gismu, its gloss, and its confidence in percent |
| `(stidi "cukta" "book")` | a suggestion with no confidence |
| `(dacti "notes/plan.md" (tcita "notci"))` | a resource: its name, then each tag |
| `(tcita "cukta" "book" 80)` | a tag as a tanru, and the gloss and confidence that it came with |
| `(tcita "cukta" "book")` | a tag that came with no confidence |
| `(tcita "cukta" 80)` | a tag of a file that was written before the index kept glosses |
| `(tcita "datni+vreji")` | a tag alone, as a person types one |

The writer leaves an empty gloss out, and the reader refuses one, so each tag has one spelling.
Cost: a `tagger` before 0.15.0 refuses a file that holds a gloss, and leaves it as it is. The header
names the same version still, since each older file reads as it did.

The rule of data allows Protocol Buffers or NIF between two programs (CONTRIBUTOR.md, Data). The
Lojban projects share their trees in NIF, and `ricyso'o` exports its reader. There, a node that CLL
gives no name takes a gismu as its tag, and `tsicrepu` writes its chances as whole percents. So this
form follows both.

Rejected: Protocol Buffers, whose Nim library does not compile to JavaScript. The page would then
need `protobufjs`, and a second reader beside the one in Nim. Verified by hand with `nim js` on Nim
2.4.4, 2026-12-24.

Cost: no schema checks a field of NIF, so laws of the suites hold the form. `suites/test_nif.nim`
writes random suggestions, and `suites/test_index.nim` random indexes. Each reads them back whole,
with each byte in a gloss or a name, and refuses each broken node at each place. Both run natively
and compiled to JavaScript. `toLiteral` of `ricyso'o` writes each literal.

**The plain output of `tagger` stays a line of name, tab and tags.** A shell splits it, and it holds
no gloss and no confidence. The flag `--nif` before the subcommand gives the whole resource.
Verified by `suites/test_commands.nim`, over each subcommand.

A subcommand that exits 0 prints a whole text of NIF, and any other exit prints none. So a program
behind a pipe reads an empty text there. `find` prints by rank, so its text is no index file, whose
names are in order. Verified by `suites/test_commands.nim`.

## Live replies

**Each figure of this section comes from the prompt that asked for no confidence.** So each one is
unmeasured for the present prompt and schema (Article VII.6). The next section gives what the
present ones do.

**One live reply of `claude` reads as its documented shape.** One request under `--record:`
reached the Messages API through the proxy of a cloud sandbox, and the service answered 200 with
`end_turn`. The tool kept 14 gismu for a text of 125 bytes, and `tagger tag` and `tagger find`
read them back. The replay of that exchange file, with no key and no network, gave the same 14
gismu. Verified by hand with `binaries/suggester` on 2026-11-26.

Cost: the request went to Opus 5.5 at effort `medium`. It took 56 input tokens, 12,977 tokens of
cache write and 288 output tokens. The list price of 2026-11-26 is $4 for each million input tokens,
and $20 for each million output tokens. A cache write of 5 minutes costs $5 for each million tokens.
So the request cost about $0.071 at that price.

**Sonnet 5.5 at effort `xhigh` keeps as many gismu of Opus 5.5 at `medium` as Opus keeps again.** It
costs about two thirds of the cost of Opus at `medium`. Sonnet at lower efforts keeps almost as
many, and gives more unrelated gismu. Haiku 5.5 keeps fewer, and at effort `low` only about half.

On 2026-11-26, a live grid sent the same 10 texts to each configuration, through
`binaries/suggester` built at `ed9fe6f`. The texts are these:

- a garden plan;
- a list of chores;
- a recipe;
- an email;
- a commit message;
- a news paragraph;
- a lojban sentence;
- a poem;
- a technical paragraph on TCP;
- the article of Wikipedia on Alice's Adventures in Wonderland, revision 1384221564.

The tool cuts that article at 64 KiB. Each request set `RICTADNI_MODEL` and `RICTADNI_EFFORT`, and
recorded its exchange into one directory for each sample:

```sh
binaries/suggester --record:<directory> - < <text>
binaries/suggester --record:<directory> "<url of the article>"
```

The tree keeps neither the texts nor the exchange files.

| Model, effort | Samples | Recall of 5 | Recall of 10 | Unrelated | Placeholder ends | Cost of 10 |
|---|---|---|---|---|---|---|
| Opus 5.5, `high` | 3 | 386 of 390 | 739 of 771 | 0 of 552 | 0 of 30 | $0.306 to $0.315 |
| Opus 5.5, `medium` | 3 | 249 of 260 | 467 of 514 | 0 of 446 | 4 of 30 | $0.270 to $0.284 |
| Opus 5.5, `low` | 1 | 128 of 130 | 242 of 257 | 0 of 152 | 2 of 10 | $0.276 |
| Sonnet 5.5, `max` | 3 | 337 of 390 | 629 of 771 | 0 of 477 | 0 of 30 | $0.736 to $0.863 |
| Sonnet 5.5, `xhigh` | 3 | 382 of 390 | 703 of 771 | 1 of 530 | 0 of 30 | $0.181 to $0.187 |
| Sonnet 5.5, `high` | 3 | 362 of 390 | 660 of 771 | 18 of 551 | 0 of 30 | $0.149 |
| Sonnet 5.5, `medium` | 3 | 366 of 390 | 656 of 771 | 12 of 527 | 0 of 30 | $0.146 |
| Sonnet 5.5, `low` | 3 | 357 of 390 | 633 of 771 | 12 of 506 | 0 of 30 | $0.143 to $0.145 |
| Haiku 5.5, `medium` | 1 | 100 of 130 | 156 of 257 | 18 of 132 | 0 of 10 | $0.009 |
| Haiku 5.5, `low` | 1 | 72 of 130 | 120 of 257 | 65 of 164 | 0 of 10 | $0.008 |

Each answer of Opus at `medium` that has no placeholder end and keeps 9 gismu or more is a
reference, 26 in all. Recall counts each of the first 5 or 10 gismu of a reference that a sample
also gives. Opus at `medium` reads only the references of its other samples. So its row shows how
well two runs of it agree, which is the most that another configuration can expect.

Recall of 5 for each sample falls in these ranges:

- Opus at `high`: 0.98 to 0.99.
- Opus at `medium`: 0.91 to 0.99.
- Sonnet at `max`: 0.85 to 0.88.
- Sonnet at `xhigh`: 0.97 to 0.98.
- Sonnet at `high`: 0.91 to 0.95.
- Sonnet at `medium`: 0.90 to 0.96.
- Sonnet at `low`: 0.90 to 0.93.

A gismu is related where another sample of Opus at `medium` gives it for the same text. So a
sample of Opus at `medium` is marked against its other samples alone. Of the rest, the delegate
marked a gismu unrelated where its keyword fits no thing of the text. An example is `sanli`, stand,
for the paragraph on TCP. The marks are the judgement of one reader on 2026-11-26. That reader
knew the configuration of each gismu, and the tree does not keep the list of marks.

**Sonnet at `max` keeps no gismu for the article.** In each of its 3 samples, the answer for the
article reached the limit of 16,000 output tokens, and the tool exits 1 with `max_tokens`. Over the
other 9 texts, its recall of 5 is 337 of 345, the same as Sonnet at `xhigh`. So its row of recall
counts no gismu for the article, and its cost holds the tokens of those 3 answers.

Sonnet at `high` gave three gismu with a placeholder gloss, such as `xasli`, glossed unused
placeholder. The reader marked each one unrelated.

A placeholder end is an answer whose last element does not have the form of a gismu or a lujvo,
such as `samtc` or `tevec`. Its gloss is `x` or `placeholder`, and the model ends the answer there.
These answers kept 1 to 9 gismu, where the other answers for the same text kept 9 to 26. Two
answers of Opus at `medium` for the article also end on `nolra`, glossed queen. It has the form of
a gismu, and the reader drops it as unlisted, so those answers count as references.

Each cost takes the list price of 2026-11-26 for each million tokens:

- Opus 5.5: $4 for input, $20 for output and $0.20 for a cache read.
- Sonnet 5.5: $2 for input, $10 for output and $0.10 for a cache read.
- Haiku 5.5: $0.10 for input and $0.50 for output. Its cache read is assumed at $0.01.
- A cache write of 5 minutes costs 1.25 times the input price.

Each cost assumes a cold cache. Most samples read the system text from the cache that an earlier
sample wrote. For those, the calculation counts one read as one write, so the figure is calculated
and not billed. The article makes 39% to 48% of the cost of a sample, except Sonnet at `max`,
where it makes 25% to 30%.

Three configurations spent thinking tokens over their 30 answers. Sonnet at `max` spent 191,572,
Sonnet at `xhigh` 10,240, and Opus at `high` 2,840. Each other configuration spent none. The time
of each answer is unmeasured.

A script outside the tree read the reports and the usage of the exchange files. It computed each
recall, each count and each cost by the rules above. Verified by hand with `binaries/suggester`
on 2026-11-26.

Opus at `low` and Haiku have one sample of each text, so their spread is unmeasured.

## Confidences and searches

**On average, a confidence lies within 4 points of the share of simulated searches that name its
gismu.** One answer of Sonnet 5.5 at `xhigh` states 17% on average, and 13% of the searches name
the gismu. Over three answers to one text, with each gismu at its mean, these are 14% and 15%. One
answer of Opus 5.5 at `high`, in the form of the tag page, states 13%, and 15% name it.

| Stated by Sonnet, mean of three answers | Gismu | Stated mean | Searches that name it |
|---|---:|---:|---:|
| 51 to 70% | 5 | 60% | 45% |
| 26 to 50% | 42 | 37% | 41% |
| 8 to 25% | 106 | 14% | 15% |
| 1 to 7% | 134 | 5% | 6% |

On 2027-01-01, a live run sent twelve texts through `binaries/suggester`, three times each. Ten are
short English texts, one is the tale of the shared samples, and one is the start of *The Time
Machine*. Opus answered each text once.

**A model plays the people who search.** Opus 5.5 at `low` read each text, and gave the search of
one to three words that a person types weeks later. It played 20 people alone, and 100 in groups of
20. Each measured share is the mean over the two kinds, except where a sentence names the groups.

- **A search names a gismu** where one of its words stands in a gloss that an answer gave it, or
  leads to that gismu alone. So `wind` names `brife`, glossed wind. A word that leads to a lujvo
  names none of its gismu here. To count those too raises the 15% to 16%.
- **A search finds a thing by gismu** where it meets the thing that holds each gismu of one answer,
  with no gloss. So `volcano` finds a thing with `spoja` and `cmana`. And `wind` finds no thing by
  `brife`, whose keyword is breeze.
- **Searches for another text name 0.3%,** so the words of a text make the match, and not common
  words.

Cost: no real person searched. One maker trained both models, the one that writes the gloss and the
one that plays the people. So they can share words that people would not use.

**The order of the confidences says more than their size.** In 2,827 pairs of gismu of one text,
more searches name one than the other, and it has the higher confidence in 72% of them. One
confidence lies 13.7 points from its share on average. The same number for each gismu, at best, lies
14.2 points away.

**The prompt asks for a count of searches, since that fits them better than the chance of each tag
alone.** The same twelve texts went out under both prompts, and a rule of four points stood on #1042
before. Its first two points count a gismu only where a word leads to it alone, with no gloss.

| Point | Chance of each tag alone | Count of searches | Bound |
|---|---:|---:|---|
| Mean distance, by the words that lead to the gismu | 26.5 points | 12.7 points | at most half |
| Pairs in the right order, by the same words | 69% | 67% | 5 points less |
| First five gismu of the old answers given again | 96% | 96% | 90% |
| Searches that find the thing | 55% | 58% | 3 points less |
| Mean distance, by the searches that name the gismu | 22.1 points | 13.7 points | none |
| Stated mean, and mean that searches name | 29%, 16% | 14%, 15% | none |

Cost: with the gloss counted, the distance falls to 62% of what it was, and not to half.

- **The sum of one answer passes 300 often.** The prompt asks for well below 300. Of 36 answers of
  Sonnet, 14 pass it, with a mean of 291 and at most 446. Of 12 of Opus, two do.
- **A gismu of a high confidence comes back.** Under the chance of each tag alone, over ten other
  texts, each gismu at 55% or more came back in both other answers. Of those at 25% or less, 61%
  did.
- **The form of the tag page reads whole.** Its reader took each of 42 answers of Opus 5.5 at
  `high`, with no system text and no schema, and dropped 1 of 792 elements. Each had a confidence.
- **Cost of both runs:** 109 answers of Sonnet, 42 of Opus and 550 requests that play people, for
  about $6.30 at list price. #1042 holds the texts, the two questions and the rules.

**By gismu alone, half to two thirds of the searches find the thing, and most others lead only to
gismu that the answer lacks.** The groups gave 2,200 searches, and each asks a thing with the gismu
of one answer.

| What the search does | Ten texts, chance of each tag | Twelve texts, count of searches |
|---|---:|---:|
| Finds the thing | 67% | 50% |
| Leads only to other gismu, as `app crash rotation` | 13% | 33% |
| Holds no word that leads to a gismu, as `kettle` | 14% | 9% |
| Fails by the form of a word alone, as `volcanoes` | 7% | 8% |

Counted after the fact, and the last row by a short list of endings. So each share is a lead and no
test.

**With the gloss of each tag, 88% of the searches of groups find the thing.** One build of `tagger`
with the gloss and one without it each wrote three indexes of the 22 texts, one for each round of
answers. Each was then asked each kept search of the groups, 6,600 in all, on 2027-01-01.

| Way | Finds the thing | Puts it first | Wrong things listed |
|---|---:|---:|---:|
| Gismu alone | 57.6% | 47.2% | 0.60 |
| The gloss too | 87.6% | 79.5% | 0.78 |
| The gloss only where the lists lead a word nowhere | 79.7% | 70.5% | 0.68 |
| The gloss, and the base forms of a word that finds nothing alone | 89.8% | 81.5% | 0.85 |
| The gloss, and the forms of a word that finds nothing | 90.5% | 82.3% | 0.86 |
| The gloss, and the forms of each word | 90.5% | 81.8% | 0.99 |

No search lost its thing. Of the 20 people alone for each text, 74% find it by gismu alone, 96% with
the gloss, and 97% with the forms. The tool itself counted each row but the third and the last. A
script outside the tree counted those two, and gives the others as the tool does. With the forms,
5.2% of the searches of groups find nothing at all, where 8.5% do without them (2027-01-02).

Cost: the lead came from these same searches, so they cannot test it. The same maker trained the
model that writes the gloss and the model that plays the people.

## Tag page

**One page serves two front ends, and tries each function of `tagger` and `suggester`.**
`pages/tagger.html` is the source, and the subcommand `page` inlines its script, the shared style
with its font faces and a worked example into `build/page/tagger.html`. The script is `app/page.nim`
with its parts `app/tagging.nim` and `app/browser.nim`, compiled to JavaScript. The page tags a
thing, reads each tag, finds things by a gismu, a lujvo or an English word, and asks for gismu. The
Architect ruled two front ends from one source on #1058, as D1 b.

**The menu offers the example texts that the Lojban projects share (#1605).** The Architect chose
five texts, so that together they cover what each project needs. Four stand in `ricysoho/samples`:
a short text on an idea, a longer one, a story and an article. The fifth is Alice, in the
translation by xorxes.

A sample comes in front as a thing of its name, with its text in the field. So the next ask is for
that text, and a tag kept goes to that thing. A query finds a sample by a part of its name, and the
query `sample` lists each one. The text that the person typed goes behind the act `restore`, as with
any other thing opened. Cost: its gismu go. A sample that holds a tag also stands in the list of
things, and a thing opened from there brings no text.

Git holds no copy of the translation of Alice, as D3 a on #819 ruled. So the subcommand
`translations` fetches it into `build/translations/`, and checks its digest against the pin of
`ricysoho`. A page built without it holds four samples, as the page that the runner builds does. The
build prints each work that the page holds, and names a file whose digest is not that of the pin.
Verified by `suites/test_page.nim`.

A sentence of Alice starts a line, and each verse keeps its own lines, as in the four other samples.
A sentence stays inside a line where it opens a quotation or a bracket, or where the verse has it
there. `toText` of the parser lays the text out so, for each page that shows it.

Verified by `suites/test_page.nim`, which counts the sentences that start a line and compares each
word with the reader of the parser. It skips where nobody fetched the text, as on the runner. The
look is verified by eye in Chromium at 390 and 1280 pixels, 2026-12-31.

`suggester` reads 64 KiB of a text, and Alice holds 152,640 characters. So it is the sample that the
page cuts, after 14,419 of its 33,174 words. Cost: a line for each sentence adds 3,082 characters to
one line for each paragraph, so 2% fewer words reach the model. Counted by hand on the page of
`739809e42`, 2026-12-31.

The fold of the menu names the article of the Lojban Wikipedia, its revision, its authors and its
licence, CC BY-SA 4.0. It says that the page leaves out headings and markup, as that licence asks.
For Alice, it names the translator and the address, and says that most of the punctuation is left
out.

Verified in Chromium by `browser/suite_page.nim`, which opens each sample from its chip, and two of
them by a query. It puts a work of its own in the page, since the runner fetches none.

**Each act answers a subcommand of `tagger` through `answer`.** So the page and the command line
answer alike, and the page holds no copy of a subcommand (II.9). `run` adds a line of text for each
thing, which the page never reads. At 200 things, those lines would be a third of the work of the
menu. `tag` and `untag` change the index, `find` and `show` list things, and `read` explains a word.

The page reads the data of each outcome: `index`, `printed` and `toExplanation`. It shows a report
of a subcommand as given, with each span between backticks as code. Where a word that the person
gave holds a backtick, the report shows as it is, since the spans then mean nothing.

The page has no standard input. So it gives `answer` none for a word that a person types, and `-` is
refused there as each other word that is no tag. Verified by `suites/test_commands.nim`, and in
Chromium by `browser/suite_page.nim`.

Verified in Chromium by `browser/suite_page.nim`. After each act, it compares the tags and the index
kept with what `run` gives for the same words. It compares each list of things, and each report, in
the same way.

**What stands beside the thing in front follows that thing.** The button of an open card names the
thing that it tags. A thing opened from the menu brings no text and no suggestion of the last one.
With them, `Keep all` would tag one thing by the text of another. Cost: a text pasted for the last
thing leaves the field, since the page keeps the text of no thing. The act `restore` brings it back.

An answer that comes after another thing came in front goes unread, and a refusal does too. So does
one for a text that a sample replaced. The person can ask for the new text at once. Cost: the person
paid for the answer that nobody saw.

A card can also show a report or a command. It closes once its text is no longer what the page
holds: after another ask, and after a change of the name or the tags. Rejected: a card that
writes itself again, since the text would change under a person who reads or copies it.

A name typed by hand clears neither, since a person can paste a text before its name. Verified in
Chromium by `browser/suite_page.nim`.

**A keyboard and a screen reader reach each function.** An act changes its button in place, so the
focus stays there. Where the button goes, as that of a removed tag, the next one takes the focus,
else the list does. A card or a menu that closes gives the focus back to what opened it. While the
menu is open, the page behind it is `inert`, so no key reaches it. The field of the menu names
the row chosen by `aria-activedescendant`.

A card that a person asks for from the menu takes the focus on its title. It stands far from the
button of the menu, so the key Tab reaches it late. A report that opens by itself takes no focus.
`Ctrl+Enter` asks for gismu, and does nothing else in the field that has the focus. It does nothing
while the menu is open. The button goes off before the first wait of an ask, so a key that a person
holds asks once.

Verified in Chromium by `browser/suite_page.nim`, which reads the focus and these attributes after
each act. No run with a screen reader checked this.

**Each word that the page shows stands in one table, as Article XIII asks (#1690).** `app/words.nim`
holds it by message and language, with English alone. A message that holds a value is a routine,
with a `case` over the language. The compiler refuses a missing cell, and the module refuses an
empty one at build. Verified by `suites/test_words.nim`, which also refuses a message that the page
never names.

`pages/tagger.html` holds no message. The mark `data-word` names the message of an element, and
`data-word-<attribute>` names that of an attribute. The build writes the words there, so the page
shows them before its script runs. The script writes only the messages that follow an act or hold a
value, as the status and the note on the models. Verified by `suites/test_page.nim`.

Rejected: a script that writes each word at load. Expected, and unmeasured: on a slow network, a
person then sees a page with no words.

The script names the language on the root element, since the host of the page writes that element.
Verified in Chromium by `browser/suite_page.nim`.

The line that names the last act holds one of four short messages and fades, as in the editor.
So no name of a thing makes it long. The tags and the card show what the act changed. Verified in
Chromium by `browser/suite_page.nim`.

**The reports of `tagger` and `suggester` stay outside that table (#1690).** They are messages of a
command line, which XIII.2 keeps out. The page shows each one as the command line prints it, and
marks it as English. Cost: in a second language, these reasons stay in English.

**The tagging part can move into the editor.** `app/tagging.nim` draws into the elements that its
host gives as `Hosts`, and wires their events itself. The host also gives the calls that keep and
read the index, give the card its place, and open and close its search. So the editor can take the
part over with elements of its own, as #1629 asks. Unverified: no other page imports the part yet.
Cost: the part keeps one global, since each handler of the browser reaches it.

**The index stays in the storage of the browser, as the text of an index file.** The page writes
`toNif` after each change, under the key `rictadni index`, and reads it with `readIndex` at load.
Where a browser refuses storage, the index lasts for one visit, and a warning under the tags says
so till a write holds again. Rejected: no storage, which loses each tag at each reload. Cost: one
viewer alone sees the index, in one browser.

Verified in Chromium by `browser/suite_page.nim`, with a storage that throws. There, the page also
shows an index that storage held before load, in the form before NIF. Storage holds the index as NIF
after each change.

**The tabs of one browser share the index.** A tab takes the index that another one wrote, by the
event `storage`, so it shows that one at once. Each act that can change a tag also looks at the
storage first, and goes on from what stands there. A page that the browser brings back by its button
Back heard no event, so it shows the tags of before until that act. Without both, each tab would
write its own copy over the tags of the other.

Verified in Chromium by `browser/suite_page.nim`, with a second page in a frame, and with a write
that gives no event. Verified by hand with two tabs, 2026-12-24.

**The page never writes over text of the storage that it cannot read.** Such text may be the index
of a later version. The same warning says so, and new tags then last for that visit. `tagger`
refuses such a file too, and leaves it as it is. The page reads the text before each act. Verified
in Chromium by `browser/suite_page.nim`, with an index of version 9.

**Each gismu suggested is a toggle, and none is a tag until a person keeps it.** The toggle shows
the gloss and the confidence of the gismu. A line under them says what the bar means, until the
first card opens. A click keeps the gismu as a tag of the thing in front, or drops it again, and
opens its card. `Keep all` keeps each one.

Each of these runs `tag <name> -`, so the tag keeps the gloss and the confidence of its suggestion.
The card of such a tag then says `suggested as “wind”, at 20%`. So a person sees why their word
found the thing. The button of the card keeps both too, and a word that a person types has
neither. Verified in Chromium by `browser/suite_page.nim`.

**The menu lists acts first, then samples, then things.** It shows each act that has something to
act on, each sample whose name holds the query, and each thing that the query finds. So a person
reaches an act however many things the index holds, and the editor puts its settings there too. The
first thing is chosen at the start, so `Enter` opens a thing. A query finds an act by its name, and
the menu then never says that it found nothing.

One act copies the command of `tagger` that tags the thing in front by its tags. `toCommand` quotes
the name and each tag that a POSIX shell would read otherwise, as it reads the apostrophe of
`selci'a`. Where the browser refuses the clipboard, a card shows the command selected. Cost: the
command holds words alone, so it carries no gloss and no confidence. The notice says so where a tag
has a gloss.

The other act shows the report of the last suggestion on a card. The card opens by itself where the
answer kept no gismu, since the report says why. Cost: where the answer kept some, a person opens
the menu to see which words dropped. Verified in Chromium by `browser/suite_page.nim`.

A fold of the menu names the keys, the models, the place of the tags and the source of the meanings.
The Logical Language Group asks that a derived work names it and its address (Word lists).

Before any ask, the page shows the worked example `alice` of `tools/examples.nim`, read by the same
reader as a live answer. Its text is the first paragraph of Alice in English. A lojban text shows
the model gismu to copy, where the model must choose the gismu of an English one by their meaning.
So the Architect ruled on #1605D6 that Alice counts among the shared texts in English too. Verified
by `suites/test_page.nim`, which finds no gismu in that paragraph, and some in each sample.

The page names each model and effort from the constants of the code, and its prose repeats none.

Verified by `suites/test_shown.nim`, with an answer that holds a cmavo, a repeat and a gloss with a
backtick. It also gives commands to a real POSIX shell, which gives each name and each tag back.
Verified in Chromium by `browser/suite_page.nim`, with the same kinds of element. It also checks the
example that the build put in the page, and each name of model and effort against its constant.
Verified by `suites/test_page.nim`, which fills the shell of the page and finds the text and answer
of `alice` in it.

## Lines, settings and keys of the tag page

**Menu, line and key each name an act of one table (#1935).** `app/settings.nim` holds a row for
each setting and each act, and `tailor` derives the reader of lines and of the file from it. So each
way of input reaches each act by one name, and `perform` of `app/page.nim` does it. `suggester`
reads the same table, so one file serves both programs.

- **The field of the menu takes a line,** as `tag cukta` or `effort high`. A row says what the line
  does before `Enter` runs it. Rejected: a second field for lines, since a person would have to know
  which of the two to use.
- **A line opens with the name of an act or a setting.** Every other word stays a query, `on` and
  `high` among them. One name alone, as `port`, gives its rows and stays a query too.
- Cost: a query of two words that opens with a name of an act, as `read book`, needs `find` before
  it. The line `find read book` gives the things that these words find, and offers no act.
- **The name of a setting alone gives the value that stands first.** So `Enter` at once changes
  nothing, where another order could raise what a run costs.
- **The words of a line keep each mark that stands against them,** as the brackets of `(draft)
  notes`. Cost: one pair of quotes around all the words goes, straight or curved. A second pair, or
  a word beside the pair, keeps both marks.
- **The row of a typed line says what its setting does.** The row of the list says what its click
  changes now, as *Wrap text beside card*. The key of a setting works over the open menu, and that
  row follows it.
- **Rejected: the near misses of `tailor` for a typed line.** It offers an act for a word that is
  one letter off, and a query of the menu would often be one.

Verified by `suites/test_lines.nim`, over each act and each value, and in Chromium by
`browser/suite_page.nim`, which types each act that takes words.

**The settings and the keys of the page stand in one text, which is their source.** The page opens
from it, and each change by menu, line, key or panel rewrites one value in it. So the comments of a
person stay. A card shows the text, and each letter that a person types there counts at once. The
storage keeps it under the key `rictadni settings`, and the tabs of one browser share it.

- **A line that nobody can read loses itself alone,** and the card names it. A person corrects it
  there, where a run of `suggester` stops instead, since it can cost money.
- **A person gives any key to any act there, or takes it away.** That meets criterion 2.1.4 of WCAG
  2.2 for a key of one letter. The page names the keys of that text on its buttons and in its list.
- **A key goes by what it types,** and by its place where that is no letter, digit or sign of the
  list. So `/` opens the menu on each keyboard, and `Ctrl+K` works on a Russian one. Cost: `tailor`
  and `curator/teacher` go by the place alone, so one name can be two keys on a French keyboard.
- **No text locks a person by keyboard out of the page.** `Escape` closes what stands on top before
  its act counts. `Enter` and `Space` work the control that has the focus, and `Tab` moves the
  focus, whatever the text says.
- **The card names each line and key that does nothing,** in the order of the text. Such a key has a
  name that the page does not know, calls nothing here, or gives a value that its setting refuses.
  A key of the walk that a field keeps for itself does nothing either (Few keys on the tag page).
  Cost: a key that names a sample or a word is read only once a person presses it.
- **The text goes out as a file, and comes in again.** A file, the first text, or the text of
  another tab can take the place of what a person wrote. Each text so replaced comes back by one
  button, which goes round all of them. Cost: the page forgets them at its end.
- **Each change looks at the storage first, as a change of tags does.** A tab that the browser
  brings back by its button Back heard nothing of the other tabs. A change of one value then goes
  into their text. Where a person types, their text goes behind that button.
- **A browser that refuses to keep the text leaves it in force for the visit.** The card says so,
  and so does the page at each change.
- Cost: the page does nothing with the four settings of `suggester`. It keeps them, and says so.
- Cost: undo takes back tags alone. A setting comes back by its opposite, or by the button of the
  card that goes round the texts of before.

Verified by `suites/test_settings.nim` and `suites/test_chords.nim`, and in Chromium by
`browser/suite_page.nim`. There a person types the text, saves it, opens a file and presses the keys
that it gives. It also replaces the text twice, has the storage refuse it, and answers for the host
that saves the file. A second page in a frame changes the text too.

## Voice of the tag page

**A person reaches each act and each button by voice alone (#1935D4).** A button in the bar, or
`Alt+L`, starts to hear, and the same press stops. So a voice needs one press of a hand. Another
button stands beside the heard words, over the menu too, where a finger reaches no bar.

- **A line that a person says does what the same line of the menu does.** So voice has no list of
  acts of its own. A line that names nothing stands in the menu as a query, and `take two` opens the
  second thing that it finds.
- **The words of a button press it,** and so does the gloss of a gismu suggested. That meets what
  criterion 2.5.3 of WCAG 2.2 asks a label for. The part of the page that stands on top goes first.
  Where the words open the names of several buttons, the page asks which one. `take two` answers it,
  since the word that parts two names can be Lojban.
- **A name can follow a word that opens, as in `open the menu`.** A thing of that name goes first.
  `please` and an article count in no name. Speech writes `notes text` for `notes/text.md` in its
  own way, so `open` takes the thing whose words are those. Cost: a voice makes no new thing that
  has the name of a button.
- **Few words name no act, and work the page:** `next`, `previous`, `take`, `keep it`, `drop it`,
  `close` and `stop`. `app/hearing.nim` holds them, and reads each way that speech writes a number,
  as `take to`. A word that a person says by chance, as `okay`, acts only where the menu is open.
  Cost: a gloss that they say by chance tags the thing, and `undo` takes that back.
- **A place counts in the question, else in the menu, the open card or the gismu suggested.** An
  open card stands for itself alone, so a place past its meanings tags nothing behind it. The page
  says where nothing stands at a place. Cost: a person says `close` between two gismu suggested.
- **`write` puts words into the text, and each later line too, until `done`.** Few other words act
  meanwhile: `finish` ends it too, `scratch that` takes the last line back, and `stop` ends the
  hearing. So a text can hold `close`. Each of them counts only alone, so `two three done` is text.
- **Silence ends nothing that the person began.** Chromium ends a session by itself after some
  seconds of it, so the page starts the next one. It stops after 20 silent ones in a row, and says
  so. That is some 3 minutes, by a length of 8 s for each (recalled). A page out of sight hears
  nobody.
- **The host of a page starts a session by a press alone.** So the page stops as the host does, and
  says so.
- **`clear` empties the text, and `restore` brings it back.** So a word that speech heard wrong
  loses nothing. A sample that takes the place of a text leaves it behind the same act. `restore`
  goes round all such texts, as the button of the settings does (`app/asides.nim`).
- **The page shows what it heard, over the menu and the card.** A guess shows while it comes, and
  acts only once it is whole. The hint on what to say goes once the page heard something, since it
  covers buttons of a phone.

**The voice comes from the host of the page, or else from the browser** (`app/voice_page.nim`, a
copy from `curator/teacher`). Where neither hears, the page shows no button, and no act `listen`.

- **Cost:** a browser can send the sound to a server of its maker, and the page cannot tell. The
  menu says so, under *Keys and sources*.
- **Cost:** neither one hears Lojban, so a gismu goes by its English, as `tag book`, then `take
  one`. `contributor/bangu/tsicrepu` hears Lojban syllables, and its voice can come later.
- **Cost:** a voice opens no file, which is the exception of #1935D4. A browser lists files only
  after a press, so the page moves the focus to that button and asks for `Enter`. A link waits for
  `Enter` too, since a voice that left the page could not come back.

Verified by `suites/test_hearing.nim` and `suites/test_asides.nim`, and in Chromium by
`browser/suite_page.nim`. There a stand-in hears for the browser in one mode, for the host in
another, and for neither in the rest. It gives its last words after the press that stops, and ends
by itself, as a real one can.

Verified by hand, 2027-01-01, with six breaks at once, and each failed a check of its own. The
first two are a button that never shows that the page hears, and a place that reaches no gismu. The
next two are a link and a fold that no voice names. The last two are an end and a refusal of the
host that the page drops. Unverified: a real microphone, the real host, and what real speech makes
of these words.

## Few keys on the tag page

**Three keys alone reach each control, each row and each letter (#1935D4).** A person gives them in
the settings, as `(key "F2" (next))`, to the words `next`, `take` and `leave` of `tailor`. A fourth
key can say `previous`. The first file holds none of them, since such a person has to choose which.
Cost: somebody has to write them there first, with a whole keyboard.

- **`next` gives the focus to the next control, in the order of Tab, and `take` presses it.** So
  each control that the page gets later is in the walk at once, and the walk has no list. Rejected:
  a walk over the acts of the table alone, since the buttons of a card stand in no table.
- **The walk keeps its place where an act takes the control away.** That is the `×` of a tag, a
  button that goes off, or a menu that opens a card. The browser then gives the focus to a title, a
  list or the page itself. The next step goes to the first control after that place, as Tab does.
- **No text takes the keys of the walk away while the page stands open.** The first text holds none,
  and nor can a file or a text of another tab. So the last keys stay for each word that the new text
  gives none, and the card says so. Else *Start over* would leave such a person no way back. Cost:
  the keys are gone as the page opens again, and a text that gives the same key to another act wins.
- **The rows of the open menu come after its field,** and a menu that the walk opens chooses no row.
  So `take` at once opens letters that narrow the list, and `next` goes to the first act. With a row
  chosen, as for an arrow key, a person would pass each thing of the index before the field. The
  step goes to a row by number, and asks the browser of the controls alone.
- **`take` in a field opens letters, which are buttons too.** So the same step and the same `take`
  work them, and so does a tool of the system that steps over controls (`app/board_page.nim`). The
  letters stand in twelve groups, and a person takes the group first.
- **A name that completes the text comes before the letters,** once five or fewer are left. The
  field of tags offers gismu, and the field of the thing offers names of the index. At most five
  gismu share four letters, from `broda` to `brodu`. So four letters always lead to names, and three
  do for most of them.
- **`leave` goes back from the letters to their group, then closes what stands on top,** as
  `Escape` does. *Take back* keeps its place, so a wrong letter costs few presses.
- **A key that a field keeps for itself can take no step,** and the card of the settings says so.
  Else the walk would end in the first field.
- **A report that opens by itself waits in the menu while a person writes on the card,** whoever
  writes. Else the field would go under their hands.
- **Cost:** letters go to the end of a text, and come back from there. A person changes the middle
  of a text by a keyboard or a voice.
- **Cost:** with the setting `lines behind`, a control can stand under the card as the walk reaches
  it, as with Tab. `leave` closes the card, and the walk stays on that control.
- **Cost:** the board holds the letters of ASCII alone, as that of `tailor` does. It also holds `"`,
  which each key in the settings needs.

To tag a thing with `cukta` takes 27 presses from the top of the page, 4 of them to the field. A
step takes 0.8 ms at most on the page, and 3.2 ms in a menu of 10,007 rows. A letter of a name takes
4.6 ms at most beside 10,000 names. Each one is the slowest of 15 steps or 8 letters, of two runs.

In a text of 168,012 letters, one letter more or less takes 36 ms at most, and 23 ms in the middle
of 10. The browser alone takes 16 ms of that, in the middle, for the same change of the text. All
were taken in headless Chromium on a Linux machine of four cores, 2027-01-01.

**A screen reader hears which field the board writes into, and its text, as the board opens.** After
each letter it hears the last word. The groups of capitals, digits and marks have names in words. A
capital sounds as a small letter does, and a mark can stay silent. Unverified: a real screen reader,
and what it says of one mark alone.

**Eyes, swipes and one button have no code here.** Each control is a native one, so a tool of the
system that steps or rests on controls can press it, and the letters too. Nobody tried one.

Verified by `suites/test_boards.nim`, and in Chromium by `browser/suite_page.nim`. There three keys
go once round the page and compare each stop with each control that a person can use. They tag a
thing, write two lines, open the menu, run a line of it, and name a thing of the index. After each
act that takes its own control away, one step is compared with the next control of the page.
Verified by hand, 2027-01-01: each of 19 breaks of the walk and of the board fails a check.

## Undo on the tag page

**A person takes each change of tags back, and does it again, for the thing in front.** `Ctrl+Z`
does the first, and `Ctrl+Shift+Z` or `Ctrl+Y` the second, as in `curator/teacher` and `rictaigau`.
The menu offers each step where there is one, so a finger and a screen reader reach both. `Keep all`
is one change. A tag that comes back has its old place, its old gloss and its old confidence.

- **Each thing has changes of its own,** as each file of an editor has. So a person sees what a step
  changes, and the text that they wrote for that thing stays. Rejected: one order over all things. A
  step could then change a thing that stands nowhere on the page.
- **`app/changes.nim` holds a thing before and after each change,** and no copy of the index. So a
  step costs less than the act that it takes back. Rejected: the undo of `tailor`, which keeps a
  copy of the whole state for each step. At 10,000 things, 200 steps would hold two million things.
- **A change that another tab made to a thing drops the changes held of that thing.** A step would
  else write over what the person did in the other tab. Each step looks at the storage first, as a
  tag does, so that holds too where this tab heard no event.
- **The browser keeps its own undo in the text area, and in a field that holds text.** The field of
  tags is empty after each tag, so `Ctrl+Z` there takes the tag back. A key that stays down takes
  one step, so it never goes on from the letters of a field to the tags.
- **Everywhere else the browser never gets the key,** also where no change is left to take back.
  Chromium would go on to the letters of the field that a person typed in last. That can be the
  name, and then another thing comes in front. Verified by hand with real keys, 2027-01-01.
- Cost: in an emptied field of tags, no key brings the letters back. `Ctrl+Y` can do a tag again
  there, where the browser just took letters back.
- **The focus stays where it was among the tags,** on the word of a tag or on its `×`. Enter reads a
  tag on the first and removes it on the second. Where that tag goes, its neighbour takes the focus.
- **A screen reader hears which tags the thing has after a step,** since the line of the notice
  shows one word. Rejected: the tags in the line itself, since eleven of them are wider than a
  phone.
- **The menu lists both steps after the acts that change nothing.** Enter does the first row that a
  query finds, so a query such as `last` then changes no tag.
- Cost: the changes go once the page closes or loads again. The page of `suggester --serve` loads
  again at each ask. At most 200 changes wait, a number chosen by hand.
- **The text of the settings gives the keys,** as `(key "Ctrl+Z" (undo))`. `tailor` reads `undo` and
  `redo` in a line and in a file by itself, so the table of acts names neither one.

At 10,000 things, an undo takes 27 ms and a tag 47 ms, as the middle one of 60. The slowest undo
took 44 ms, and the slowest tag 84 ms, the worse of two runs. A tag took the same time before undo
came. Measured by hand in Chromium 158, on a Linux machine of four cores, 2027-01-01, from the key
to the new layout.

Verified by `suites/test_changes.nim`, over 200 random walks of 40 acts, against each state kept
whole. Verified in Chromium by `browser/suite_page.nim`, by key and from the menu, with a second tab
that changes the same thing. Verified by hand, 2027-01-01: six breaks each fail there:

- a step that writes over another tab, and a change with a confidence that no step takes back;
- a step taken from a field that holds text, and a key there that the browser never gets;
- a focus that is lost, and a focus that always goes to the first tag.

## Sidebar of the tag page

**A card stands in a sidebar that comes out at the right edge, and hides once the card closes
(#1920).** The Architect asked for one such sidebar on each Lojban page. `ricysoho/style` holds its
look and `ricysoho/sidebar` its routines, so this page repeats neither. While no card is open, the
text takes the whole width of the window.

- **The sidebar shows with the act, and the text wraps beside it one frame later.** The wrap of a
  long text is the slow part, so the person reads the card first.
- **The gismu that a person pressed keeps its height in the window.** A text that wraps grows over
  it, and so do its tags once they fill a row more. So the page scrolls by as much.
- **A page with no room to scroll gets what it lacks at its foot.** The shared sidebar gives that
  for its own change. The tags change before the card opens, so `holdAt` of `app/browser.nim` gives
  it there. Without that room, a gismu moves down by two lines at 1280 pixels, and *Suggest gismu*
  comes under the finger. A second click then asks the model, which costs money.
- **Where what opened the card is not in view, the first thing under the bar stays.** That is a card
  from the menu, and a card that closes once the person read on. `placeRead` of `app/page.nim` finds
  it.
- **Nothing that the page holds goes behind the bar.** The bar of a phone takes a second row beside
  the sidebar. So a gismu that it would cover goes down, to 28 pixels under it (#1920D4).
- **A press gives a button the focus in each browser.** Safari gives it none, which is recalled and
  not tested there. The card then knows what opened it, and gives the focus back to it.
- **Where the thing has no name, the line that asks for it comes into view instead.** The press then
  keeps no tag. The sidebar holds that line in place of the gismu, or the line would leave the
  window as the text wraps.
- **Where the page scrolls to something, it keeps the height of the bar and 28 pixels more.** The
  sidebar measures the bar, whose rows grow beside a card and with a long notice. `measureBar` of
  `app/page.nim` starts that with the first paint, since a notice can come before any card. In a low
  window, the room is at most 45% of the height.
- **The setting `lines` says what the text does: `wrap` beside the card, or run on `behind` it.**
  `Alt+W` changes it, as in the editor, and so do the menu, a typed line and the file. What the
  person reads stays where it stands then too. Cost: behind the card, the end of a line is out of
  view until the card closes.
- **A command, a report and the settings take up to 400 pixels of a small window.** A phone gives
  the sidebar 196 pixels, which hold some 20 letters of such a text on a line. The page behind stays
  as it is beside a narrower one, so nothing moves.
- **The line that says what a click on a gismu does goes with the first card,** as in the editor.
  It stands under the gismu, where that of the editor sticks to the foot of the window. There it
  would cover two gismu on a phone.
- `fitSide` of `ricysoho/sidebar` keeps the card over the keyboard of a phone. Cost: inside
  `claude.ai` no page hears of a keyboard, so that routine guesses where it stands.

What the sidebar costs a person:

- A gismu whose row breaks moves sideways, by up to 751 pixels at 1280. A second press at the old
  place then finds the sidebar or a gap. That held for 4 of 11 gismu there, and for 6 at 390.
- The top of the page can go behind the bar as the page scrolls, and the name of the thing with it.
  The button of the card still names that thing.
- At its top, a page wider than a phone cannot scroll up. So a gismu moves up there by 38 pixels,
  where a tag dropped empties a row: 5 of 38 presses at 768 and at 1280. On a phone, the bar that
  grows gives the room.
- Where the thing has no name, a gismu leaves the finger, by up to 389 pixels at 390 and 158 at
  1280. After 2 of 6 presses at 390, *Suggest gismu* stood under the finger. Held in its place, the
  gismu would take the line that asks for the name out of view.
- In a window of at most 400 pixels, a command or a report covers the whole page. A person closes it
  to reach anything else.
- With a text of 64 KiB at 390 pixels, the card shows in 18 ms in one run, and in 26 ms in the
  other. Before the sidebar, it took 19 ms in both. The frame after it took 28 ms and 12 ms, against
  15 ms. The slowest of all was 32 ms.
- In a window of 1280 pixels, and with a short text, no frame is longer. Each figure is the middle
  of 60, from the click. Measured by hand in Chromium 158 on a Linux machine of four cores,
  2027-01-01.

Verified in Chromium by `browser/suite_page.nim`, in windows of 1280 and 390 pixels. It presses
gismu that have no focus, at the top and at the foot of the page. It opens a card from the menu, and
closes one whose opener is gone. It reads the places of the sidebar, of the text and of the gismu in
both values of the setting. It also goes back to each control beside the sidebar, and plays a
keyboard that covers part of the window. At the foot of the page, it presses a gismu whose tag fills
a row more.

Verified by hand, 2027-01-01 and 2027-01-02: eleven breaks each fail there:

- no room to scroll, and no hold of the gismu while its tags change or while the text wraps;
- a line that asks for a name and leaves the window, and a bar that nobody measures before a card;
- a routine for the keyboard that nobody calls;
- a report as narrow as a card, a gismu that breaks in two, and a first line that stays;
- a setting that changes nothing until the next card, and one whose two values do the opposite.

Verified by hand, 2027-01-02, with a real pointer in Chromium 158. Each of 282 presses of a gismu
left it where it stood, or right under the bar that grew over that place. They ran at five sizes of
the window and at three places of the page. Each of 44 presses that dropped a tag at the top of a
phone left it there too.

Unverified: a real phone with a real keyboard.

## Fields of the tag page

**Each field says what is wrong with it in one form, under that field.** A line in red stands under
it, a red line underlines it, and it carries `aria-invalid`. The three fields of the front are the
name, the tags and the text. The field names its line by `aria-errormessage`, for a person who comes
back to it.

The line speaks of what the field holds, so it goes once the person changes that. It comes into
view, since the act that fails can stand far under the field. The status beside the button tells of
asks alone.

A field with no text posts nothing, with the runtime and without it. Cost: a person who corrects one
of several refused words loses the reasons at the first key. The card keeps the first one.

Rejected, each tried on the page in a window of a phone:

- **All reasons in one place, over the fields.** Each then needs the name of its field, and a person
  reads one place and corrects another.
- **The reason inside the field, in place of its hint.** It runs into the words that the person
  typed, so it serves an empty field alone.

The field of the menu stays apart. There, each word says how it reads, right or wrong, in the list
that `find` reports (II.10). Verified in Chromium by `browser/suite_page.nim`, which reads the form
of each field alone, and of all three at once.

**Each field of words takes 500 characters.** The time to read one word grows with the square of
its length. One word took 119 ms at 500 letters, and 1,188 ms at 2,000. Measured by hand in Chromium
158, on a Linux machine of four cores, 2026-12-24. Cost: the browser cuts a longer paste, and gives
no notice.

**An empty field shows its hint as text over it, and its placeholder is one space.** An attribute
has the language of its element, and a placeholder never wraps. Cost: the style reads that space to
show the hint, so without it the hint never shows. Verified in Chromium by `browser/suite_page.nim`.

## Style of the tag page

**The page takes the style that every Lojban page here shares (#1765).** The Architect asked for the
style of the Lojban editor on every page of these projects. A page that is not the editor tests the
work of its project alone, and is as light as it can be. So the front holds the thing, its tags, its
text and the gismu suggested. Each other act stands in one menu, behind `/`, `Ctrl+K` and a button
of the bar. Verified in Chromium by `browser/suite_page.nim`, which names each control of the front.

The style is `ricysoho/style`, one file for every Lojban page, as the Architect ruled on #1605D4.
The build puts it into the page whole, before the rules of the page itself. So a rule of the page
wins where both set one property. Verified by `suites/test_page.nim`, which also refuses a rule of
the page that repeats a shared one. Cost: a change of the shared style reaches this page only when
the lock moves.

The second part of that style holds the sidebar and its card (Sidebar of the tag page). This page
changes little of the card: the colour of a Lojban title, and the wrap and the width of a command or
a report. The first column of its table holds gismu, so they have the look of each other gismu, and
none breaks in two. Verified in Chromium by `browser/suite_page.nim`.

Cost: the shared style ships six font faces. Noto Serif 400 sets one line of the card alone here,
and takes 985,241 bytes of the page. With it, the first paint in Chromium 158 took 120 ms and
124 ms, against 76 ms and 72 ms without it. Each figure is the middle of 11 loads from a local
file, on a Linux machine of four cores, 2026-12-25. Rejected: a build that leaves the face out,
since the page would then differ from the editor in that line.

**The page loads each font face once the browser has painted it.** The browser loads a face only
once text is drawn with it, and Noto Serif 400 draws nothing before the first card. So the first tag
after a load would wait for that face. Its frame then comes 22 ms and 20 ms after the script,
against 5 ms with the face there. Each is the middle of 10 loads in Chromium 158 on the same
machine, 2026-12-31, with the two pages in turn.

The first paint stays as it was: 124 ms on both pages, then 136 ms with the load and 140 ms without
it. Each is the middle of 11 loads. Cost: the page also loads Commit Mono 700, which the card, the
menu and the panel of times draw nothing with. Rejected: a list of the faces that acts need, since
it would repeat what the style says. Verified in Chromium by `browser/suite_page.nim`, which looks
before the first act.

A gismu suggested stands as a word of the editor does: the word, a bar of its colour, and a small
label under both. The bar is filled as far as the confidence goes. Verified in Chromium by
`browser/suite_page.nim`.

Verified by hand in Chromium 158 of Playwright, 2026-12-25, over the computed style of each element.
The page at `8e13199e` has the look of the page at `22048213`, which copied the style of the editor.
The states are the load, a card, the menu, a query, the fold of
the menu, a refused word and the panel of times. Each was read at 1280 by 800 px in light and dark,
and at 390 by 844 px. The line of the card in Noto Serif 400 differs, and so do the gaps, the bold
figures and the space under the panel.

**These differences to the editor stay, each for its reason (#1765).**

- The page shows English alone. It tests the tagger, and a second language adds each message of the
  table, in words that a skilled reader must check (XIII.10).
- In a field, `/` types itself, since the name of a thing is often a path. In the editor, it opens
  the menu there too.
- The bar stays while a person types, since a text here is mostly pasted.
- Before any act, the page shows an English paragraph with a worked answer, where the editor shows a
  lojban text (Tag page).
- The name of a sample wraps in its chip. The shared style cuts it at the end of the row, and gives
  no sign that it did.
- The name shows a line under it, and each field marks its focus with one. The name is never empty
  at load, so without that line nothing says that it is a field.
- The text scrolls past ten lines, so the gismu under it stay in view. A browser that cannot size a
  field by its content shows the text at that height, and a person drags it. Verified by hand in
  Chromium with that rule cut, 2026-12-25. No other browser ran the page.

## Profile of the tag page

**A panel of the page shows what each act costs, since the page exists to test this project
(#1765).** The menu and `Alt+P` show it and hide it, and Escape hides it once no card is open. It
holds the last act of each kind, from its event to the frame that shows it. An ask starts once the
runtime is there, and an answer once it arrives. The panel splits each time in four parts:

| Part | What took the time |
| --- | --- |
| `tagger` | the code that `tagger` and `suggester` run too, the spelling of the index among it |
| `storage` | the write of the index, and the look at the text there |
| `drawing` | the rest of the script of the page |
| `browser` | style, layout, paint and the wait for a frame |

The wait for Claude stands in a row of its own, as a time with no bar. The page does no work in it,
and a bar of seconds would leave the others too short to see. Each bar also names its parts in
words, for a person who cannot tell its colours.

Cost: where two acts overlap, the whole time of each one is true, and its parts are not. The act
that waits shows the work of the other one as time of the browser.

**The panel stands where the editor has it, and moves beside the sidebar while a card is open.** The
page scrolls further while the panel is open, so a person reaches each control. Cost: in a window of
at most 760 pixels, the sidebar covers the panel, so a person closes the card to read the times.

**`Try sizes` shows how each work grows.** It runs the routines of the acts three times at each
size. A cell shows the slowest run, and the middle one under it (VII.13). The index holds 10, 100,
1,000 and 10,000 things, and the text 1, 4, 16 and 64 KiB.

The trial draws into elements outside the window. It gives the page back between two runs, so a
person goes on meanwhile, and it stops once the panel is hidden. The whole trial takes about 6 s,
and 7.1 s at most over 15 loads.

Three runs are the fewest whose middle one is neither the slowest nor the fastest. Two other forms
of the cell were tried on the page. Both times side by side wrap in the panel, which is 320 px wide.
A row of its own for the middle time makes the table longer, and it parts the two times.

The rows of acts show the last act of each kind alone, since its parts say what took the time. Cost:
a slow act goes from the panel once another one of its kind follows.

These are the figures of the panel at `896f47bc`, in ms, over 15 loads. A cell gives the slowest of
all 45 runs, then the median of the middle ones. Measured by hand in Chromium 158 on a Linux machine
of four cores, 2027-01-01:

| Work | 10 things | 100 | 1,000 | 10,000 |
| --- | ---: | ---: | ---: | ---: |
| read the index at load | 3.4, 0.7 | 5.8, 3.5 | 32, 28 | 313, 271 |
| tag a thing | 4.0, 1.6 | 2.5, 2.2 | 16, 13 | 152, 117 |
| open the menu, which lists each thing | 1.2, 0.7 | 3.4, 3.1 | 28, 25 | 315, 278 |
| find by one gismu | 2.4, 0.7 | 1.2, 0.9 | 3.2, 0.9 | 17, 8.3 |

| Work | 1 KiB | 4 KiB | 16 KiB | 64 KiB |
| --- | ---: | ---: | ---: | ---: |
| write the prompt | 1.3, 0.3 | 0.8, 0.3 | 2.5, 0.7 | 5.8, 2.6 |
| read the answer and draw it | 2.8, 1.9 | 2.5, 1.7 | 2.5, 1.8 | 3.1, 2.6 |

So the index sets the cost of the page, and the text sets almost none. Up to 1,000 things, each run
took 32 ms or less. At 10,000 things, the menu and the load each took up to 0.3 s. The page lists
each thing all the same, because a person who tests the tagger holds far fewer. Expected, and no
count of real use shows it.

**The gloss of each tag adds about a quarter to a tag, and a sixth to the load.** The page at
`7f102d43`, whose trial holds no gloss, took turns with this one over the same 15 loads. At 1,000
things, the middle tag took 9.9 ms there and 12.6 ms here, and the load 24.6 ms and 28.0 ms. At
10,000 things, a tag took 90 ms and 117 ms, and a search 6.9 ms and 8.3 ms.

**A subcommand gives back an index only where it changed one.** So an outcome holds the index as an
option, and no caller can write an index that no subcommand changed. JavaScript copies the whole
index at each binding. With a copy in each subcommand, a find of one thing among 10,000 takes 66 ms
in the panel, against 11 ms. Each is the median over 12 loads, 2026-12-31, and the two pages differ
in that copy alone.

The table sets this page, here, beside that of `d4de0b70`, there, which took turns with it. That one
copies the index in each subcommand, folds each tag found, and writes the lines of the command line.
The words are those that `tools/guard.nim` of `tallier` counts at `5f677697`, in the middle one of
11 calls over 200 things:

| Work | 1,000 things there | here | 10,000 there | here | Words there | here |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| tag a thing | 24, 19 | 18, 15 | 224, 175 | 188, 145 | 3,034,543 | 2,501,196 |
| open the menu | 83, 60 | 56, 37 | 762, 632 | 518, 380 | 5,191,047 | 2,242,657 |
| find by one gismu | 26, 12 | 3.6, 1.5 | 152, 123 | 31, 12 | 9,985,620 | 2,808,817 |

In the words, each of the 200 things holds the gismu that the query seeks, so the page draws each
one. In the times, one thing holds it. Rejected: an index that a subcommand changes in place, which
would copy none. A subcommand would then be no function of its arguments, and a refused one could
leave half a change.

The speed of the load comes from the flat list that the parser reads NIF into. The page of
`730fcb63`, with its pin at `288213ec`, reads a tree of nodes. There, the load of 10,000 things took
880 ms (810 to 1,089), against 495 ms (413 to 573) at `1e7ca673`. Each is the median of 15 loads,
with the two pages in turn, 2026-12-27.

The pin moves `tallier` too, which takes these figures. Without it, under node, the read of 5,000
things took 255 ms and 256 ms with the tree. With the flat list, it took 129 ms and 136 ms.

Each other work took as long on both pages, within its spread, but for the prompt of 1 KiB. That one
takes about 0.4 ms or about 1.2 ms. A page of 2026-12-25 gives either one, and that of `1e7ca673`
gives the larger one, for no known cause. That page of 2026-12-25 took 1.4 to 1.6 times as long two
days later. So compare only pages that took turns.

**The trial writes nothing to the storage of the browser.** An index of 10,000 things takes
1,465,033 characters there, more than a quarter of the room that Chromium gives. A trial that held
it could leave a tag of the person unsaved. So the trial works on text in memory. Cost: it leaves
the write itself out. With no gloss, 1,075,030 characters took 2.2 ms, as the median of 15 writes,
by hand on another machine, 2026-12-25.

**The storage is read as an index only where its text is new to the page.** The page must not write
over text that it cannot read, so each write looks at the text there first. A text that the page
read or wrote last needs no second read.

These are the times of one tag typed, in ms, from its key to the frame that shows it. The page of
`f60cc3f3` took turns with a build of it that reads the index before each write:

| Things | Page | Slowest | Median |
| ---: | --- | ---: | ---: |
| 1,000 | as it is | 48 | 21 |
| 1,000 | reads each time | 98 | 52 |
| 10,000 | as it is | 229 | 146 |
| 10,000 | reads each time | 565 | 474 |

Each comes from three sets of 15 tags: the slowest of all, and the middle one of the three medians.
Measured by hand in Chromium 158 on the same machine, 2026-12-28.

**An arrow key in the menu changes two rows, and reads the count of rows from the last one.** It
marks the row chosen before as not, and the next one as chosen. The list gives each row its id once,
so no key walks the rows, in the script or inside the browser. These are the times of an arrow key
in ms, from its event to the new layout:

| Things | A walk over each row | A count by selector | The last row |
| ---: | ---: | ---: | ---: |
| 200 | 1.6, 0.4 | 0.7, 0.2 | 0.9, 0.2 |
| 2,000 | 4.3, 2.4 | 1.0, 0.3 | 1.0, 0.3 |
| 10,000 | 28.6, 11.1 | 8.4, 0.9 | 3.3, 0.6 |

Each cell holds the slowest of 120 keys, then the middle one, and the worst of its runs. The middle
column has four such runs, and each other one two. In each run, two builds of the page took turns.
Measured by hand in Chromium 158 on the same machine, 2026-12-31. Cost: a key runs 11,851 words of
script, against 8,856 with a count by selector.

**The guard fails where a key walks the rows again in the script, or an act writes a hidden card.**
Its counts of `stepMenu` and `typeName` hold that. It counts words of script alone, so it cannot see
a walk that the browser does for a selector.

**The first tag of a load takes more script than the later ones.** At 1,000 things of two tags each,
it takes 19 ms and 22 ms, against 8 ms. It runs no more of the script than a later one. At 200
things, `tools/guard.nim` counts 2,257,280 words for it, against 2,501,196 for the middle one. A
trace shows 2.8 ms of compile in the first tag, and none in a later one.

Expected: the rest is code that the engine has not made faster yet. So the page has nothing to
repair there. Rejected: a tag that nobody asked for at each load, which would only move that time.
The times come from the loads that the page took for its faces, and the trace from 10 more.

`browser/suite_page.nim` counts what an act asks of the kept index. An act that changes the index
reads the text there once and writes it once. The first one after another page wrote also parses
that text, once. An act that changes nothing asks for none of these.

The count covers each act that tags a thing, drops a tag, reads a word, or finds or opens a thing.
Verified by hand, 2026-12-28: the build that parses it each time fails the count. Cost: the count
leaves out the load of the page, the event of another page, and all other work of an act.

**The figures come from `tallier`, the profiler that the projects share (#1698).** It measures only
while the panel is open. Cost: it adds about 206,000 bytes to the page, and each opening of the
panel takes about 7 ms, or 26 ms the first time. Both were measured by hand at `3950e0e5`,
2026-12-25. The panel takes its look from the shared style, as that of `rictaigau` does. It takes
none of its code, because that one times each frame.

Rejected: the numbers of the word lists packed into strings, which would make the script smaller.
A trial by hand cut the page by 589,882 bytes. As `gzip -9` packs it, the page lost only 32,903
bytes of 1,778,498. The load took as long, 212 and 229 ms before against 224 and 230 ms after, as
medians of 12 loads each.

Verified in Chromium by `browser/suite_page.nim`. It reads the parts of each act under a clock that
it moves itself, so no verdict depends on the speed of the machine. It runs the trial to its end
while it tags a thing, and once more to hide the panel.

## Drive of the tag page

**rictadni drives its own page.** `tools/page.nim` builds the page, and `tools/drive.nim` serves
it on loopback to Chromium of the store. The subcommand `drive` runs `tests/browser/suite_page.nim`
in the page, once in each mode that `MODES_SUITE` of `tools/page.nim` names.

- With a stub of the runtime, the suite submits an empty text, a text that the stub refuses, and
  one that it answers. It checks the toggles, the report and the request to `sample`, then keeps
  gismu as tags.
- With a served run that kept gismu, it checks each toggle and keeps each gismu.
- With a served run that kept no gismu, and with one whose output is no NIF, it checks the status.
- With a served run that exits 2, it checks the exit, the report and an index that the page cannot
  read.
- With neither, it checks the worked example and the index that storage held. Then it tags a thing,
  reads and acts from its card, and finds things. It opens each sample, removes a tag, runs each act
  and posts the form. It also reads the panel of times. The page as it ships runs the trial of
  sizes, once.

Each act is an event that the page listens for: a click, `input`, `keydown` or `submit`.

**The drive gives each text the width that a person sees.** The Chromium of the store rounds each
glyph to whole pixels, unless the flag `--font-render-hinting=none` stands in `FLAGS_CHROMIUM`. So a
text that leaves its box for a person could pass here. In each mode, the suite reads three texts of
the bar, and fails where each one is a whole number of pixels wide. Verified by hand, 2026-12-31:
the name of the page is 61 px wide without the flag, and 59.44 px with it.

No other test of the suite changed its result with the flag. The guard comes from `curator/knower`
(#2133).

**The drive reads what Chromium writes, and drops it.** A pipe that nobody reads fills, and stops
Chromium at its next write. Then the page draws nothing more, and a test fails far from the cause.
Chromium writes 1,913 bytes in each of the 20 starts of one drive, and a pipe of Linux holds 65,536
(counted by hand, 2026-12-31). So no page fills it today. Cost: where the page never reports its
end, the drive names no message of Chromium.

**The drive ends Chromium and removes its profile on each way out.** An answer to a request can
raise, and Chromium would go on after the drive. `suites/test_drive.nim` holds this and the pipe
with a false Chromium, which is a program of the shell. One writes 1,000,000 bytes, one leaves
processes behind, and one asks for a file that the drive cannot read. Each process of a false
Chromium ends itself after 60 s. So a drive that waits for one fails its test, and never hangs it.

**The drive also reads the page in a false language.** The flag `rictadni.stretched` gives each
message longer and in brackets, by the lengths of `GUIDE.md`, How to show words. The suite runs on
that page in each mode, in a window of 1280 px and in one of 390 px. `tests/browser/looks.nim` then
reads the page after each test, and while a panel is open.

It fails on a text in no bracket: hidden text, text of the style and attributes too. It also fails
on a line of text that leaves its box or the window, and on text that spills over its neighbour.
Data carries `translate="no"`, and a report carries `data-report`, so the look skips them. It also
skips the title of the page, which is a path of names. Cost: the look sees only what a test reaches,
so a text of any other state passes unread.

The suite fails for each of these breaks of the page, made one at a time by hand on 2026-12-25 and
2026-12-28:

- a literal in the shell, in an attribute or in a row of the menu, and a control added to the front;
- a card that stays stale, or that opens or takes the focus at the wrong time;
- a key that does nothing, that does two acts, or that asks twice while a person holds it;
- a menu with its acts below its things, with two acts swapped, or that lists an act with nothing to
  act on;
- a sample with no text, with no name, or whose text goes in before its thing comes in front;
- a sample that no query finds, that the menu lists twice, or whose name says no language;
- a menu that names no source of a sample, or that names the wrong revision;
- a notice that never shows or never fades;
- a bar with no height or with a wrong fill, and a hint that stays over typed words;
- a gloss, or the name of a thing, that is wider than its box;
- an answer that comes to another text than the one that it is for, and gismu that stay beside one;
- a panel of times that loses an act or a part, or that counts an act from its handler;
- a panel that scales its bars by the wait for Claude, or that names no part in words;
- a panel that covers the card, a gismu or the name, or that no key leaves;
- a trial of sizes that writes to storage, that goes on unseen, or that runs twice;
- a trial that tries one size alone, that reads no index, or that a person can meet;
- a trial that shows no slowest run, or that does not say which run a time is;
- a line of a field that stands under another field, or that does not come to view;
- a line that says its reason twice, or that stays once the field is right;
- a field that is wrong with no mark, and an empty text that goes to the server;
- an act of those that the suite counts that reads, parses or writes the kept index once more;
- a page that writes over a text of the storage that it cannot read.

Cost: no check repeats those breaks, so a later act of the page can lack a test. The whole drive
took 112 s, once, with its compiles, on a Linux machine of four cores, 2026-12-31. Its guard takes
10 to 12 s of them, by three runs there.

**The drive holds 30 acts of the page, and its load, to what they cost before.**
`tests/probes_page.nim` works the built page as a person does, over an index of 200 things. The
guard for pages of `tallier` counts each act there. `tests/browser/guard_page.nim` then compares the
counts with `tests/costs_page.nim`. A count that moved fails the drive, also where it fell. The
subcommand `recount` writes the counts again, and the commit that holds them says what the change
buys.

- **The counts are exact.** They are the calls, the words of script that ran, the copies, the nodes,
  the passes of styles and of layout, and the elements styled. Verified by hand, 2026-12-31: 36
  fresh browsers gave the same counts. In 18 of them, six busy loops ran beside on a machine of four
  cores.
- **An act that leaves no mark on the page fails too.** A broken act would only look cheaper, and
  the next `recount` would keep it so.
- Verified by hand, 2026-12-31, with nine breaks of the page, each in one act. Four made it dearer,
  and five left its work out. The guard named the act each time.
- **The page that is counted holds no Alice, and a fixed title.** Alice stands on the machine of a
  person alone, and koch gives the title. So neither one moves a count. Cost: no probe opens Alice.
- **Each act starts once the browser drew the last one,** and a click moves the focus first, as a
  pointer does. Without both, some styles of one act counted in the next one.
- Cost: the act `askGismu` counts no styles and no layouts, since the answer of the model comes in a
  promise. The load counts neither, and no nodes.
- Cost: work that an act puts into a promise or a later timer counts in no act, but in that of the
  model. No other act works so while the panel of times is closed.
- Cost: the counts are of Chromium of the store, so a new one asks for a `recount`. Where
  `RICTADNI_CHROMIUM` names another browser, the guard does not run, and the drive says so.
- Cost: the panel of times, its trial, the report and the copy of the command have no probe. Nor has
  the run that a server puts in the page. The keys `/`, Control with `k` and Escape have none,
  since each runs the routine of a button.

`koch check` and the job `drive` run the suite for each change that compiles the project.

The suite runs inside a function of its own. Each program that Nim compiles to JavaScript declares
the same global names, so a second program would replace those of the first. Then
`tools/drive/collector.nim` reads each run of text with its font, and the drive writes
`build/font-faces/written.json` for `koch drive`. The Architect ruled that each project drives
its own pages, as D1 a on #1058. The files of the drive take their logic from `ricyso'o`, and the
read of the pipe from `rictaigau` (#2107). Each file names its siblings, the collector of
`pga_benchmark` among them.

Cost: the page holds 6,840,219 bytes, and 155,972 more with Alice. Its script takes 3,020,255 of
them, and the `data:` sources of its font faces take 3,781,174. Measured by hand on the page that
`nim r tools/build.nim page` built at `739809e42`, 2026-12-31. The limit of an Artifact is 16 MiB.

The lists of words and their indices take about 2,000,000 bytes of the script. The JavaScript
backend writes each string of a constant list as one number for each letter. Measured by hand at
`1e7ca673`, 2026-12-27.

Two builds of one tree differ, because `koch drive` compiles the script with its own
compiler. So the digest of the page names its build, not its tree.

## Front ends of the tag page

**On claude.ai, the page asks Opus 5.5 at effort `high` through `sample`.** The runtime of an
Artifact takes effort `low`, `medium` or `high` alone, and Opus at `high` kept the most gismu of
the grid (Live replies). `sample` has no system role and no schema. So `toPromptAlone` puts the
system text, the passage and the shape of the answer into one user turn. The reader then checks
each element, as for `suggester`. The cost falls on the Claude usage of the viewer, and not on a
key.

Verified in Chromium by `browser/suite_page.nim`, with a stub of the runtime. The page gives
`sample` the prompt of `toPromptAlone`, and the model, tier and effort of the page. The reader
drops each element of the stub answer that is no gismu of the list. No run of the live runtime
checked this.

Cost: the pattern of five letters is asked in words, not held by a schema, and the system text
goes uncached with each call. So more elements can drop. Of 792 elements through the Messages API,
one did (Confidences and searches).

**On your machine, `suggester --serve` runs `suggester` itself for each text posted.** The child
reads the text on standard input, under the mode of the server. So the page asks what the command
line asks, with the same settings and key. The server writes the text into the box. It writes
the report, the gismu that the child printed and its exit code into hidden elements, and the
script of the page shows them. The status follows the exit code, so a refused run never reads as
"no gismu".

The shell keeps the empty box of text and one `</main>`, since the server writes into both.

**The page is the home page of the project, since the project has no other one (#2008).** So
`README.md` lists it in a table of pages, with its picture. Its state there is `tool`, since a
person uses it as a program. The tab takes the whole path of the page as its title, and the page
itself shows no path. The Architect ruled that a path belongs to a page to read, and looks out of
place over the name of a program.

`koch name-pages` prints that title, and `titlePage` of `tools/page.nim` asks for it at each build.
So a new page above this one enters the title with no edit here.

- Cost: nothing on the page leads back to the page of the domain.
- Cost: each build of the page runs koch once more, and needs the whole repository around it, as the
  font faces do.
- **The card on the page of the domain shows the page at work,** since a person uses it as a
  program. `nim r tools/build.nim shot` takes that screenshot from the built page, 1280 wide and 800
  high. `tools/drive/shot.nim` holds what it shows: the worked example with its three likeliest
  gismu kept, and the card of the last one. The page names who answers it as the live one does.
- The picture stands beside the live page as `shot.png`, and git ignores it here. Take it again
  where the page changes its look. No check runs `shot` or judges its picture, so look at it.
- The command waits by the clock of the page, so it draws what a person sees. Playwright gives the
  same picture, with no colour more than 2 of 255 apart. Compared once by hand, 2027-01-01.
- The picture is the one that `curator/overseer` drew: a circle for each tag, larger where its
  chance is higher. Rejected: the bars of the page itself, since the card of `rictaigau` has bars.

Verified by `suites/test_page.nim`, which holds that the build writes the title and no path.
Verified in Chromium by `browser/suite_page.nim`, where the title is that whole path.

Verified by `suites/test_suggester.nim`, which posts to the real server in replay mode. It reads
back the text in the box, and the report, the gismu and the exit of the child. It also runs the
server live against a fake service on loopback. That service hears the key of the server, which the
child of the post sends. Verified by `suites/test_shown.nim`, which holds the status of each exit.
Verified in Chromium by `browser/suite_page.nim`, which holds what the page shows for a run that
exits 2.

The form posts the text alone, and the page then loads again. So the storage of the tab keeps the
name of the thing across the post. The suggestions then tag the thing whose text the person sent.
Verified in Chromium by `browser/suite_page.nim`, which stops the post, and by hand with
`suggester --replay:build/examples --serve`, 2026-12-24.

The child prints the suggestions as NIF, so a served toggle shows the gloss and the confidence too.
Rejected: a call into `main` from the server, which would need `main` split,
and would give the server a second path to the service. Cost: one process for each text posted.

**The server stays alive between posts, since the page on your machine needs it by its nature
(STYLE.md section 3).** A page in a browser cannot start `suggester`, and cannot read the settings
or the key of the machine. So each post reaches the credential and the model through a process
that waits for it. Rejected: a page that holds the key and calls the service itself, since each
viewer of the page could then read the key. Cost: a process that runs until a person stops it.

Verified by `suites/test_suggester.nim`, which sends several requests to one server, each
answered while the server waits for the next.

**The server refuses before it listens what would refuse each post.** It reads the settings, the
credential where the mode is not replay, and the directory of replay. A problem, or a port that
is taken, exits 2 with its name, before the server claims to serve. The server binds `127.0.0.1`
alone, and answers only requests whose host is its own address. It refuses a post whose origin is
another site. Each answer forbids a frame by another site, so no click on a hidden frame posts a
text.

Verified by `suites/test_suggester.nim`, through real HTTP on loopback. Before the server listens,
it refuses a bad service, a missing credential in live mode, a missing directory of replay and a
taken port. It holds the answer to another host and another origin, and the headers of the frame.
The bind to `127.0.0.1` alone is unverified.

Cost: the server has no token, so any process or user of the machine can post to it and spend
the key. It runs one child at a time, so a live run stalls each other request until it ends.

## Transport

**Each request gets a new client that follows no redirect.** A client loop keeps its headers
across hosts, so the key could reach another host. `suggester` follows each page redirect
itself:

- at most five times, with the proxy chosen again for each hop;
- never in a loop, and never from https to http.

Cost: each hop makes a new connection and a new TLS handshake. Cost: a page can redirect to a
loopback or private address, whose text then goes to the service. Verified by
`suites/test_exchanges.nim` and `suites/test_suggester.nim`.

**TLS checks the chain and the name of the host.** The context checks the chain against the roots
of the machine, or the roots that `SSL_CERT_FILE` names. `send` pins the host of the URL on the
context before each request, so the handshake refuses a leaf that names another host. Through a
proxy, the tunnel to the host carries the same pin. Cost: sends that share a context run one at a
time, as `suggester` runs them. Verified by `suites/test_exchanges.nim`, against a test root that
`openssl` makes for each run.

The async client of Nim 2.4.0 and later checks the name too, after the handshake. It reads the
common name of the subject even where the leaf holds DNS names, which RFC 6125 section 6.4.4
forbids. So it takes a leaf whose common name alone names the host, and the pin refuses that leaf.
Verified by hand with Nim 2.4.0, 2026-11-04, for `localhost` and a leaf that names `wrong.example`
by DNS. Its common name is `localhost`, so the client alone takes it, and the pin refuses it.

**An https host loses one closing dot before the client dials it.** A certificate names a host
without the dot that closes an absolute name, and curl pins the name without it too. The async
client of Nim 2.4.0 and later checks the certificate against the host that it dials, after the
handshake. So `pinHost` and `send` both drop one closing dot from the name. Of two closing dots, one
stays, and no leaf names that host. Verified by `suites/test_exchanges.nim`, over each name that
closes with one dot or two through a tunnel, and over `localhost.` directly, with each leaf.

An address that closes with a dot, as `127.0.0.1.` does, is refused before any connection. The
client would dial the address, while the pin would hold a name. Verified by
`suites/test_exchanges.nim`, over each leaf, directly and through a tunnel.

Cost: the lookup, the tunnel and `Host` take the absolute name without its dot, so the name is
relative. The hosts file matches it, and DNS tries the search list first where the name holds
fewer dots than `ndots`. Through a proxy, the resolver of the proxy reads the name so. So `send`
can reach a host that curl does not reach, because curl resolves the name with its dot. The pin
still refuses each leaf that names another host. Rejected: a dial with the dot and a check
without it, as the client gives one host to the lookup, the tunnel and the check.

Verified by hand with Nim 2.4.0 and curl 8.5.0, 2026-11-04, with a trace of each DNS query. For
`https://intranet./` and the search list `corp.example.test`, `send` asks for
`intranet.corp.example.test` first, and curl asks for `intranet.` alone. A URL of `localhost.`
reaches loopback with a `Host` of `localhost` and the port, and curl cannot resolve `localhost.`.
Through a tunnel, curl takes a leaf that names `localhost` for `localhost.`, and its tunnel and
`Host` keep the dot.

**The key goes as Bearer to the endpoint alone.** It is a distinct type whose `$` stops the
compile, so no report or exchange file can hold it. `suggester` passes it with the service request
alone, never with a page request. The documentation of Anthropic gives `Authorization: Bearer`
first, and calls `x-api-key` legacy. An endpoint must be https, or http to a loopback host, and
`ANTHROPIC_BASE_URL` is never read. Verified by `suites/test_exchanges.nim` and
`suites/test_suggester.nim`.

**The deadline is a future, and the body has a cap.** The caller passes the deadline, so the
suites complete it and read no clock. The body is read from the stream up to its cap: 4 MiB for
a page, and 1 MiB for a reply. Cost: the head of a reply has no cap in bytes. Cost: a request
with no streaming waits while the model thinks, so a dropped connection loses a paid answer.
Verified by `suites/test_exchanges.nim` and `suites/test_suggester.nim`.

**The proxy follows the rules of curl.** An https URL takes `https_proxy`, then `HTTPS_PROXY`,
and an http URL takes `http_proxy` alone. A loopback host goes direct, and so does a host that
`no_proxy` or `NO_PROXY` names. A value with no scheme takes `http://`, and a value whose host
names no port takes 1080, as curl assumes. Cost: a bypass entry for a range of addresses never
matches. Verified by `suites/test_exchanges.nim`.

The choice reads the host without one closing dot, as the pin and the dial read it. So
`localhost.` goes direct, and the bypass entry `example.org` names `api.example.org.`, as curl
reads it. Verified by `suites/test_exchanges.nim`.

**A proxy must be `http://`, and for an https URL it must hold no user part.** The client of
`std/httpclient` speaks TLS to no proxy that this tool can pin. It also repeats
`Proxy-Authorization` on the request inside the tunnel, so a proxy login would reach the service
and each https page. A proxy whose user part runs past `/`, `?` or `#` is refused, since its
password would read as host or port. Cost: a proxy that needs a login cannot reach an https URL,
and a proxy of `socks5h` is refused, though the client speaks it. Verified by
`suites/test_exchanges.nim`.

**A URL is checked as RFC 3986 splits it, before the client reads it.** A scheme in capitals is
made lowercase, because the client compares the scheme with case. The authority is split as
section 3.2 splits it, and the port must be from 1 to 65535. The client joins the digits after
each colon into one port and reads a port modulo 65536, so either fault would reach another
port. A URL that holds whitespace or a control character is refused. Verified by
`suites/test_exchanges.nim`.

## Record and replay

**An exchange file is a frame, then one message of Protocol Buffers.** The rule of data gives
Protocol Buffers to data that one program writes and another reads (CONTRIBUTOR.md, Data).
`tools/examples.nim` and `suggester` write exchange files, and `suggester` reads them. The schema
is `app/exchanges.proto`, beside `app/exchanges.nim`, which owns the format. Nim writes and reads
the message only through the types that `import_proto3` of `protobuf_serialization` generates.
Verified by `suites/test_exchanges.nim`.

**The package of the schema is `rictadni`, the name of the project, as the Architect ruled
on #946.** No byte of a message names its package, so a file written under the old package
`lojban_tagger` decodes the same. `check-schemas` holds the shipped schema under the new package,
so each field stays held (#981, #996). Cost: the shipped schema defines no type
`lojban_tagger.Exchange`, so `protoc` refuses a command that names it.
Verified by `suites/test_exchanges.nim`, which encodes the text format file as `rictadni.Exchange`.
Verified by hand on 2026-11-26 with `protoc` 3.21.12, which encodes that file to the same bytes
under either package and refuses the old type.

The generator names each type after its message, and leaves out the package. So its `Exchange`
and `Reply` would clash with `Exchange` of `exchanges.nim` and `Reply` of `suggestions.nim`. The
types live in `app/exchanges_schema.nim`, which `exchanges.nim` imports with `from
./exchanges_schema import nil`. `toMessage` and `toExchange` convert each field between the two
types.

**The reader checks the frame before any byte of the message decodes.** A decoder of Protocol
Buffers reads a message that is cut between two fields as a message with fewer fields. So the
frame holds three parts, and the reader refuses the file at the first part that fails:

1. The format line, `rictadni exchange 2` and a line break, which names the format and its
   version.
2. The length of the message, in four bytes.
3. The CRC-32C of the message, in four bytes.

Both numbers put the least significant byte first, as Protocol Buffers writes `fixed32`. The
message starts after these 28 bytes. Verified by `suites/test_exchanges.nim`, against a frame that
the suite builds apart, over each cut and each changed bit or byte.

**The reader still takes the format line of a file written before the rename.** That line is
`lojban_tagger exchange 2`, and the frame past it is the same, so the message starts after 33
bytes there. The writer writes the new line alone. The Architect ruled so on #946, so that each
exchange recorded before the rename still replays. Verified by `suites/test_exchanges.nim`, over
each cut and each changed byte past the old line.

Rejected: the new line alone, which refuses each exchange that a person recorded before the
rename. Cost: the reader takes two lines, and the frame opens where the line that it read closes.

The format line ends with a line break, so `head -n 1` prints it. A transfer that rewrites line
ends also changes the format line, so the reader refuses the file there and shows the carriage
return. The text format of version 1 opens with `lojban_tagger exchange 1`, so the reader refuses
it at the format line too. Verified by `suites/test_exchanges.nim`.

**The checksum is CRC-32C, the cyclic redundancy check of RFC 3720, section 12.1.** It detects
each run of up to 32 changed bits in the message. Its polynomial has 18 terms, so `x + 1` divides
it, and it detects each change of an odd count of bits too. The suite holds both laws over random
files, and the vectors of appendix B.4 of RFC 3720. Verified by `suites/test_exchanges.nim`.
Verified by hand with `gsutil hash -c` on 2026-11-04, for the vectors and the worked example.

Rejected: CRC-32 of IEEE 802.3, whose polynomial has 15 terms, so `x + 1` does not divide it. So
it gives no promise to detect each change of an odd count of bits. Verified by hand with Nim 2.4.0
on 2026-11-04, which counted the terms of both polynomials.

Rejected: SHA-256, which `sha256sum` checks by hand. The standard library has no SHA-256, and the
checksum carries no key, so its strength buys nothing here. Rejected: FNV-1a 64 of `stamp`, a
hash for names. It detects each change of one byte, but it makes no promise for a longer run. It
would also tie the checksum to the name of the file.

Cost: each file holds 28 bytes of frame, or 33 where it opens with the old line. A person reads
it through `protoc`, past the frame.

**The message holds each field of `Exchange`.** The label is a `string`, and Protocol Buffers
holds a `string` as well-formed UTF-8 alone. `protoc` refuses a message whose `string` is
ill-formed. So `toBytes` repairs the label by Table 3-7 of the Unicode Standard, and the reader
refuses a label that this rule would repair. The decoder of `protobuf_serialization` takes a
surrogate and a code point past U+10FFFF, so the reader checks the label itself. Verified by
`suites/test_exchanges.nim`, over each kind of ill-formed label.

Verified by hand with `protoc` 3.21.12 on 2026-11-04. It refuses each of those labels, and takes
U+FFFD and U+10FFFF.

The request and each field of the reply are `bytes`, so any bytes read back. The status reads
from 0 to 999, the three digits of a status line, and `send` gives 0 to 599. No field is
`optional`, since each field defaults to zero, empty or false. No enum exists, since `is_cut`
takes two values, which a `bool` carries. Verified by `suites/test_exchanges.nim`.

A field of a newer version is unknown to an older reader, so the decoder skips it. So an older
reader reads a newer file, as the field numbers carry the versions of the format. Verified by
`suites/test_exchanges.nim`.

Cost: a label of ill-formed bytes reads back repaired. Record mode writes `recorded <date>`,
which holds ASCII alone.

**The writer agrees with `protoc` byte for byte.** `app/exchanges_example.txtpb` is a text format
file, which holds the first hop of the worked example `page`. `protoc --decode` printed it from the
file that `nim r tools/build.nim examples` writes. `test_exchanges.nim` encodes that file with
`protoc --encode` into `build/` when it compiles, and checks the exit code of `protoc`. It then
reads the bytes with `staticRead`, as STYLE.md section 4 gives.

The writer gives the same bytes, and the reader reads them back as the exchange of the example.
Verified by `suites/test_exchanges.nim`.

Under `nim check`, Nim runs no `gorgeEx`, which then gives an empty output and exit code 0.
Verified by hand with Nim 2.4.0 on 2026-11-04, with a command that exits 3. So the read takes the
guard `nimcheck`, as STYLE.md section 4 gives, and reads no binary there. Without the guard,
`nim check` of the suite stops at the read where `build/` holds no file, and with the guard it
exits 0. Verified by hand with Nim 2.4.0 on 2026-11-11.

**A person reads an exchange file through `protoc`, past its frame.** From the folder of the
project, this command prints the first hop of the example `page`:

```sh
tail -c +29 build/examples/390a130dbd59a40f.exchange |
  protoc --decode=rictadni.Exchange app/exchanges.proto
```

Verified by hand with `protoc` 3.21.12 on 2026-11-26, for each file that `examples` writes.

**Each refusal names the part that fails, and ends in the value that it refuses.** That value is
the first line of the file, a count of bytes, a checksum, an error of the decoder, a label or a
status. It is never a byte of the request or the body. The first line and the label show each URL
that they name by scheme, host, port and path alone, wherever it stands (`dropSecretsText`). So
no user part, query or fragment reaches the report.

Verified by `suites/test_exchanges.nim`, over each cut and each changed bit of page files whose
URL holds secrets. One of those files has no label, so its message opens with the request. A
changed line break of the format line then shows the URL after binary bytes. Cost: the query of a
reference with no `//`, as of `mailto:`, shows whole.

**The stamp, FNV-1a 64 of the request, names the file.** The request is the method and the URL
of a page, or the method, the endpoint and the body of a service request. FNV-1a resists no
collision, so the file holds the whole request, and a replay compares it. The headers and the key
stay out of the request. Rejected: `std/hashes`, whose values change between versions of Nim.
Verified by `suites/test_exchanges.nim` and `suites/test_suggester.nim`.

**Three modes reach each exchange, and a live run writes nothing.** `--record:<directory>`
replays a page reply of 2xx or 3xx, and a service reply that holds an answer of the model. It
sends the rest again, such as a refusal or an error in a reply of 200, and writes each reply.
Cost: a refusal in a billed category is paid again on the next record run. `--replay:<directory>`
reads every exchange from files, and needs no key and no network. Verified by
`suites/test_suggester.nim`.

**Exchange files stay private and bounded.** An exchange file holds the text and the reply, so
record mode makes its directory with mode 0700 and saves each file with mode 0600. Both modes
refuse a link at the path of an exchange file, and a directory that every user may write, where
others could put one. A file larger than its request, its cap and 65,536 bytes is refused before
it is read, and record mode writes none. Cost: members of a group that may write the directory are
trusted. Verified by `suites/test_suggester.nim`.

**An exchange is saved whole, or the note names why not.** It goes through `saveFile` too (Command
line). A person pays for the reply, and each later run refuses a file that is cut. So a note must
never say that such a file was written. The save never follows a link at the path, since a member of
the group could put one there while the service answers. Verified by `suites/test_suggester.nim`,
which refuses the bytes of a page and of a reply.

**The worked examples are documented shapes, not live replies.** The subcommand `examples` of
`tools/build.nim` writes them, and each label says so. Record mode replays them, because each
reply holds an answer, so a live reply needs a run under `--record:` into another directory.
Verified by `suites/test_suggester.nim`, which replays each one.

The examples are typed constants in `tools/examples.nim`, as the rule of data asks of data that a
person writes. The name, the argument and the tags of an example take `{.requiresInit.}`, so an
example that lacks one does not compile. The hops stay unmarked, because a text given has none.
Verified by `suites/test_suggester.nim`.

## Command line

**The subcommands are pure functions, and one thin program wires them to a file.** `commands.nim`
answers each subcommand from its arguments and the index read before it. `app/tagger.nim` reads the
file, calls `run`, and saves the file where the index changed. Verified by
`suites/test_commands.nim`, and by `suites/test_tagger.nim`, which builds the binary and drives it.

**A change is saved whole, or the run says what stands there.** `writeFile` and the end of
a program drop the last answer of the system. On a full disk, they would leave an empty index, and
`tag` would print its line and exit 0. So `saveFile` in `app/saves.nim` gives the text to
`glazier/saves`. That writes a second file beside the index, reads each answer, and puts that file
in the place of the index. Where the system refuses one step, `tagger` names its error and exits 1.

- Both programs also read whether their own output arrived, and exit 1 where it did not. So
  `tagger show > copy` never leaves a cut copy with no word of it.
- The file keeps its rights, its owner, its group, its other names and its attributes. Where a
  rename would lose one of them, `glazier` writes the new text over the old file instead. So it
  does for each save on macOS, where it does not know what a rename loses (read in its source).
- Cost: a run that reads the index while it is written over can meet a part of each text. The trial
  took an index of 5,000 things with two names, as `tag` ran on. Of 101 reads, 4 did so, and none in
  a second trial (2027-01-02).
- Cost: a disk that fails as the index is written over leaves it broken. So does a program that is
  killed there. The second file is then the whole one, and a person renames it. `tagger` names that
  file after an error, and a killed one cannot. A full disk does not do this, since `glazier` asks
  for the room first.
- A file that the person may not write is refused, also where it is their own file and where they
  may write its folder. The index then stays as it was.
- A link stays a link, and the file that it names is saved. A link into a folder that does not
  exist is refused, as where the disk that holds the index is not there.
- A pipe, a device or a folder at the path is refused, also behind a link, and for a private file
  too. `glazier` would give its bytes to a device, as `/dev/null`, which keeps none, and would wait
  at a pipe that nobody reads.
- Cost: a save waits for the disk itself, and for the folder that holds the file (Figures).
- Cost: a program that is killed in a save leaves the second file, as `glazier_1.part`.
- Cost: `glazier` resolves the whole path first. So a person who stands in a folder, and may not
  pass one above it, is refused there, also for a name with no folder.
- Rejected: the flag `-d:nimPreviewCheckedFlush`. In `nim.cfg` it reaches the page too, and
  `pga_benchmark` found that it renames symbols there.
- Rejected: a save of its own, which this project had. The shared one keeps more of the old file,
  and its tests refuse each call to the system in turn.

Verified by `suites/test_saves.nim`, over 64 pairs of a length and a bound past which the system
refuses bytes. `suites/test_tagger.nim` and `suites/test_suggester.nim` drive both programs under
such a bound. The tests of the owner and the group need root, and skip elsewhere. The suite of
`glazier` holds the answers of `fsync` and `fclose`, which such a bound never refuses.

Verified by hand on 2026-12-31, on a disk of 64 KiB with no byte left. On 2027-01-02, `strace`
failed each write of a save in turn, over an index with two names. Two of the writes left it broken,
`tagger` said so, and the file that it named held each thing.

**Unverified:** a disk over a network, a loss of power, and macOS and Windows. For Windows,
`nim check` of `tagger` alone ran here.

**Runs that change one index take turns, so each keeps what the others changed.** Without a turn,
two runs read one index, and the last rename drops the change of the other. The wait for the disk
makes that more likely (Figures). A turn is a lock on the folder of the index, since a save can put
a new file at the path. It lasts from before the read to after the save. `find`, `show` and `read`
change nothing, so they never wait.

- A run chooses the file to read inside its turn. Before it, a run could choose the index of the old
  folder, and read that again after another run wrote the new one.
- A run prints its answer after its turn, since the reader of a pipe can take as long as it likes.
- A run waits 10 s at most, and then says that another run holds the index. So a run that somebody
  stopped, and did not end, blocks the others for no longer.
- Rejected: a file that marks the turn, since a run that is killed leaves it behind.
- Cost: a file system without locks gives no turn, and the last rename wins there. It is so too on
  Windows, and in a folder that its writer may not read.
- Cost: any program that locks the folder makes a change wait.
- Cost: one index with a name in each of two folders gives two turns. With 8 runs at once, 4 by each
  name, 119 of 240 tags were lost, and 2 of 30 indexes broke (2027-01-02).
- Cost: `tag` and `untag` make the folder of the index before they read a word that they refuse. So
  where they cannot, they name the folder, and not the word.

Verified by `suites/test_tagger.nim`, with 8 runs at once from an index of either folder, and by
`suites/test_saves.nim`.

**The index path comes from the user, never from this machine.** The option `--index:<path>`
wins, then the variable `RICTADNI_INDEX`, then `rictadni/index` under the data directory of XDG.
An absent file reads as an empty index, so the first `tag` makes it. Verified by
`suites/test_tagger.nim`.

**The tagger still reads the old names of its index, from before the rename.** It reads
`LOJBAN_TAGGER_INDEX` where the variable `RICTADNI_INDEX` is unset or empty. It reads
`lojban_tagger/index` where the new folder holds no index, and the first change writes the new
folder. The old file stays as it was, as an artifact of history. The Architect ruled so on #946.
Verified by `suites/test_tagger.nim`, over a file of the old header in the old folder.

Rejected: the new names alone, which show an empty index to each person who holds one. Cost: the
old file stays in place, and once the new folder holds the index, the old file is out of date.

The header of an index file before NIF follows the same rule. The reader takes `rictadni index 1`
and `lojban_tagger index 1`. Verified by `suites/test_index.nim`.

**`tagger` reads standard input for `tag <name> -` alone.** Any other subcommand would wait for an
input that never comes. An empty input is a refusal, since `suggester` prints nothing where it keeps
no gismu. Rejected: a word with its number, as `cukta=85`, which is a second form for one fact.
Verified by `suites/test_tagger.nim`, which reads what each subcommand leaves in a pipe.

That input comes before the read of the index, because `suggester` can take as long as its service
does. So a change that another run makes in that wait is kept. Cost: a broken index is refused only
after the input ends. Verified by `suites/test_tagger.nim`, which makes such a change.

**The index is read only for a subcommand that answers from it.** `read` asks the word lists alone,
and a usage error is told before anything is read. So a broken index stops neither, and a large one
slows neither. Over 60 runs in turn, `read` took 2.1 ms beside an index of 10,000 things, against
30.1 ms when it read that index. Beside 200 things, it took 2.2 ms against 2.8 ms. Each is the
middle one, in release on Nim 2.4.4, 2026-12-31.

Each subcommand is a member of an enum, and `isReadingIndex` names each one. So the compiler refuses
a new subcommand that does not say whether it reads the index. Verified by
`suites/test_commands.nim`, and by `suites/test_tagger.nim` beside a broken file. Rejected: a read
that the subcommand itself starts, since a subcommand is a pure function of its arguments and the
index.

**`suggester` is a second binary, and not a subcommand of `tagger`.** `-d:ssl` loads libssl when a
program starts, so each subcommand of `tagger` would need it. The Architect chose the second binary
in the conversation of this delivery, and the pull request records the ruling. Each gismu goes to
standard output on a line of its own, so `tagger tag <name> $(suggester ...)` joins the two
programs. Cost: a second build and a second binary to ship. Verified by `suites/test_suggester.nim`,
which builds the binary and drives it.

**A flag that `suggester` does not know is a usage error, so it never sends a paid request.**
Before `--`, each word that starts with `-` reads as a flag, wherever it stands. Exit 2 names a
usage or settings error and sends nothing. Exit 1 names each failure where no gismu is kept, and
exit 0 prints one gismu or more.

A blank passage exits 2 before any setting is read, and so does a URL whose host or port RFC 3986
refuses. The argument `-` reads the text from standard input, up to 4 MiB, so the text stays out
of the list of processes. Verified by `suites/test_suggester.nim`.

**A person can keep service, model, effort and port in a file, as a text in NIF.** The Architect
asked for that on each project with settings (#1935). `tailor` reads the file by one table of
`app/settings.nim`, as it does for `curator/teacher`. So a person learns one form, with comments.

- **A variable goes before the file,** since a person sets it for one run. The model of the file
  belongs to the service of the file. So it stays out where a variable names another service, which
  would not know it. Cost: a model of a variable goes to the service of the file.
- **The file names no key, no endpoint, no workspace and no path.** A person can give the file away,
  and take one of somebody else. An endpoint in it could send the key to the host of its writer.
- **The file still chooses between the hosts of the services,** as any setting `service` does. The
  tool refuses a credential that opens as one of the other service, so a key of Anthropic never goes
  to OpenRouter. Cost: a key with neither opening goes to the service that the file names.
- **One line that nobody can read stops the run** with exit 2, and each such line is named. The page
  of `curator/teacher` passes over such a line, since a person corrects it there. A run here can
  cost money with the wrong model.
- **A line that counts for nothing stops the run too.** One is a setting given twice, a line that a
  comment took in, or words with no brackets. `tailor` names each since its version 0.6.0.
- The variable `RICTADNI_SETTINGS` names another file. A file named there that is absent stops the
  run too, and the usual one can be absent. All else that stands at the path stops the run, as a
  folder, a device or a file past 65,536 bytes.
- **A folder of configuration that is empty or relative counts as none,** and `~/.config` stands in
  for it. So a file in the folder where a run starts never counts, since somebody else can have
  written it.
- **An exchange replays under any file that gives the same settings,** since its stamp holds the
  request alone.
- Cost: `tagger` reads no file of settings, since the path of its index is its one setting.
- Cost: the words of `tailor` for a wrong line name no setting, as "This goes from 1 to 65535". So
  the report quotes each known setting of that line beside them. It quotes nothing else, since a
  person can put a key in the file by mistake. It names 20 problems at most.
- **The commands that `examples` prints name each setting that the file can hold,** so they replay
  beside any file that reads whole.
- Rejected: a flag that writes a first file. The example of `README.md` does the same, and each line
  of it is optional.

Verified by `suites/test_settings.nim`, over each value of service and effort, and by
`suites/test_suggester.nim`, through the built program and through the child of `--serve`. Verified
by hand, 2026-12-31: three breaks of the order and of the refusal each fail there.

**The key comes from the environment alone.** `RICTADNI_API_KEY` is read first, then its name
before the rename, `LOJBAN_TAGGER_API_KEY`. Where both are unset, `claude` reads
`ANTHROPIC_API_KEY` and `openrouter` reads `OPENROUTER_API_KEY`, as the Architect ruled.

Each reads that name only for the host of its default endpoint. So a key that the user set for
other tools never goes to another host. The report names the variable, and never the value.
Verified by `suites/test_suggester.nim`.

**Each variable of `suggester` still reads under its name before the rename.** That name opens
with `LOJBAN_TAGGER_` in place of `RICTADNI_`, and it is read where the variable of the new name
is unset or empty. The new name wins where both hold a value, and a problem names the variable
that it read. The Architect ruled so on #946. Verified by `suites/test_suggester.nim`.

An empty variable reads as unset, as each setting of the tool already did before the rename. So
a person clears an old value only by unsetting its old name. Rejected: the new names alone, which
drop each setting that a person exported. Cost: an old value applies until the person unsets it.

## Tests

**One stub runs every suite as one program.** `tests/test_suites.nim` imports each file of
`tests/suites/`, in the shape that STYLE.md section 6 gives. Each suite still runs alone. Suites
that CLL covers carry the names of its chapters. The others open with `Internal:`, so the run
shows where the authority stops.

The stub compiles with `-d:ssl`, because the transport suite drives TLS against a test root that
`openssl` makes for each run. The stub also needs `protoc` to compile, because the suite of
exchanges encodes the worked example with it. The suite of the drive posts through `curl`.

**A second stub runs the suites that the page reaches, compiled to JavaScript.**
`tests/test_javascript.nim` imports each suite that the page reaches, and testament runs it in Node
(IX.7). The page runs the same code in the browser, so a fault of the JavaScript backend shows here
first. Nim 2.4.4 reads an index of an `array[bool, T]` as the boolean itself there, so `find`
stopped. So `search.nim` keeps its tiers in two fields.

The suite of tags holds the form that the page shows of a lujvo (CLL 4.12). For random tags of two
to four gismu, that form has the lowest score of all. For each lujvo of the list that reads as a
tag, it scores no higher than the listed form. No test holds the lowest score of a longer tag, or of
one with cmavo. Verified by hand on 2026-12-26: 3,797 of the 3,846 listed lujvo read as tags, and
each takes the same form in both builds.

A placeholder test skips for the suite of suggestions, whose worked examples import sockets, so it
compiles to no JavaScript. The test that gives commands to a shell skips there too, since the native
run holds it whole. Cost: each of these suites compiles twice.

**The count of samples of a law comes from its rarest case.** A law over random cases takes enough
samples that each kind of case that it needs comes up. A floor beside that count names the kind,
and how often it came at the seed. The rarest one came 12 times, against a floor of 8. Unmeasured:
which fault a smaller count would miss.

**Laws of form and split over the words of the lujvo list stand in the suites of the parser.** They
read the installed `lujvo.txt`, which holds each word of the committed list, and skip by name where
it is absent (IX.9). CI installs `lojban-common`, so CI runs them. Cost: without the package, a run
holds the committed lujvo list to no rule of form. It holds each word only to the reader, in
`suites/test_english.nim`.

**`tests/probes.nim` does once what a person waits on, so `koch check-costs` holds its cost**
(`curator/overseer/PROVENANCE.md`, Costs of probes). Each of the five subcommands of `tagger` has a
probe or more, from the text of its index to the text that it writes. Four steps of `suggester` have
one each:

- the answer to a text that is a tag already
- the request for a text
- the request for a page
- the read of an answer

What the probes hold, and what they leave out:

- **A probe fails where its work is not done.** A subcommand that must write the index fails its
  probe where it changes nothing. Else a broken subcommand would only look cheaper, and that is no
  finding. Verified by hand, 2026-12-28, with three subcommands that each change nothing.
- **The long inputs have a probe of their own.** They are a long lujvo in `read`, the English word
  with the most meanings in `find`, and the whole index in `show`. The lujvo is half as long as the
  longest word of Figures, which would take about 20 million instructions. No subcommand keeps
  anything from its last call, so a first call costs what a later one does.
- **The index holds 200 things,** and each gismu of it has a gloss and a confidence. The eight
  probes that read it run 5.1 to 7.6 million instructions, 2027-01-02. Of the 5.1 million of `show`
  for one thing, nearly all is that read. The six others run 0.02 to 3.3 million. Cost: a small rise
  in one subcommand is a small part of its count.
- **`tests/probes_page.nim` counts each of the five subcommands once more, as JavaScript in the tag
  page** (Drive of the tag page). Both programs take their index from `tests/things.nim`.
- Cost: files, the network and the start of a program have no probe. Nor have `--serve`, the
  settings of `suggester`, its headers and its plain output.
- Cost: no probe reads the longest text of `suggester`, of 64 KiB, or its longest page, of 4 MiB.
- Verified by hand, 2026-12-28: two runs in two folders gave the same counts. Then the writer of a
  literal that the parser exports took the place of the one here. The four probes that write NIF
  cost 0.3% to 1.0% more instructions with it, and the others stood still.

## Toolchain

**The compiler is pinned exactly**: `requires "nim == 2.4.4"` in `rictadni.nimble`, as every
project of the repository pins it (D1 a on #775). It is the pin of `curator/overseer` (`GUIDE.md`,
Toolchain). Verified by `koch test` and `koch check` on 2.4.4, 2026-12-17: each suite passes. A
claim verified by hand names the compiler that it ran on, and no such check ran again on 2.4.4.

The subcommands `lists` and `head` also need `lojban-common` and `sha256sum`, which the subcommand
`system` declares. `suggester` and the stub compile with `-d:ssl`, so each needs `libssl3` when it
starts. `suggester` checks hosts against `ca-certificates`, and the transport suite runs `openssl`,
which `system` declares too. The suite of exchanges runs `protoc` of `protobuf-compiler` when it
compiles, and `system` declares it.

A system package carries no pin, so its version is what the machine has. Here, OpenSSL is 3.0.13,
and `protoc` is 3.21.12.

**The build script imports no package, so `koch list-packages` runs its subcommand `system` before
Atlas restores any.** CI installs each package that `system` prints, and only then restores
`dependencies/` (`.github/workflows/check.yml`). Where the build script does not compile there,
`koch list-packages` names the build script and exits 1 (`curator/overseer/PROVENANCE.md`, System
packages). CI then stops before it installs any package, and no suite runs. So `lists` and `head`
run `tools/lists.nim` as a program of its own, as `examples` runs `tools/examples.nim`, since that
module reads the parser package. Verified by hand with Nim 2.4.0 on 2026-11-19: with `dependencies/`
moved aside, `nim r koch list-packages contributor/bangu/rictadni` prints each package that `system`
declares.

Verified by `suites/test_build.nim`, which runs the build script in a copy of the project without
`dependencies/`. The suite refuses a build script that imports a package by path or by name, since
that build script does not compile in the copy. Cost: `lists` and `head` each compile a second
program, `tools/lists.nim`, in a time that is unmeasured.

**One package reads and writes exchange files, and Atlas pins it.** The project derives the
morphology of lojban, which it exists to understand (Article II.8). Protocol Buffers are an
external concern, and the rule of data names `protobuf_serialization`. Atlas pins it in
`atlas.lock` with the six packages that it needs, and restores them under `dependencies/`, which
git never keeps (Article XI.3). Each version below is the one that the nimble file of its package
declares:

- `protobuf_serialization` 0.6.2, at `a671c6d497c7028ed7390b2d5a80c7b62138c586` of
  `https://github.com/status-im/nim-protobuf-serialization`, under Apache-2.0 or MIT.
- `faststreams` 0.6.0, at `5bdef9939b483435a61aa91a6422c1a9852127b4` of
  `https://github.com/status-im/nim-faststreams`, under Apache-2.0 or MIT.
- `serialization` 0.5.5, at `937a65c19fc49a5f79e2ecd89094d367b6ca0e1b` of
  `https://github.com/status-im/nim-serialization`, under Apache-2.0 or MIT.
- `stew` 0.6.5, at `29c11c7264289cc4c423f0e0662effbc5fdc6f61` of
  `https://github.com/status-im/nim-stew`, under Apache-2.0 or MIT.
- `results` 0.5.1, at `df8113dda4c2d74d460a8fa98252b0b771bf1f27` of
  `https://github.com/arnetheduck/nim-results`, under Apache-2.0 or MIT.
- `unittest2` 0.3.0, at `19701632b4f287b3012a5e435a9d829b0f66c605` of
  `https://github.com/status-im/nim-unittest2`, under MIT.
- `npeg` 1.3.0, at `409f6796d0e880b3f0222c964d1da7de6e450811` of `https://github.com/zevv/npeg`,
  under MIT.

Status Research & Development GmbH holds the copyright of the first five packages. Zahary
Karadjov and Ștefan Talpalaru hold that of `unittest2`, and Ico Doornekamp holds that of `npeg`.
Each licence asks that each copy keeps its notice. The repository holds no copy, so it gives no
notice here. A binary that ships, such as `binaries/suggester`, holds compiled code of these
packages, so it must carry their notices. Verified by hand with Atlas 0.14.7 on 2026-11-04:
`atlas changed` exits 0 against the lock, and the licence of each checkout says the above.

The lock keeps each line of the nimble file as a JSON string, with its indent and its escaped
quotes. So each line of the nimble file stays within 91 characters, and its copy fits the width
of 100 columns.

Nim 2.4.0 adds a check of the host name of a certificate to `std/asyncnet`. The async client of
`std/httpclient` then checks the certificate against the host that it dials. `suggester` opens its
sockets through that client, so `send` dials an https host without its one closing dot, as
`pinHost` holds it (Transport). Verified by `suites/test_exchanges.nim`, which holds the host that
the tunnel names. Verified by hand with Nim 2.4.0, 2026-11-04: where the client dials
`localhost.`, it refuses a leaf that names `localhost`. Nim 2.4.4 keeps that check, since its
`checkCertName` of `std/asyncnet` reads as in 2.4.0, by a diff of the two sources, 2026-12-17.

## Figures

Each figure below comes from an Intel Xeon at 2.10 GHz with four cores. The runs of each pair of
compilers alternate between Nim 2.2.12 and 2.4.0, so both share the load of the machine. The
machine runs at two speeds, and a process can change speed while it runs. So a figure of one
process can move by up to 1.6 times between runs. Measured on 2026-11-07, with each search call
pinned by `taskset` to each of the four cores in turn. A figure that names no compiler comes from
Nim 2.2.12, and one that names no build comes from a release build.

Only the size of the index as NIF and the time of the index were taken on 2.4.4, the pin. Each other
figure is unmeasured there (Article VII.6).

Each figure names its commit and its date. The figures of 2026-11-07 come from copies of the tree
outside it, and each reads the inputs of `4b5b9ff1`, byte for byte. Each one names its pair at
`c753a1e4`, taken in the same rounds. At that commit, this project read lojban through its own
copies of the modules of the parser.

The figures of 2026-11-08 come from copies of the tree at `9165708d`, where the parser renders by
dynamic programming. Each one names its pair at `6c4c4a0d`, the commit of `main` before it, taken
in the same rounds. Their runs alternate between the two commits. This project is the same at both,
byte for byte, and the source of the parser differs only in `lujvo.nim` and `tanru.nim`.

- **Umbrella of the parser.** On 2026-11-08, a probe that imports the umbrella and reads one word
  compiled in 2.79 s to 2.90 s on Nim 2.4.0, in debug. A probe that imports four modules of the
  parser alone compiled in 2.02 s to 2.53 s. Each took four runs, alternating, from an empty cache.
  At `6c4c4a0d`, they took 2.84 s to 3.27 s, and 2.12 s to 2.71 s.
- **Compile of the English index.** Each part of each lujvo line is found by binary search. On
  2026-11-08, `nim check app/tagger.nim` took 7.33 s and 6.89 s on 2.4.0, against 4.18 s and
  4.40 s on 2.2.12, from an empty cache. At `6c4c4a0d`, it took 7.16 s and 6.50 s on 2.4.0, against
  4.72 s and 3.92 s on 2.2.12.
  A copy that maps the whole list again for each part never finishes on either compiler. The
  compile-time VM stops it at its limit of 10,000,000 iterations, so that form is a trap, not a
  slower choice.
- **Release build.** On 2026-11-08, `nim c -f -d:release app/tagger.nim` took between 9.75 s and
  11.17 s on 2.4.0, against between 7.00 s and 7.57 s on 2.2.12, over three runs each. At
  `6c4c4a0d`, it took between 9.74 s and 10.39 s on 2.4.0, against between 6.76 s and 7.82 s on
  2.2.12.
- **Release build of `suggester`.** On 2026-11-08, `nim c -f -d:release -d:ssl app/suggester.nim`
  took 15.36 s and 16.13 s on 2.4.0, against 13.40 s and 14.66 s on 2.2.12, from an empty cache.
  The binary holds 2,172,608 bytes on 2.4.0, against 2,107,056 bytes on 2.2.12. At `6c4c4a0d`, the
  build took 17.61 s and 17.33 s on 2.4.0, against 13.16 s and 19.85 s on 2.2.12. Its binary held
  2,172,080 bytes on 2.4.0, against 2,106,520 bytes on 2.2.12.
- **Suites.** On 2026-11-08, `nim c -r -d:ssl -d:testing tests/test_suites.nim` compiled and ran
  every suite in 102.64 s and 100.06 s on 2.4.0, against 95.69 s and 87.42 s on 2.2.12. Each
  compiler ran it twice from an empty cache. The suite of `suggester` builds its own binary inside
  that time. At `6c4c4a0d`, the same runs took 94.54 s and 96.22 s on 2.4.0, against 83.98 s and
  86.74 s on 2.2.12.
- **Text given as tag.** A probe drew 200 random lujvo for each count of words, as `poolLujvo` of
  `suites/test_suggestions.nim` draws them with seed 0. It kept each lujvo of 64 bytes or fewer
  that reads as a tag, and drew again for each that it dropped. On 2026-11-08, over two runs,
  `readTagGiven` took 10.97 µs and 8.08 µs for six words, and 29.83 µs and 29.46 µs for 18. At
  `6c4c4a0d`, it took 10.37 µs and 8.51 µs for six words, and 32.53 µs and 35.72 µs for 18.
- **Report of text given.** Over the same lujvo, to list the gismu and write the report into a
  string took 1.156 µs and 0.763 µs for six words. For 18 words it took 1.953 µs and 2.813 µs. At
  `6c4c4a0d`, it took 1.159 µs and 1.399 µs for six words, and 1.880 µs and 1.715 µs for 18.
- **Render of a tag.** On 2026-11-08, `$` of six words of `bloti` took 13.8 µs to 16.7 µs over
  three runs. Each run kept the best of three calls. Seven words took 10.7 µs to 17.9 µs. At
  `6c4c4a0d`, the same took 2.2 ms to 3.6 ms, and 9.7 ms to 15.5 ms. Each word of `bloti`, `condi`
  and `rotsu` has four choices of rafsi, the most that a probe of the list found.
- **Render of a tag in debug.** Over the same runs, a debug build took 103.9 µs to 163.7 µs for six
  words, and 113.5 µs to 192.3 µs for seven. At `6c4c4a0d`, it took 17.9 ms to 25.1 ms, and
  78.9 ms to 82.4 ms.
- **Render of a long lujvo.** Each tag takes the first words of the reading of `TEXT_GIVEN_LONG`
  in `suites/test_suggestions.nim`, closed by `mlatu`, its last word. On 2026-11-08, over two
  runs, `$` took 32.0 µs and 30.8 µs for 11 words, then 21.8 µs and 21.3 µs for 12. Alone in its
  process, the whole tag of 18 words took 57.5 µs and 64.9 µs. At `6c4c4a0d`, 11 words took
  0.31 s and 0.26 s, and 12 words took 0.78 s and 0.78 s. There the kernel stopped the render of
  18 words for lack of memory, after 28.90 s and 30.54 s, at 13.3 GiB resident.
- **Reading of a long word.** `readTag` of `cizy` 128 times, then `ci'a`, reads 516 letters. On
  2026-11-08, over two runs, it took 1,169 µs and 1,241 µs after the renders of 11 and 12 words in
  the same process. Alone in its process, it took 1,827 µs and 1,773 µs. At `6c4c4a0d`, it took
  1,212 µs and 712 µs after the renders, and 1,351 µs and 1,777 µs alone.
- **Dot segments of a redirect.** For a location of 128 KiB of `/a` segments, `redirect` took 2 ms
  and 3 ms in release over two runs on 2026-10-30. A walk that slices its input took 4,828 ms and
  4,501 ms on the same input.
- **Search.** A seeded probe outside the tree wrote an index of 10,000 resources, each with one to
  eight random gismu. Each figure is the third least of six rounds, and each round keeps the least
  of 21 calls. On 2026-11-05 in release, `find` of three gismu at `b385c5e7` took 4.57 ms on 2.4.0
  and 5.00 ms on 2.2.12. The conjunction at `5da0aaf1` took 4.27 ms and 4.36 ms. A `find` that
  gathers the gismu of a resource for each term took 12.10 ms and 13.06 ms.
- **Search on 2026-11-07.** Over the same index, `find` at `ac664f8e` took 4.39 ms and 4.41 ms on
  2.2.12, in two sets. It took 4.23 ms and 4.21 ms on 2.4.0. At `c753a1e4`, it took 6.36 ms and
  5.88 ms on 2.2.12, and 4.05 ms and 4.98 ms on 2.4.0. The two speeds of the machine spread these
  figures wider than the two commits differ.
- **Search through `tagger`.** On 2026-11-05, over 21 runs on the same index, the least time of the
  whole `tagger find` was about 31 ms. At `b385c5e7` it rose by at most 1.2 ms against `5da0aaf1`.
  Its median moved inside the spread of the runs. Each of these read the form before NIF.
- **Size of the index as NIF.** A probe outside the tree wrote an index of 10,000 resources, each
  with one to eight random gismu, seed 0. The file holds 968,923 bytes as NIF, against 419,600 in
  the form before it, on 2026-12-24.
- **Time of the index.** Each figure of the table is the least time of 21 runs of `tagger`, over
  the sets of its day. It is in ms, in release on Nim 2.4.4. Each pair ran in turn, over an index of
  its own of 10,000 resources. So compare two rows only within one day. No run compared the flat
  list with the form before NIF.

  The pair of 2026-12-24 took two sets over the index above. The pair of 2026-12-27 took three sets
  over one drawn the same way, of 929,678 bytes. The pair of 2026-12-31 took three sets over one of
  933,758 bytes. There, each resource holds one to eight of 400 gismu.

| Program | Day | `show` of one resource | `find` of one gismu | `tag`, then `untag` |
| --- | --- | ---: | ---: | ---: |
| index where it changed, `961a7a52` | 2026-12-31 | 28.3 to 28.9 | 29.3 to 29.7 | 79.4 to 79.9 |
| index after each call, `5f677697` | 2026-12-31 | 30.4 to 30.7 | 35.6 to 35.9 | 79.2 to 81.5 |
| flat list of nodes, `1e7ca673` | 2026-12-27 | 35.0 to 37.9 | 39.2 to 41.6 | 92.1 to 101.1 |
| tree of nodes, `730fcb63` | 2026-12-27 | 58.3 to 58.8 | 63.1 to 64.5 | 138.5 to 150.8 |
| tree of nodes, `5e1ba01` | 2026-12-24 | 53.4 to 53.6 | 57.5 to 59.7 | 132.3 to 133.7 |
| form before NIF, `56d94f1` | 2026-12-24 | 22.8 to 22.9 | 27.1 to 27.7 | 56.1 to 58.9 |

- **The save of the index.** On 2026-12-31, `tag` took 2.6 ms at `34a8176a` and 3.2 ms at
  `8778615f`, over an index of 200 things. Over 10,000 things, it took 11.6 ms and 12.1 ms. Each is
  the middle one of 40 runs, in release on Nim 2.4.4, and the two programs ran in turn.
  - On 2027-01-02, `tag` and `untag` took 3.7 to 3.9 ms over 200 things with the save of `glazier`.
    With the save that this project had, they took 3.6 to 3.7 ms. The slowest took 5.3 to 6.9 ms and
    once 25 ms, against 5.1 to 6.3 ms. Each of the two runs took 300 of each act with each program,
    in turn, and each act changed the index of its program.
- **Runs at once.** The table gives the tags that stayed, of those that a run said it kept, on
  2026-12-31. Each cell is 50 rounds, in release on Nim 2.4.4, with one tag for each run. A round
  starts from no index, and in the last column from an index of the old folder.

| Program | 2 runs at once | 4 runs | 8 runs | 8 runs, old folder |
| --- | ---: | ---: | ---: | ---: |
| no turn, `34a8176a` | 98 of 99 | 165 of 175 | 315 of 348 | 328 of 361 |
| save that waits for the disk, no turn, `aa25541c` | 57 of 100 | 90 of 200 | 193 of 400 | - |
| file chosen before the turn, `a4c06af4` | 100 of 100 | 200 of 200 | 400 of 400 | 181 of 400 |
| file chosen inside the turn, `8778615f` | 100 of 100 | 200 of 200 | 400 of 400 | 400 of 400 |

- **Runs at once that fail.** Over an index of 400 things, 100 rounds of 8 runs ran in each of three
  sets on 2026-12-31. At `34a8176a`, 129, 144 and 149 of 800 runs were refused. The index was broken
  after one round of the first set and one of the second. At `8778615f`, one such set gave none of
  either.

## Open questions

- **How much the gloss helps on other texts.** The searches that show its gain are those that gave
  the lead. A trial on texts and searches that no run used has to show it. #1042 holds its plan and
  its rule. It costs about $1.40 at list price, and waits for credit on the key.
- **The bound that the prompt gives on the sum of the confidences.** It argues that a search holds
  three words at most, so the numbers of all tags stay well below 300. But one word can name several
  gismu, and 14 of 36 answers pass 300. The prompt could ask for a sum that is usually below 300.
  It also says "the word of the gismu", where it means the English keyword. Each change of the
  prompt needs a trial of its own, and its gain is unmeasured.
- **Gaps of the English search where no gloss helps.** Verified by hand with `binaries/tagger find`
  on 2026-10-31, over the thing with the tags that Suggestion names, as a person types them. `hole`
  leads only to lujvo meanings, such as `batke+kevna`, and never to `kevna` alone, so it does not
  find that thing. `grin`, `fantasy`, `novel`, `hatter` and `Cheshire` lead to nothing in the lists.
  A tag that came from a suggestion closes such a gap where its gloss holds the word, as `rabbit
  hole` does for `hole`. A query that holds such a term still shows what its other terms find (Index
  and search).
- **The cap of six words on text given.** The tool counts the words after `readTag`, so the cap
  saves only the list and the report of the gismu. For 18 words, these took 2.81 µs at most over
  four runs on Nim 2.2.12 (Figures). It refuses a lujvo of seven words or more, whose gismu the
  tool could print. To lift it would change no other path.
- **The 4-letter rafsi `brod`.** Five gismu share it, and CLL does not say which one it names. The
  reader refuses it as ambiguous. `brodi`, `brodo` and `brodu` have no short rafsi. So a tag
  that holds one of them before its head renders with `brod`, and does not read back.
- **Live replies of `openrouter`.** No run read a reply of 2xx from OpenRouter. The readers
  follow the documented shapes, and three replies of 401 to requests without a key, from
  2026-10-28. The project record does not name the service of each reply of 401. A run under
  `--record:` into its own directory records one once a key of OpenRouter exists.
- **The hits of the cache.** In the grid of Live replies, 115 of 120 requests read the system
  text from the cache. Those requests came within minutes of each other. No run measured the hits
  of requests that come hours apart.
- **How right a confidence is for real people.** It fits simulated searches on average (Confidences
  and searches). To measure it, count what people type to find a text that they kept.
- **Answers of the tag page through its host.** The form of the page reads whole through the
  Messages API. No run sent it through `sample` of the host, whose own settings are unknown.
- **Line ends of text from the page.** A text area gives no final line break. So a text posted
  through `--serve` misses an exchange that the command line recorded from a file that ends in
  one. A review of #1062 saw this with the garden text of the grid. A form also sends each line
  break as CR LF, which is assumed from the rules of HTML forms, and no run checked it. To
  normalise line ends before the hash would change the key of each recorded exchange.
- **The spread of Opus at `low` and of Haiku.** The grid of Live replies sent one request for
  each text to these configurations. So it does not show how far a second request can differ.
- **Fallback and the format of the answer.** It is unverified whether `fallbacks: "default"`
  keeps the format, the effort and the thinking on the fallback model.
- **Servers of plain `chat`.** No run tried a server of plain Chat Completions.
- **Title and textarea.** The reader reads their content as markup, where HTML reads it as text.
