# rictadni

The name `rictadni` is a lujvo of the tanru `tricu tadni`, tree and study. It means a
dendrologist, a person who studies trees. `tagger read rictadni` reads it as the tag `tricu+tadni`.
Each project of `bangu` takes the name of a role that tends trees, as
[the README of the domain](../README.md) says. This project is the dendrologist: it studies the
tree that `ricyso'o` builds for each tag.

A system that tags anything with lojban words and finds it again. A tag is a gismu or a lujvo.
The project `ricyso'o` reads each tag, and this project reduces it to the words of its tanru.

A search matches on its gismu. So a search for one gismu finds every thing whose tag holds that
gismu, alone or inside a lujvo. A search for a lujvo with a cmavo, such as `selci'a`, lists first
each thing whose tag holds it, net of the cmavo around it. So `selci'avei` comes first, but
`selselci'a` does not, because its two `se` cancel.

A search can also use an English word. The keywords of the gismu list and the glosses of the
lujvo list lead that word to gismu. It also finds a thing by the English that came with a suggested
tag. A word that finds nothing is read by another form of it, as `files` by `file`.

```text
$ tagger tag notes/plan.md notci datnyvei
notes/plan.md    notci datnyvei
$ tagger find vreji
`vreji` reads as tag `vreji`.
notes/plan.md    notci datnyvei
$ tagger find file
`file` reads as English: datni+vreji (file (incl. computers)), datni+vreji+liste (file directory).
notes/plan.md    notci datnyvei
```

In this example, four spaces stand for the tab that separates a name from its tags.

## Authority

The authority is The Complete Lojban Language (CLL), by John Woldemar Cowan, first edition, 1997.
This project reads each word through the project `ricyso'o`, which replicates the morphology
of chapters 3 and 4. It also folds a tanru by the rules of chapters 5, 7, 9, 12 and 15. This
project replicates the tag of 4.5 and 4.11 itself. It also replicates how a group in chapters 5,
12 and 15 changes a run of tanru units, which a search ranks by. The suites carry the names of
those chapters, and each assertion cites its section.

The word lists come from the Logical Language Group, which placed them in the public domain.
This project commits the English of the gismu list, and the whole lujvo list, as typed Nim
modules under `src/rictadni/lists/`. The words and rafsi of the gismu list stand in
`ricyso'o`, as the Architect ruled.

## Build and test

```sh
nim r koch check                                  # from repository root: every check
nim r koch test contributor/bangu/rictadni        # this project alone
nim r tools/build.nim tagger                      # from project root: build binaries/tagger
nim r tools/build.nim suggester                   # build binaries/suggester, with TLS
nim r tools/build.nim examples                    # write worked examples of suggester
nim r tools/build.nim lists                       # write both lists again from lojban-common
nim r tools/build.nim head                        # compare committed lists with lojban-common
nim r tools/build.nim page                        # build tag page into build/page/tagger.html
nim r tools/build.nim translations                # fetch text of Alice, for menu of tag page
nim r tools/build.nim drive                       # build tag page, run its suite and its guard
nim r tools/build.nim recount                     # write what the acts of the tag page cost
nim r tools/build.nim shot                        # take a screenshot of the tag page at work
```

The build needs the compiler that `rictadni.nimble` pins, and `libssl3`, because
`suggester` and the suites compile with TLS. The suites also run `curl`, and the command
`openssl`, which makes a test root for each run. They need `protoc` to compile. `suggester` needs
`ca-certificates` when it runs. The subcommands `lists` and `head` also need the Debian package
`lojban-common`, and `translations` needs `curl` too. The subcommand `system` declares all of them.

Every build also needs the Nim package `ricysoho`, at the commit that `atlas.lock` pins.
`suggester`, the subcommand `examples` and the suites also need the Nim package
`protobuf_serialization`, which the lock pins too. `nim r koch fetch-deps
contributor/bangu/rictadni` restores both under `dependencies/`, and `nim r koch test` does
so before it runs the suites.

## Use

`tagger` keeps its index in one text file. The option `--index:<path>` names it. Otherwise the
variable `RICTADNI_INDEX` names it, and otherwise it is `rictadni/index` under the data
directory of the user. The tagger still reads the names that it had before the rename. It reads
`LOJBAN_TAGGER_INDEX` where `RICTADNI_INDEX` is unset or empty, and `lojban_tagger/index` where
the new folder holds no index. The first change writes the new folder, and the old file stays as
it is.

- `tag <name> <word>...` adds tags to a thing. A path, a URL or a title is a name.
- `tag <name> -` adds each suggestion that `suggester --nif` prints, and keeps its gloss and its
  confidence.
