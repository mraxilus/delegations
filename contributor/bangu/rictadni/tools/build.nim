## Answer each subcommand of this project: `nim r tools/build.nim <command>`, from its directory.
##
##   |--------------|-------------------------------------------------------------------------|
##   | Command      | Effect                                                                  |
##   |--------------|-------------------------------------------------------------------------|
##   | lists        | read `gismu.txt` and `lujvo.txt` lojban-common installs, check each     |
##   |              | digest against its pin, and write both typed modules under `src/`       |
##   | head         | read both lists again and compare digest and rendered module with what  |
##   |              | is committed; exit 1 where either differs, i.e. Debian moved list       |
##   | tagger       | compile `app/tagger.nim`, in release mode, to `binaries/tagger`         |
##   | suggester    | compile `app/suggester.nim`, in release mode with TLS, to               |
##   |              | `binaries/suggester`                                                    |
##   | examples     | write worked examples of `suggester` as exchange files under            |
##   |              | `build/examples/`, and print command replaying each                     |
##   | page         | build tag page into `build/page/tagger.html` (`tools/page.nim`)         |
##   | translations | fetch text of Alice, which git holds no copy of, for menu of page       |
##   | drive        | build tag page, run its suite, hold its acts to what they cost, and     |
##   |              | collect what it draws in Chromium; write                                |
##   |              | `build/font-faces/written.json`, which `koch drive` judges              |
##   | recount      | build tag page, and write what its acts cost to `tests/costs_page.nim`, |
##   |              | which `drive` holds page to                                             |
##   | shot         | build tag page, and write screenshot of it at work to                   |
##   |              | `build/page/shot.png`, for card of page of domain                       |
##   | system       | print packages subcommands, `suggester` and suites need, one per line:  |
##   |              | `openssl` and `protoc` commands among them, which `test_exchanges` runs |
##   |--------------|-------------------------------------------------------------------------|
##   Exit: 0 done, 1 command failed or lists differ, 2 usage error.
##
##   `head` is subcommand CONTRIBUTOR.md gives check against outside reference that moves.
##   Package can carry new list with no commit here, and no merge waits on it.
##   Sibling: `lists` and `head` of `ricysoho/tools/build.nim` take same steps over lists of parser.
##   Both read same sources by same pins (`tools/lists.nim`).
##   Each build script renders and watches lists of its own project, and exports no subcommand.
##   So steps stand in both, here in `tools/lists.nim` (II.9).
##   Copy takes fix of original when pin of `ricysoho` moves.
##   Rejected: reading lists at compile time from package directory.
##   That would make every build need package.
##   List changes seldom, so committed copy serves every build and `head` watches upstream.
##   `head` holds no check of language model service.
##   CI gives project jobs no secret, and live call would cost money every day.
##   `lists`, `head`, `examples`, `page`, `drive`, `recount` and `shot` run as own programs, so
##       build script imports no package:
##     `koch list-packages` compiles and runs build script before Atlas restores any.
##     CI installs what `system` prints (`suites/test_build.nim`).
##   Cost: build script runs from project directory, since every path here is relative to it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc]


const  #  Fix usage, system packages, and binaries of `tagger` and `suggester`.
  USAGE = "Usage: nim r tools/build.nim <lists|head|tagger|suggester|examples|page|" &
      "translations|drive|recount|shot|system>\n"
    ## Hold text printed on usage error.
  PATH_TAGGER = "binaries" / "tagger"
    ## Hold binary `tagger` compiles to; root `.gitignore` covers it.
  PATH_SUGGESTER = "binaries" / "suggester"  ## Hold binary `suggester` compiles to; git ignores it.
  SYSTEM = [
    ("lojban-common", "word lists of Logical Language Group, which `lists` and `head` read"),
    ("coreutils", "`sha256sum`, which `lists` and `head` check each list's digest with, and " &
        "programs that false Chromium of `test_drive` runs"),
    ("curl", "fetches text of Alice for `translations`, and posts for Chromium of `test_drive`"),
    ("libssl3", "TLS of `std/httpclient` under `-d:ssl`; `suggester` loads it when it starts"),
    ("ca-certificates", "roots `suggester` checks services and pages against"),
    ("openssl", "command `test_exchanges` makes test root and leaves with, at run time"),
    ("protobuf-compiler", "`protoc`, which `test_exchanges` encodes text format file with"),
    ("util-linux", "`setpriv`, which ends browser of guard with it (`tallier`)"),
    ("unzip", "unpacks Chromium of store, which `drive` runs tag page in"),
    ("libbrotli1", "`koch drive` reads `woff2` font face of tag page through it"),
  ]
    ## Hold packages subcommands, `suggester` and suites need, each with reason (Article II.8).
    ##   `system` prints names alone.



#[ Subcommands ]#

proc compileTagger(): int =
  ## Compile `tagger` in release mode; exit code of compiler.
  let command = "nim c --hints:off -d:release -o:" & quoteShell(PATH_TAGGER) & " app/tagger.nim"
  result = execCmd(command)
  if result == 0: echo PATH_TAGGER


proc compileSuggester(): int =
  ## Compile `suggester` in release mode with TLS; exit code of compiler. Sibling of compile
  ##   command in `tests/suites/test_suggester.nim`, which builds without release (II.9).
  let command = "nim c --hints:off -d:release -d:ssl -o:" & quoteShell(PATH_SUGGESTER) &
      " app/suggester.nim"
  result = execCmd(command)
  if result == 0: echo PATH_SUGGESTER


proc main(): int =
  ## Dispatch command named as first argument.
  if paramCount() != 1:
    stderr.write USAGE
    return 2
  case paramStr(1)
  of "lists": execCmd("nim r --hints:off tools/lists.nim lists")
  of "head": execCmd("nim r --hints:off tools/lists.nim head")
  of "tagger": compileTagger()
  of "suggester": compileSuggester()
  of "examples": execCmd("nim r --hints:off tools/examples.nim")
  of "page": execCmd("nim r --hints:off tools/page.nim page")
  of "translations": execCmd("nim r --hints:off tools/page.nim translations")
  of "drive": execCmd("nim r --hints:off tools/page.nim drive")
  of "recount": execCmd("nim r --hints:off tools/page.nim recount")
  of "shot": execCmd("nim r --hints:off tools/page.nim shot")
  of "system":
    for (name, _) in SYSTEM: echo name
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()
