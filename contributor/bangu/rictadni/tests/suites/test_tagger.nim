## Drive built `tagger` through real index file, environment and streams.
##   Suite compiles `app/tagger.nim`, then drives binary it built, so verdict holds for that build
##       (IX.5-6).
##   CLL covers no binary, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   Binary, index files and compiler cache live in fresh directory under `getTempDir`.
##   It is named by fixed prefix and process, and removed at end.
##   Environment reaches binary as shell prefix, never through `putEnv`.
##   So process running suite keeps environment it started with.
##   Standard error goes to file, so output and report are read apart.
##   Index file written by binary is compared with `toNif` of index expected, byte for byte.
##   So writer is checked through file, not through `run`.
##   Cost: compile of `tagger` with fresh cache adds seconds to every run of suite.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, osproc, posix, sequtils, strutils, unittest]

import ricysoho

import ../../app/saves
import ../../src/rictadni/[commands, index, nif, suggestions, tags]


type  #  Define one run of `tagger`.
  Answer = object  ## Define what one run of `tagger` prints and exits with.
    output: string  ## Hold standard output.
    report: string  ## Hold standard error.
    code: int  ## Exit code.

const  #  Fix temporary prefix, environment names and build of suite.
  PREFIX_DIRECTORY = "rictadni_suite_tagger_"  ## Hold opening of temporary directory name.
  KEY_INDEX = "RICTADNI_INDEX"  ## Hold environment name `app/tagger.nim` reads index path from.
  KEY_INDEX_OLD = "LOJBAN_TAGGER_INDEX"
    ## Name `app/tagger.nim` reads where `KEY_INDEX` is unset: name before rename (#946).
  NIM = getCurrentCompilerExe()  ## Hold compiler building suite, which builds `tagger` too.
  PATH_APP = currentSourcePath().parentDir.parentDir.parentDir / "app" / "tagger.nim"
    ## Hold source of `tagger`, found from this file.
  COUNT_LINES_BLOCKING = 8_000
    ## Count lines of suggestions that fill pipe past what it holds, so its writer waits for reader.
  COUNTS_BOUNDED = [80, 400]
    ## Count things of index that disk refuses: under 4,096 bytes, which C library holds back until
    ##   file is closed, and past them.
  COUNT_RUNS_AT_ONCE = 8  ## Count runs that change one index at once.


proc runTaggerUnder(binary, prefix: string; arguments: openArray[string]): Answer =
  ## Run `tagger` under shell prefix, as `env -u NAME KEY=value`; output and report read apart.
  let
    path_report = binary.parentDir / "report"
    command = prefix & " " & (@[binary] & @arguments).map(quoteShell).join(" ") & " 2>" &
        quoteShell(path_report)
    (output, code) = execCmdEx(command, options = {poUsePath})
  Answer(output: output, report: readFile(path_report), code: code)


proc runTagger(binary, path_index: string; arguments: openArray[string]): Answer =
  ## Run `tagger` with `KEY_INDEX` naming `path_index`; output and report read apart.
  binary.runTaggerUnder(KEY_INDEX & "=" & quoteShell(path_index), arguments)


proc runTaggerBounded(binary, path_index: string; arguments: openArray[string]): Answer =
  ## Run `tagger` as `runTagger` does, while system refuses each byte of file past first ones.
  ##   Bound is one block of `ulimit`, i.e. 512 bytes, or 1,024 in some shells.
  ##   Signal that system sends past bound is ignored, so write is refused as full disk refuses it.
  ##   Report stays below bound, since it goes to file too.
  let limited = "sh -c " & quoteShell("trap '' XFSZ; ulimit -f 1; exec \"$0\" \"$@\"")
  binary.runTaggerUnder(
    "env " & KEY_INDEX & "=" & quoteShell(path_index) & " " & limited, arguments
  )


func toIndex(rows: openArray[(string, seq[string])]): Index =
  ## Build index tagging each name with each word, read as tag.
  for (name, words) in rows: result.addTags(name, words.mapIt(it.readTag.tag))