- `untag <name> <word>...` removes tags.
- `find <term>...` prints each thing that any term finds. The things that meet every term come
  first, then the things that meet one term fewer, and so on. Things that meet the same number of
  terms keep the rank of a lujvo with a cmavo, then the order of the index. A term is a gismu, a
  lujvo or an English word.
  - An English word finds a thing by the gismu that the lists give for it, or by the gloss of a
    suggestion. A word that finds nothing so is read by another form: `files` by `file`, and `file`
    by a gloss with `files`.
  - The report names each such word, and each term that finds nothing.
- `show [<name>]` prints things with their tags.
- `read <word>...` explains a word: its rafsi, its gismu, its preferred form and its English.

The index file is a text of the NIF data format, which the other Lojban projects also read and
write. Two lines of header come first. Then each line holds one thing: its name, then each tag, with
the gloss and the confidence of the suggestion that it came from:

```
(.nif27)
(.lang "rictadni-1")
(dacti "notes/plan.md" (tcita "notci" "memo" 40) (tcita "datni+vreji"))
```

A tag that a person typed has neither. NIF escapes an apostrophe, a bracket and a few other
characters of a name, so `Alice's` reads `Alice\27s` in the file. The tagger still reads an index
file of the form before NIF, and the first change writes it as NIF. A tagger before version 0.2.0
cannot read the file after that. Nor can a tagger before version 0.15.0 read a file with a gloss.

If the system cannot save a change, as on a full disk, the tool says why and exits 1. The old index
then stays whole, or the tool names the file that holds the new one whole. Runs that change one
index at the same time take turns, so each keeps the tags of the others.

The flag `--nif` before the subcommand prints the things in that same form, as
`tagger --nif find vreji`. What `find` prints is no index file, since it puts the best match first,
and the file holds names in order. Without the flag, `tagger` prints a line for each thing, with a
tab after the name, and with no gloss and no confidence.

## Suggest

`suggester` asks a language model service for the tags of a text, or of the page at a URL. Each
tag is a gismu that a person might search by to find the text again, even a person who forgets
its title. The model decides how many tags a text needs, and puts the most likely search first.
The tool reads at most the first 32 elements of the answer, and prints each gismu on its own line:

```sh
tagger tag notes/plan.md $(binaries/suggester - < notes/plan.md)
page=https://www.gutenberg.org/ebooks/11
tagger tag "$page" $(binaries/suggester "$page")
binaries/suggester --nif "$page" | tagger tag "$page" -  # each tag with its gloss and confidence
```

The last form is the best one for a later search. It keeps the gloss, so `wind` finds a page that
the model tagged `brife`, whose keyword is breeze. A tag that the page holds already stays as it is.
To give it a gloss, remove it with `untag` first.

The command substitution has no quotes, so the shell splits the lines into words. A gismu has
five letters, so no space and no glob character can enter. If you want fewer tags, cut the list,
for example with `binaries/suggester "$page" | head -n 10`.

The argument `-` reads the text from standard input. Use it for a long or private text, because
every user of the machine can read the command line of a process.

The tool asks for a confidence of each gismu, from 1% to 95%. It is how many of 100 searches for the
text name that gismu, as the model judges it. One answer states 17% on average, and 13% of the
searches that another model played name the gismu. The report gives the confidence, and so does
`--nif`, which prints the suggestions in a form for programs:

```sh
binaries/suggester --nif - < notes/plan.md
```

The output is a text of the NIF data format, which the other Lojban projects also read and write:

```
(.nif27)
(.lang "rictadni-1")
(stidi "cukta" "book" 45)
(stidi "ractu" "rabbit")
```

The first two lines name the format and its version. Each line after them holds one gismu, its gloss
and its confidence. The number is absent where the model gave no whole percent from 1 to 99. If the
tool keeps no gismu, it prints nothing.

The model answers with a list. The tool checks each element of that list against the gismu list.
It drops an element that is not one of those gismu, such as a lujvo, a cmavo or an unknown word.
It also drops a gismu that an earlier element gave. The report names each dropped element by its
position, and the tool keeps the rest. If the tool keeps no gismu, it exits 1.

A text of at most 64 bytes that reads as a tag of at most six words asks no service, and needs no
key. The tool then prints the gismu of that tag, and leaves out its cmavo.

Usage: `suggester [--record:<directory>|--replay:<directory>] [--nif] [--] <text>...|<url>|-`, or
`suggester [--record:<directory>|--replay:<directory>] --serve[:<port>]` for the tag page.

