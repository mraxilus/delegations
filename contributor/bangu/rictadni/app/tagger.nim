## Run `tagger`: read index file, answer one subcommand, write index back where it changed.
##   `nim r tools/build.nim tagger` compiles it to `binaries/tagger`.
##   Subcommands are in `commands.nim`; this file only wires them to files, environment and streams.
##   Standard input is read for `tag <name> -` alone, so no other subcommand waits for it.
##     It is read before index, since `suggester` before pipe takes as long as its service.
##     So change that another run makes in that wait is kept.
##     Cost: index that reader refuses is refused only once input ends.
##   Index is read only for subcommand that answers from it.
##     So broken one stops neither `read` nor usage text.
##
##   Index path is `--index:<path>` where first argument names it.
##   Else it is environment's `RICTADNI_INDEX`.
##   Else it is `rictadni/index` under data directory of XDG, which `getDataDir` resolves.
##   Nothing names path of one machine (CONTRIBUTOR.md, System).
##   Empty variable reads as unset.
##   Names before project took name `rictadni` still read, as D1 on #946 ruled:
##     `LOJBAN_TAGGER_INDEX` where `RICTADNI_INDEX` is unset, and `lojban_tagger/index` where
##     new folder holds no index. Change writes new folder, and old file stays as it was.
##   Absent file reads as empty index, so first `tag` makes it.
##   File is NIF (`nif.nim`). File of form before it reads too, and first change writes it as NIF.
##     Cost: `tagger` of version before 0.2.0 refuses file once it is NIF.
##   Index is saved whole, or run says what stands there (`saves.nim`); refused save or answer
##       exits 1.
##   Runs that can change index take turns from read to save, so each keeps what others changed.
##     Cost: `tag` and `untag` make folder of index even where they refuse word.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, strutils]

import ../src/rictadni
import ./saves


type  #  Define where index is read and written.
  Paths = object  ## Define where index is read from, and where change to it is written.
    written: string  ## Hold path change is written to, and index is read from where it stands.
    old: string  ## Hold path index is read from where none stands at `written`; empty for no other.

const  #  Name environment and folders that locate index.
  KEYS_INDEX = ["RICTADNI_INDEX", "LOJBAN_TAGGER_INDEX"]
    ## Hold environment names overriding where index is read, first nonempty winning.
    ##   Second is name before rename (#946).
  FOLDERS_INDEX = ["rictadni", "lojban_tagger"]
    ## Hold folders of data directory holding index: first written.
    ##   Second read where first holds none, as folder before rename (#946).
  FILE_INDEX = "index"  ## Hold name of index file in its folder.
  FLAG_INDEX = "--index:"  ## Hold prefix of first argument naming index path.



#[ Files ]#

proc pathsIndex(arguments: var seq[string]): Paths =
  ## Resolve index paths, consuming `--index:<path>` where first argument names it; path named
  ##   is both read and written.
  if arguments.len > 0 and arguments[0].startsWith(FLAG_INDEX):
    result.written = arguments[0][FLAG_INDEX.len .. ^1]
    arguments.delete(0)
    return
  for key in KEYS_INDEX:
    result.written = getEnv(key)
    if result.written.len > 0: return
  Paths(
    written: getDataDir() / FOLDERS_INDEX[0] / FILE_INDEX,
    old: getDataDir() / FOLDERS_INDEX[1] / FILE_INDEX,
  )


proc pathRead(paths: Paths): string =
  ## Choose path index is read from, once run holds its turn.
  ##   Chosen before, old file would be read again after other run wrote new one.
  if not paths.written.fileExists and paths.old.fileExists: paths.old else: paths.written


func explain(path: string; error: ref Exception; is_kept: bool): string =
  ## Say that index takes no change, with first line of error of system, and where whole one is.
  ##   Save writes over index that has second name or other owner, and disk can fail in that step.
  ##     Second file of save is then only whole one (`saves.nim`).
  result = path & ": Index should take its change whole; got `" & error.msg.splitLines[0] & "`. "
  result.add(
    if is_kept: "It stays as it was."
    else: "It can be broken now; rename `glazier_1.part` beside it, or next number, which is whole."
  )


proc textStood(path: string): string =
  ## Read what stands at path now, with no text where nothing does, or where system gives none.
  try: (if path.fileExists: path.readFile else: "")
  except IOError: ""


proc main(): int =
  ## Read input and index where subcommand asks, answer it, write index where changed, print answer.
  var arguments = commandLineParams()
  let
    paths = pathsIndex(arguments)
    input = if arguments.isReadingInput: some(stdin.readAll) else: none(string)
      # Reading input waits, so it comes before turn is taken and index is read.
  var turn: Turn
  if arguments.isChangingIndex:
    let folder = paths.written.splitPath.head
    try:
      if not folder.dirExists: createDir(folder)
      turn = waitTurn(paths.written)
    except IOError, OSError:
      stderr.writeLine paths.written.explain(getCurrentException(), is_kept = true)
      return 1

  # Read index, answer from it, and save it where answer changed it.
  var
    before: Index
    text = ""
  let path_read = paths.pathRead
  if arguments.isReadingIndex and path_read.fileExists:
    text = path_read.readFile
    let loaded = text.readIndex
    if not loaded.is_loaded:
      let place = if loaded.line.isSome: ":" & $loaded.line.get else: ""
      stderr.writeLine path_read & place & ": " & loaded.problem
      return 1
    before = loaded.index
  let outcome = run(arguments, before, input)
  if outcome.index.isSome:
    try: saveFile(paths.written, outcome.index.get.toNif)
    except OSError as error:
      let text_before = if path_read == paths.written: text else: ""  # Old folder held it else.
      stderr.writeLine paths.written.explain(error, paths.written.textStood == text_before)
      return 1

  # Print answer once next run has its turn, since reader of answer can take long.
  turn.endTurn
  let is_printed = outcome.output.isPrinted
  stderr.write outcome.report
  if is_printed: outcome.code else: 1


when isMainModule:
  quit main()