suite "Internal: Tagger":
  let
    directory = getTempDir() / (PREFIX_DIRECTORY & $getCurrentProcessId())
    binary = directory / "tagger"
  removeDir(directory)
  createDir(directory)
  let (output_compile, code_compile) = execCmdEx(
    quoteShell(NIM) & " c --hints:off --nimcache:" & quoteShell(directory / "cache") & " -o:" &
    quoteShell(binary) & " " & quoteShell(PATH_APP),
  )


  test "binary builds from `app/tagger.nim`":
    checkpoint output_compile
    check code_compile == 0  # one command rebuilds, then drives
    check fileExists(binary)  # binary written where asked


  test "tag writes index file, which find reads back by gismu and by English":
    let
      path = directory / "tagging" / "index"  # directory made by first write
      first = runTagger(binary, path, ["tag", "notes/plan.md", "datni", "vreji"])
    check first.code == 0 and first.report == ""  # done, nothing to report
    check first.output == "notes/plan.md\tdatni vreji\n"  # resource line printed
    check readFile(path) ==
        toIndex([("notes/plan.md", @["datni", "vreji"])]).toNif  # written text of index
    let second = runTagger(binary, path, ["tag", "notes/plan.md", "datnyvei"])
    check second.output == "notes/plan.md\tdatni vreji datnyvei\n"  # tag added to file read
    check runTagger(binary, path, ["tag", "photo", "pixra"]).code == 0  # second resource
    check readFile(path) == toIndex([
      ("notes/plan.md", @["datni", "vreji", "datnyvei"]),
      ("photo", @["pixra"]),
    ]).toNif  # file holds what each run added, written text of index
    check not fileExists(path.parentDir / "glazier_1.part")  # second file took place of index
    let gismu = runTagger(binary, path, ["find", "vreji"])
    check gismu.code == 0 and gismu.output == "notes/plan.md\tdatni vreji datnyvei\n"  # gismu
    check gismu.report == "`vreji` reads as tag `vreji`.\n"  # report on standard error
    let english = runTagger(binary, path, ["find", "file"])
    check english.code == 0 and english.output == gismu.output  # English of gloss finds it
    check english.report.startsWith("`file` reads as English: ")  # term read as English
    let none = runTagger(binary, path, ["find", "gerku"])
    check none.code == 1 and none.output == ""  # nothing found exits 1


  test "untag rewrites index file, and resource left with no tag leaves it":
    let path = directory / "untagging"
    writeFile(path, toIndex([("notes", @["datni", "datnyvei"]), ("photo", @["pixra"])]).toNif)
    let first = runTagger(binary, path, ["untag", "notes", "datni"])
    check first.code == 0 and first.output == "notes\tdatnyvei\n"  # tag left printed
    check readFile(path) ==
        toIndex([("notes", @["datnyvei"]), ("photo", @["pixra"])]).toNif  # tag gone from file
    let last = runTagger(binary, path, ["untag", "notes", "datnyvreji"])
    check last.code == 0 and last.output == ""  # last tag, by other spelling, takes resource
    check readFile(path) == toIndex([("photo", @["pixra"])]).toNif  # resource gone from file
    check runTagger(binary, path, ["show"]).output == "photo\tpixra\n"  # show reads file
    let missing = runTagger(binary, path, ["show", "notes"])
    check missing.code == 1  # resource gone, so show refuses it
    check missing.report == "Resource should be in index; got `notes`.\n"  # report names it


  test "change that disk refuses exits 1, says why, and leaves index whole":
    # Found on 2026-12-31: on full disk, `tag` printed its line, exited 0 and left empty index.
    #   System refuses bytes past bound here, as full disk does.
    let folder = directory / "full"
    for count in COUNTS_BOUNDED:
      let path = folder / "index"
      createDir(folder)
      writeFile(path, toIndex(toSeq(1..count).mapIt(("notes" & $it, @["datni"]))).toNif)
      let before = readFile(path)
      check (before.len < 4_096) == (count == COUNTS_BOUNDED[0])  # each side of what is held back
      for arguments in [@["tag", "photo", "pixra"], @["untag", "notes1", "datni"]]:
        let refused = binary.runTaggerBounded(path, arguments)
        checkpoint $count & " things, " & $arguments
        check refused.code == 1 and refused.output == ""  # nothing says that change was kept
        check refused.report == path & ": Index should take its change whole; got `File too " &
            "large`. It stays as it was.\n"
        check readFile(path) == before  # every tag kept
        check walkDir(folder).toSeq.mapIt(it.path) == @[path]  # nothing left beside
      removeDir(folder)


  test "answer that standard output refuses exits 1 and says why":
    # Found on 2026-12-31: `tagger show > copy` on full disk cut copy and exited 0.
    let
      path = directory / "shown"
      copy = directory / "copy"
      rows = toSeq(1..COUNTS_BOUNDED[0]).mapIt(("notes" & $it, @["datni"]))
    writeFile(path, toIndex(rows).toNif)
    let
      whole = runTagger(binary, path, ["show"])
      line = "env " & KEY_INDEX & "=" & quoteShell(path) & " sh -c " & quoteShell(
        "trap '' XFSZ; ulimit -f 1; exec \"$0\" show >" & quoteShell(copy)
      )
      cut = binary.runTaggerUnder(line, [])
    check whole.code == 0 and whole.output.len in 1_025..4_095  # past bound, and held back whole
    check cut.code == 1
    check cut.report == "Answer should reach standard output whole; got `File too large`.\n"
    check readFile(copy).len < whole.output.len  # so copy is cut, and person was told


  test "change keeps rights of index, and link that names it, and refuses pipe":
    # Found on 2026-12-31: index of rights 0600 took 0644, link turned into file, and so did pipe.
    let
      folder = directory / "kept"
      (path, named) = (folder / "index", folder / "named")
    createDir(folder)
    writeFile(named, toIndex([("notes", @["datni"])]).toNif)
    setFilePermissions(named, {fpUserRead, fpUserWrite})
    createSymlink("named", path)
    check runTagger(binary, path, ["tag", "photo", "pixra"]).code == 0
    check path.symlinkExists  # link stands
    check readFile(named) == toIndex([("notes", @["datni"]), ("photo", @["pixra"])]).toNif
    check named.getFilePermissions == {fpUserRead, fpUserWrite}  # others still read nothing
    check walkDir(folder).toSeq.len == 2  # link and file alone

    # Give pipe as index, which rename would replace, as it would `/dev/null`.
    let pipe = folder / "pipe"
    check execCmd("mkfifo " & quoteShell(pipe)) == 0
    let refused = runTagger(binary, pipe, ["tag", "photo", "pixra"])
    check refused.code == 1 and refused.output == ""
    check refused.report == pipe & ": Index should take its change whole; got `Not a plain " &
        "file`. It stays as it was.\n"
    check pipe.getFileInfo.isSpecial  # pipe stands


  test "runs that change index at once each keep what every other one changed":
    # Found on 2026-12-31: of 8 runs at once, one in six was refused, and tags of others were lost.
    let
      folder = directory / "at_once"
      path = folder / "index"
      rows = toSeq(1..COUNTS_BOUNDED[1]).mapIt(("notes" & $it, @["datni"]))
    createDir(folder)
    writeFile(path, toIndex(rows).toNif)
    let answers = execProcesses(
      toSeq(1..COUNT_RUNS_AT_ONCE).mapIt("env " & KEY_INDEX & "=" & quoteShell(path) & " " &
          quoteShell(binary) & " tag photo" & $it & " pixra >/dev/null"),
      n = COUNT_RUNS_AT_ONCE,
    )
    check answers == 0  # none is refused
    check readFile(path) == toIndex(rows & toSeq(1..COUNT_RUNS_AT_ONCE).mapIt(
        ("photo" & $it, @["pixra"]))).toNif  # each change, in one whole file
    check walkDir(folder).toSeq.mapIt(it.path) == @[path]  # nothing left beside


  test "runs at once that start from folder before rename each keep what every other one changed":
    # Found in review of #2178, 2026-12-31: each run chose file to read before its turn.
    #   So it read old folder again, though other run had written new one, and lost its tag.
    let
      data = directory / "data_at_once"
      path_old = data / "lojban_tagger" / "index"
      prefix = "env -u " & KEY_INDEX & " -u " & KEY_INDEX_OLD & " XDG_DATA_HOME=" &
          quoteShell(data) & " " & quoteShell(binary)
    createDir(path_old.parentDir)
    writeFile(path_old, toIndex([("notes", @["datni"])]).toNif)
    check execProcesses(
      toSeq(1..COUNT_RUNS_AT_ONCE).mapIt(prefix & " tag photo" & $it & " pixra >/dev/null"),
      n = COUNT_RUNS_AT_ONCE,
    ) == 0
    check readFile(data / "rictadni" / "index") == toIndex(@[("notes", @["datni"])] &
        toSeq(1..COUNT_RUNS_AT_ONCE).mapIt(("photo" & $it, @["pixra"]))).toNif


  test "change that nobody reads answer of holds no other change up":
    # Found in review of #2178, 2026-12-31: turn lasted until answer was printed.
    # Pipe is full before first run, so that run waits to print until it is ended.
    let
      folder = directory / "unread_answer"
      (path, pipe) = (folder / "index", folder / "pipe")
    createDir(folder)
    check mkfifo(cstring(pipe), Mode(0o600)) == 0
    let handle = posix.open(cstring(pipe), O_NONBLOCK or O_RDWR)
    var filler: array[4_096, char]
    for size in [filler.len, 1]:  # last byte that pipe takes goes in too
      while posix.write(handle, addr filler[0], size) > 0: discard
    let child = startProcess(
      "exec env " & KEY_INDEX & "=" & quoteShell(path) & " " & quoteShell(binary) &
          " tag first pixra >" & quoteShell(pipe),
      options = {poEvalCommand},
    )
    while child.running and not path.fileExists: discard  # First change is saved in few ms.
    check runTagger(binary, path, ["tag", "second", "pixra"]) ==
        Answer(output: "second\tpixra\n")  # other one waits for no reader
    check child.running  # first run waits still
    child.terminate
    discard child.waitForExit
    child.close
    discard posix.close(handle)
    check readFile(path) == toIndex([("first", @["pixra"]), ("second", @["pixra"])]).toNif


  test "subcommand that changes nothing waits for no turn":
    let
      folder = directory / "held"
      path = folder / "index"
    createDir(folder)
    writeFile(path, toIndex([("notes", @["datni"])]).toNif)
    let turn = waitTurn(path)  # as other run that changes index
    for arguments in [@["show"], @["find", "datni"], @["read", "datni"]]:
      checkpoint $arguments
      check runTagger(binary, path, arguments).code == 0
    turn.endTurn


  test "index under folder that cannot be made exits 1 and says why":
    let file = directory / "no_folder"
    writeFile(file, "")
    let refused = runTagger(binary, file / "index", ["tag", "photo", "pixra"])
    check refused.code == 1 and refused.output == ""
    check refused.report.startsWith(file / "index: Index should take its change whole; got `")
    check refused.report.splitLines.len == 2  # one line, and no trace of program
    check readFile(file) == ""  # what stood there stands


  test "refused subcommand leaves index file as it was":
    let path = directory / "refusing"
    writeFile(path, toIndex([("notes", @["datni"])]).toNif)
    let
      before = readFile(path)
      refused = runTagger(binary, path, ["tag", "notes", "vreji", "bi"])
    check refused.code == 1 and refused.output == ""  # one refused word stops all
    check refused.report == readTag("bi").explain & "\n"  # refusal on standard error
    check readFile(path) == before  # file untouched
    let usage = runTagger(binary, path, [])
    check usage.code == 2 and usage.report == USAGE  # usage error prints usage
    check readFile(path) == before  # file untouched


  test "option `--index` wins over environment":
    let (path_environment, path_option) = (directory / "environment", directory / "option")
    writeFile(path_environment, toIndex([("notes", @["datni"])]).toNif)
    let
      before = readFile(path_environment)
      tagged = runTagger(
        binary, path_environment, ["--index:" & path_option, "tag", "photo", "pixra"]
      )
    check tagged.code == 0 and tagged.output == "photo\tpixra\n"  # option consumed, subcommand ran
    check readFile(path_option) == toIndex([("photo", @["pixra"])]).toNif  # option's file
    check readFile(path_environment) == before  # environment's file untouched
    let shown = runTagger(binary, path_environment, ["--index:" & path_option, "show"])
    check shown.output == "photo\tpixra\n"  # option's file read


  test "`LOJBAN_TAGGER_INDEX` names index where `RICTADNI_INDEX` is unset or empty":
    # Ruling of D1 on #946: each reader still takes old name.
    # So variable set before rename still names index.
    # New name wins where both are set.
    let
      (path_new, path_old) = (directory / "named_new", directory / "named_old")
      kept = "lojban_tagger index 1\nnotes\tdatni\n"  # file as person holds it, old header too
    writeFile(path_old, kept)
    for prefix in ["env -u " & KEY_INDEX, KEY_INDEX & "="]:  # unset, then empty
      let shown = binary.runTaggerUnder(prefix & " " & KEY_INDEX_OLD & "=" & quoteShell(path_old),
          ["show"])
      check shown.code == 0 and shown.output == "notes\tdatni\n"  # old name read
    let tagged = binary.runTaggerUnder(KEY_INDEX & "=" & quoteShell(path_new) & " " &
        KEY_INDEX_OLD & "=" & quoteShell(path_old), ["tag", "photo", "pixra"])
    check tagged.code == 0
    check readFile(path_new) == toIndex([("photo", @["pixra"])]).toNif  # new name wins
    check readFile(path_old) == kept  # file of old name untouched


  test "index lives in `rictadni` of data directory, and one in `lojban_tagger` reads till then":
    # Ruling of D1 on #946: folder takes new name.
    # Index of old folder still reads where new folder holds none.
    # First change writes new folder, and old file stays as artifact.
    let
      data = directory / "data"
      (path_new, path_old) = (data / "rictadni" / "index", data / "lojban_tagger" / "index")
      prefix = "env -u " & KEY_INDEX & " -u " & KEY_INDEX_OLD & " XDG_DATA_HOME=" &
          quoteShell(data)
      kept = "lojban_tagger index 1\nnotes\tdatni\n"  # file as person holds it, old header too
    createDir(path_old.parentDir)
    writeFile(path_old, kept)
    check binary.runTaggerUnder(prefix, ["show"]).output == "notes\tdatni\n"  # old folder read
    check binary.runTaggerUnder(prefix, ["tag", "photo", "pixra"]).code == 0
    check readFile(path_new) ==
        toIndex([("notes", @["datni"]), ("photo", @["pixra"])]).toNif  # new folder, tags kept
    check readFile(path_old) == kept  # old file untouched
    writeFile(path_old, toIndex([("other", @["vreji"])]).toNif)
    check binary.runTaggerUnder(prefix, ["show"]).output ==
        "notes\tdatni\nphoto\tpixra\n"  # new folder wins once it holds index

    # Review finding F5 of #982: empty variable reads as unset, so both names empty name folder of
    #     data.
    # Before change, empty `LOJBAN_TAGGER_INDEX` named path `""`.
    let
      data_empty = directory / "data_empty"
      emptied = KEY_INDEX & "= " & KEY_INDEX_OLD & "= XDG_DATA_HOME=" & quoteShell(data_empty)
    check binary.runTaggerUnder(emptied, ["tag", "photo", "pixra"]).code == 0
    check readFile(data_empty / "rictadni" / "index") ==
        toIndex([("photo", @["pixra"])]).toNif  # both empty read as unset


  test "absent index file reads as empty, and only change makes it":
    let
      path = directory / "absent"
      shown = runTagger(binary, path, ["show"])
    check shown.code == 0 and shown.output == "" and shown.report == ""  # empty index
    check runTagger(binary, path, ["find", "datni"]).code == 1  # empty index finds nothing
    check runTagger(binary, path, ["untag", "notes", "datni"]).code == 0  # nothing to remove
    check not fileExists(path)  # no subcommand changed index, so none wrote it


  test "suggestions of `suggester --nif` reach index file through pipe, each with all it holds":
    let
      path = directory / "piped"
      suggestions = [Suggestion(gismu: "cukta".word.get, gloss: "book", confidence: some(85))]
      pipe = "printf %s " & quoteShell(suggestions.toNif) & " | env " & KEY_INDEX & "=" &
          quoteShell(path)
      piped = binary.runTaggerUnder(pipe, ["tag", "alice", "-"])
    check piped.code == 0 and piped.output == "alice\tcukta\n"  # line of thing printed
    check readFile(path) == "(.nif27)\n(.lang \"rictadni-1\")\n" &
        "(dacti \"alice\" (tcita \"cukta\" \"book\" 85))\n"  # as person reads it, by hand
    check runTagger(binary, path, ["--nif", "show"]).output == readFile(path)  # same form printed
    let empty = binary.runTaggerUnder("printf '' | env " & KEY_INDEX & "=" & quoteShell(path),
        ["tag", "alice", "-"])
    check empty.code == 1 and empty.output == ""  # `suggester` that kept nothing prints nothing
    check empty.report.startsWith("Text should read as NIF")  # and report says so


  test "each subcommand leaves standard input unread, but `tag <name> -` with name index can hold":
    # `cat` after `tagger` prints what is left of pipe, so no clock decides verdict.
    let path = directory / "unread"
    writeFile(path, toIndex([("notes", @["datni"])]).toNif)
    for (arguments, left) in [
      (@["show"], "rest\n"), (@["--nif", "show"], "rest\n"), (@["find", "datni"], "rest\n"),
      (@["read", "datni"], "rest\n"), (@["tag", "notes", "vreji"], "rest\n"),
      (@["untag", "notes", "vreji"], "rest\n"), (@["untag", "notes", "-"], "rest\n"),
      (@["frob"], "rest\n"), (newSeq[string](), "rest\n"),
      (@["tag", "", "-"], "rest\n"), (@["tag", "a\tb", "-"], "rest\n"),  # names usage refuses
      (@["tag", "notes", "-"], ""), (@["--nif", "tag", "notes", "-"], ""),
    ]:
      let
        words = (@["env", KEY_INDEX & "=" & path, binary] & arguments).map(quoteShell).join(" ")
        (output, code) = execCmdEx("echo rest | { " & words & " >/dev/null 2>&1; cat; }")
      checkpoint words
      check code == 0 and output == left  # input is left whole, or read whole


  test "change that another run makes while `tag <name> -` waits for its input is kept":
    # Pipe holds 64 KiB on Linux, so writer passes long opening only once `tagger` reads input.
    # So change between opening and rest falls after start of wait at any speed of machine.
    let
      path = directory / "waiting"
      suggestions = [Suggestion(gismu: "cukta".word.get, gloss: "book", confidence: some(85))]
      line = suggestions.toNif.splitLines[^2] & "\n"
      opening = suggestions.toNif & line.repeat(COUNT_LINES_BLOCKING)
      run = "env " & KEY_INDEX & "=" & quoteShell(path) & " " & quoteShell(binary)
    writeFile(path, toIndex([("first", @["datni"])]).toNif)
    writeFile(directory / "opening", opening)
    writeFile(directory / "rest", line)
    check opening.len > 1 shl 17  # opening is past twice what pipe holds
    let (output, code) = execCmdEx("{ cat " & quoteShell(directory / "opening") & "; " & run &
        " tag between vreji >/dev/null; cat " & quoteShell(directory / "rest") & "; } | " & run &
        " tag piped -")
    check code == 0 and output == "piped\tcukta\n"  # input read whole
    check runTagger(binary, path, ["show"]).output ==
        "between\tvreji\nfirst\tdatni\npiped\tcukta\n"  # each change kept


  test "index file of form before NIF reads, and first change writes it as NIF":
    # Ruling on #1673D2: index file takes NIF, and each file before it still opens.
    let
      path = directory / "before"
      kept = "rictadni index 1\nnotes\tdatni+vreji\n"  # file as person holds it
    writeFile(path, kept)
    check runTagger(binary, path, ["show"]).output == "notes\tdatnyvei\n"  # old form read
    check readFile(path) == kept  # subcommand that changes nothing writes nothing
    check runTagger(binary, path, ["tag", "photo", "pixra"]).code == 0
    check readFile(path) ==
        toIndex([("notes", @["datnyvei"]), ("photo", @["pixra"])]).toNif  # tags kept, form new


  test "malformed index file exits 1, naming path, offending text, and line where form has them":
    let (path, tab) = (directory / "malformed", "rictadni index 1\n")
    for (text, place, problem) in [
      ("lojban_tagger index 2\n", ":1", "Index should open with `(.nif27)`, or with " &
          "`rictadni index 1` as before NIF; got `lojban_tagger index 2`."),
      (tab & "notes datni\n", ":2", "Line should hold name, tab, then tags; got `notes datni`."),
      (tab & "notes\tdatnyvei\n", ":2",
          "Tag should be gismu of list joined by `+`; got `datnyvei`."),
      (toIndex([("notes", @["datni"])]).toNif & "(dacti \"photo\" (tcita \"qqqqq\"))\n", "",
          "Tag should be gismu of list joined by `+`; got `qqqqq`."),
    ]:
      writeFile(path, text)
      let shown = runTagger(binary, path, ["tag", "photo", "pixra"])
      check shown.code == 1 and shown.output == ""  # refused before subcommand
      check shown.report == path & place & ": " & problem & "\n"  # path:line: problem
      check readFile(path) == text  # malformed file never overwritten


  test "`read` and usage errors answer beside broken index, and each other subcommand refuses it":
    let (path, absent) = (directory / "broken", directory / "broken_absent")
    writeFile(path, "no index\n")
    for (arguments, code) in [
      (@["read", "datnyvei"], 0), (@["read", "file", "bi"], 1),  # word is read, or refused
      (@["read"], 2), (@["--nif", "read", "datni"], 2), (@["--nif"], 2), (@["frob"], 2),
      (newSeq[string](), 2), (@["tag"], 2), (@["tag", "notes"], 2), (@["tag", "", "datni"], 2),
      (@["untag", "notes"], 2), (@["find"], 2), (@["--nif", "find"], 2),
      (@["show", "a", "b"], 2),  # usage
    ]:
      let answered = runTagger(binary, path, arguments)
      checkpoint $arguments
      check answered.code == code
      check answered == runTagger(binary, absent, arguments)  # same answer as with no index
    for arguments in [
      @["show"], @["show", "notes"], @["--nif", "show"], @["find", "datni"],
      @["tag", "notes", "vreji"], @["untag", "notes", "vreji"],
    ]:
      let refused = runTagger(binary, path, arguments)
      checkpoint $arguments
      check refused.code == 1 and refused.output == ""  # refused before subcommand
      check refused.report.startsWith(path & ":1: Index should open with")  # names file and line
    check readFile(path) == "no index\n"  # broken file never overwritten

  removeDir(directory)