Before `--`, a word that starts with `-` and is no flag is a usage error, wherever it stands. So
a mistyped flag never sends a paid request. Put `--` before a text that holds such a word.

| Variable | Default | Effect |
|---|---|---|
| `RICTADNI_SERVICE` | `claude` | `claude`, `openrouter`, or `chat` for another server |
| `RICTADNI_ENDPOINT` | the URL of the service | `chat` needs one |
| `RICTADNI_MODEL` | `claude-sonnet-5-5`, or `anthropic/claude-sonnet-5.5` | `chat` needs one |
| `RICTADNI_EFFORT` | `xhigh`, none for `chat` | `low`, `medium`, `high`, `xhigh` or `max` |
| `RICTADNI_API_KEY` | none | The key, read first |
| `RICTADNI_WORKSPACE` | none | Workspace ID for a key that no workspace scopes |

Each variable still reads under its name before the rename, as `LOJBAN_TAGGER_MODEL` for
`RICTADNI_MODEL`, where the variable of the new name is unset or empty.

**You can keep four of these settings in a file.** It is `rictadni/settings.nif` in the folder of
your configuration, as `~/.config`, or the file that `RICTADNI_SETTINGS` names. It is a text of the
NIF data format, and a comment stands between two `#`:

```
(rictadni 1
  (service openrouter)
  (model "anthropic/claude-opus-5.5")  # best for poems #
  (effort high)
  (port 9000)
)
```

- Each line is optional, and a variable goes before the file. If a variable names another service
  than the file, the model of the file stays out.
- `port` is the port of `--serve`, where the flag names none.
- If one line cannot be read, the tool names it and exits 2, and sends nothing. The tool does not
  check the name of a model, so the service refuses a mistyped one.
- The file names no key, no endpoint, no workspace and no path. So you can give it away.
- **A file of somebody else still chooses the service,** and so where your text and your key go. The
  tool refuses a key of Anthropic for OpenRouter, and the other way round, by how the key opens.

Where `RICTADNI_API_KEY` and `LOJBAN_TAGGER_API_KEY` are both unset, `claude` reads
`ANTHROPIC_API_KEY`, and `openrouter` reads `OPENROUTER_API_KEY`. Each reads that name only for
the host of its default endpoint. So a key that you set for other tools never goes to another
host. The report names the variable that it read, and never the key. Put the key in the
environment, never on the command line.

Get a Claude key at `https://platform.claude.com/settings/keys`, and scope it to one workspace
when you create it. Otherwise, set `RICTADNI_WORKSPACE` to the ID of the workspace, which
starts with `wrkspc_`. Get an OpenRouter key at `https://openrouter.ai/settings/keys`.

The tool reads `https_proxy`, `HTTPS_PROXY`, `http_proxy`, `no_proxy` and `NO_PROXY` as curl
reads them, and a proxy with no port takes port 1080. A proxy with no scheme takes `http://`, and
a proxy with a scheme must use `http://`. For an https URL, the proxy must hold no user name or
password. The client would also send them to the host behind the proxy.

- `--record:<directory>` writes each reply to a file. A later run replays a page reply of 2xx or
  3xx, and a service reply that holds an answer of the model. It sends other requests again, such
  as a refusal or an error that the service reports.
- `--replay:<directory>` reads every reply from files. It needs no key and no network.
- An exchange file holds the text and the reply, so the tool makes the directory with mode 0700,
  and writes each file with mode 0600. It refuses a directory that every user may write, such as
  `/tmp`, and a link at the path of an exchange file.
- An exchange holds its endpoint too, so it replays only for that endpoint.
- `nim r tools/build.nim examples` writes worked examples to `build/examples/`, and prints the
  command that replays each one. Their replies are documented shapes, not live replies.

### Exchange files

An exchange file holds one request and its reply. It starts with a frame of 28 bytes: the line
`rictadni exchange 2`, then the length and the CRC-32C of the message, in four bytes each.
The message follows, in the Protocol Buffers format that `app/exchanges.proto` gives. The tool
checks the frame before it reads the message, so it refuses a file that is cut or changed. A
file written before the rename opens with `lojban_tagger exchange 2`, in a frame of 33 bytes, and
the tool still reads it.

To read a file, give its message to `protoc`. Run this command from the folder of the project:

```sh
tail -c +29 build/examples/390a130dbd59a40f.exchange |
  protoc --decode=rictadni.Exchange app/exchanges.proto
```

The command prints the first hop of the example `page` as text. `app/exchanges_example.txtpb`
holds the same text. `head -n 1` prints the line that names the format.

## Pages

| Page | State | What it shows |
| --- | --- | --- |
| [rictadni][home] ![][home.svg] | tool | tags on any text or file, in Lojban words that find it |

[home]: https://claude.ai/artifact/VCrXVVid41EzZSx67N9SCr
[home.svg]: pages/pictures/rictadni.svg
[shot]: shot.png

The project has one page, so this page is its home page too. The tag page tries each function of the
project. It tags a thing, reads each tag, and finds tagged things by a gismu, a lujvo or an English
word. It also asks for the gismu that a person might search by to find a text.

It takes the style that every Lojban page here shares, from [`ricyso'o`](../ricysoho/README.md).
The text stays in front, in the whole width of the window. A card of the word chosen comes out at
the right edge, and hides once you close it. `Alt+W` lets the text run on behind the card, or wraps
it beside the card. `/` or `Ctrl+K` opens the menu, which finds things and holds each other act.

`Ctrl+Z` takes the last change of the tags back, and `Ctrl+Shift+Z` does it again. The tags stay in
the storage of your browser, and the menu copies the command that tags the same thing for `tagger`.

The field of the menu also takes a line that names an act: `tag cukta`, `untag cukta`, `read cukta`,
`open notes/text.md`, `find book` or `sample kits`. `times on` or `effort high` changes a setting.
The menu says what a line will do, and `Enter` does it.

*Settings* in the menu shows the text that holds your settings and your keys. Change it there, or
save it as a file and open it again. `(key "F2" (tag "cukta"))` gives a key to an act. `suggester`
reads the same file, so save it as `~/.config/rictadni/settings.nif` to use it there too. A file
with no `key` line leaves this page with no keys, and the buttons still work.

The menu also holds samples: Lojban texts that every page here shares. Open one, and it comes in
front as a thing of its name, with its text. The fifth, Alice, comes only after you run the
subcommand `translations`, because this repository holds no copy of that translation.

`Alt+L`, or the microphone in the bar, lets you speak. Say a line of the menu, as `find book`, or
the words of a button, as `keep all`. `take two` takes the second row of a list, or the second
answer to a question. `sample` lists the samples. `write` puts what you say into the text, until you
say `done`, and `scratch that` takes a line back. Your browser can send your voice to its maker.

Three keys can reach all of the page, once somebody writes them in *Settings*: `(key "F2" (next))`,
`(key "F3" (take))` and `(key "F4" (leave))`. `next` goes to the next control, and `take` presses
it. In a field, `take` opens letters to choose from, and gismu or names that they begin.

`Alt+P` shows what each act costs, split by what took the time, with the wait for Claude apart.
`Try sizes` shows how that time grows with the index and with the text, the slowest of three runs
first.

It has two front ends, which share one source, `pages/tagger.html`:

- **On your machine.** Build the page, then serve it from the project folder:

  ```sh
  nim r tools/build.nim page
  binaries/suggester --serve
  ```

  Open `http://127.0.0.1:8461/`. The form sends each text to `suggester` itself, with your key and
  your settings. The page then shows each gismu with its confidence, and the menu holds the
  report.

  `--serve:<port>` or the file of settings takes another port. `RICTADNI_PAGE` names another built
  page. The server answers only requests of its own host and origin, and no other site may frame
  it. It has no token, so each user of your machine can spend your key through it.
- **As an Artifact on claude.ai.** Only its owner can open the published page, which the table above
  links. It asks Opus 5.5 at effort `high` through the Claude usage of the viewer, and needs no key.

Both front ends read each answer with the reader of `suggester`, compiled to JavaScript for the
page. They also run each act with the subcommands of `tagger`, compiled the same way.

## Status

The tag page serves on your machine, and a suite posts a text to it and reads the report back.
`nim r tools/build.nim drive` runs a suite of the page in Chromium, which drives each function
through the events of the page. Its Artifact has not asked Claude live yet. Its prompt has, through
the Messages API: on 2027-01-01, its reader took each of 42 answers of Opus at `high`.

The tags, the index, the search and the command line work, and the suites hold them to CLL. They
read each word through `ricyso'o`.

`suggester` works on recorded replies. On 2026-10-31, it read a live page,
`https://www.gutenberg.org/ebooks/11`, through the HTTP proxy of a sandbox with TLS. On
2026-11-26, it read one live reply of the Messages API through the proxy of a cloud sandbox. A
text of 125 bytes gave 14 gismu, and the replay of that exchange file gave the same 14. On
2027-01-01, it read 36 live answers under the present prompt, each with a confidence for each gismu.
Nothing here has been read line by line by a human.
