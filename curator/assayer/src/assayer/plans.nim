## Plan each run of test file: one compile for each backend under each configuration.
##   Each compile goes into cache of its own.
##   Command is built as testament builds it (`prepareTestCmd` of `testament/testament.nim`, same
##       in Nim 2.4.0, 2.4.2 and 2.4.4).
##   Command is template of header with these replaced, as testament replaces each:
##     `$target`, `$options`, `$file`, `$filedir` and `$nim`.
##     Leading `nim `, replaced by compiler.
##   Compiler is quoted for shell, where testament writes it bare.
##   Options are these, in order, so configuration speaks last:
##     Default of backend (`-d:nodejs` for JavaScript).
##     `--nimCache` and `--out` of run.
##     Configuration.
##   `--backend` or `-b` inside configuration moves run to that backend, as testament moves it
##       (`changeTarget`).
##   Rerun is same command without `--nimCache` and `--out` of run, spaces joined (`Run.rerun`).
##     It reproduces compile by hand, and log keeps command as run.
##   Runs go configuration by configuration, each under every backend, in order testament takes.
##   Each run compiles into directory of its own under `DIRECTORY_RUNS`, below working directory.
##     Directory is named for path of file, backend and place of configuration (`directoryRun`),
##         as `tests/test_k/c_2`.
##     Two runs share no cache, so none races another.
##     Run of same file and configuration finds its cache again.
##     Report prints path of directory, so it reads as what it holds.
##     Testament keys its cache on configuration too, but writes program beside file.
##       Writing program beside file holds only while configurations run one after another.
##   Program lands inside that directory, and runs from working directory, as testament runs it.
##     Log of failed run lands beside it (`pathLog`).
##   Template naming what testament fills nothing for refuses file before any run (`nameUnfilled`).
##     It does so since every run of file would fail alike.
##   Template naming no `$options` refuses file too, except where action is `reject`.
##     It gives run no cache or program of its own (`refusalTemplate`).
##
##   Cost: file testament passes with no `$options` (`nim c $file`, `nim check $file`) is refused.
##   Cost: configuration or command naming its own `--out` or `--nimCache` moves program or cache
##       where run never looks.
##     Program run cannot find fails run, by name.
##     Parallel runs of `compile` then share that cache, and one can break other.
##   Cost: test reading files beside its own program (`getAppDir`) reads cache instead; no test
##     here does.

{.experimental: "strictFuncs".}

import std/[cmdline, hashes, options, os, sequtils, strutils]
import ./headers


const  #  Name files and options that plan of runs adds.
  DIRECTORY_RUNS* = "nimcache/assayer"
    ## Name directory, below working directory, holding cache of each run; ignored at any depth.
  FILE_LOG* = "output.log"
    ## Name log of failed run, beside its program: each command, whole output.
  NAMES_FILLED = ["target", "options", "file", "filedir", "nim"]
    ## List names testament fills in template of command (`prepareTestCmd`).
  CHARS_NAME = IdentChars + {'\128'..'\255'}
    ## Hold characters `strutils.%` reads as part of `$` name, as its `PatternChars` holds them.
  LUT_OPTIONS_BY_TARGET: array[Target, string] = ["", "", "", "-d:nodejs"]
    ## Map each backend to options it adds before all others, as testament adds them.
  PREFIXES_BACKEND = ["-b:", "-b=", "--backend:", "--backend="]
    ## List openings of word of configuration naming backend, as `nim` and testament read it.
  REJECTIONS_STRICT = "--unhandled-rejections=strict"
    ## Spell option Node.js takes before program.
    ##   So promise rejected unhandled fails program, as under testament.


type Run* = object  ## Define one compile of test file, for one backend under one configuration.
  file*: string  ## Locate test file by path, as named.
  target*: Target  ## Name backend compile writes for.
  configuration*: string  ## Hold options matrix gives run; empty where it gives none.
  action*: Action  ## Tell what run must do to pass.
  command*: string  ## Hold compile command, whole, as shell reads it.
  rerun*: string  ## Hold compile command with no cache or program of run, as hand reruns it.
  executable*: string  ## Locate program compile writes by absolute path.
  execution*: seq[string]
    ## Hold command line running program: program alone, or Node.js before it.
  refusal*: string  ## Say why run cannot start; empty where it can.


func targetIn*(configuration: string, target: Target): Target =
  ## Read backend run compiles for, as testament reads it.
  ##   Backend is one last `--backend` or `-b` of configuration names, else `target`.
  ##   Words split as `std/parseopt` splits them (`parseCmdLine`), and value follows `:` or `=`.
  result = target
  for word in configuration.parseCmdLine:
    for prefix in PREFIXES_BACKEND:
      if word.startsWith(prefix): result = word[prefix.len .. ^1].toTarget.get(result)


func toAbsolute*(path, root: string): string =
  ## Read path absolute and normalized, relative one resolved against working directory `root`.
  ##   So two paths naming one file read alike.
  normalizedPath(if path.isAbsolute: path else: root / path)


func directoryRun*(path, root: string; target: Target; place: int): string =
  ## Read directory run of test file compiles into, as `tests/test_k/c_2`.
  ##   Path of file below `root` comes first, extension dropped.
  ##   Backend and place of configuration counted from one follow.
  ##   File outside `root` takes its name and hash of its absolute path instead.
  ##     So no directory climbs out of `DIRECTORY_RUNS`.
  ##   `root` is absolute already, so prefix decides what lies below it.
  ##     `relativePath` would read working directory, which no function here reads.
  let
    absolute = path.toAbsolute(root)
    prefix = if root.endsWith(DirSep): root else: root & DirSep
    key =
      if absolute.startsWith(prefix): absolute[prefix.len .. ^1].changeFileExt("")
      else: absolute.splitFile.name & "_" & absolute.hash.toHex
  root / DIRECTORY_RUNS / key / ($target & "_" & $(place + 1))


func pathLog*(run: Run): string =
  ## Read path of log of run, beside its program.
  run.executable.parentDir / FILE_LOG


iterator namesTemplate(command: string): string =
  ## Walk each `$` name of template, `$` left out, in spelling of template.
  ##   `$$` is dollar itself, and `${name}` reads as `$name`, as `strutils.%` reads both.
  ##   Name runs on through each character `strutils.%` reads as name, bytes above 127 included.
  ##   Unclosed brace yields rest of template, brace included, and lone `$` yields empty name.
  var i = 0
  while i < command.len:
    if command[i] != '$':
      inc i
      continue
    if i + 1 < command.len and command[i+1] == '$':
      i += 2
      continue
    if i + 1 < command.len and command[i+1] == '{':
      let closing = command.find('}', i + 2)
      if closing < 0:
        yield command[i + 1 .. ^1]
        break
      yield command[i+2..<closing]
      i = closing + 1
    else:
      var j = i + 1
      while j < command.len and command[j] in CHARS_NAME: inc j
      yield command[i+1..<j]
      i = j


func nameUnfilled*(command: string): string =
  ## Read first `$` name of template testament fills nothing for, `$` included; empty where none.
  ##   Name compares with case and underscores ignored, as `strutils.%` compares it.
  ##     So `$FILE` and `$file_dir` name what testament fills.
  ##   Place by number (`$1`, `$#`), unclosed brace and lone `$` refuse too.
  ##     Testament fills place by number with name of key (`$1` is `target`).
  ##     It reads unclosed brace to end of template, and keeps lone `$` as written.
  ##     So none runs as writer means it.
  for name in command.namesTemplate:
    if name.normalize notin NAMES_FILLED: return "$" & name
  ""


func isPlaced(command: string): bool =
  ## Decide whether template of command names `$options`, so run gets cache and program of its own.
  for name in command.namesTemplate:
    if name.normalize == "options": return true
  false


func refusalTemplate*(header: Header): string =
  ## Read why template of command refuses file; empty where it does not.
  ##   `$` name testament fills nothing for refuses.
  ##   Template naming no `$options` refuses too, except where action is `reject`.
  ##     Program of `run` would land where no run looks.
  ##     Parallel runs of `compile` would write one cache together, and break each other.
  ##     Compile that rejects writes neither, and one that does not fails its file anyway.
  let name = header.command.nameUnfilled
  if name.len > 0: return "header command names `" & name & "`, which testament does not fill"
  if header.action != Action.Reject and not header.command.isPlaced:
    return "header command names no `$options`, which gives each run its cache and program"
  ""


func spacesJoined*(command: string): string =
  ## Write command with each run of spaces outside quotes as one space, and none at either end.
  ##   Empty `$options` of template otherwise leaves two.
  var quote = '\0'
  for c in command:
    if quote != '\0':
      if c == quote: quote = '\0'
    elif c in {'"', '\''}: quote = c
    elif c == ' ' and (result.len == 0 or result[^1] == ' '): continue
    result.add c
  result.strip(leading = false)


func fillCommand(head: string; target: Target; options, path, directory, compiler: string): string =
  ## Fill template of command, as testament fills it (`prepareTestCmd`).
  ##   Leading `nim` is replaced already.
  ##   `ValueError` where template names what testament fills nothing for.
  head % [
    "target", $target,
    "options", options,
    "file", path.quoteShell,
    "filedir", directory,
    "nim", compiler.quoteShell,
  ]


func planRuns*(path: string; header: Header; compiler, node, root: string): seq[Run] =
  ## Plan each run header asks of test file at path: one for each backend under each
  ##   configuration.
  ##   `compiler` is absolute path of compiler.
  ##   `node` is absolute path of Node.js, empty where PATH holds none.
  ##   `root` is absolute working directory, which cache and `$filedir` resolve against.
  let
    absolute = path.toAbsolute(root)
    head =
      if header.command.startsWith("nim "): compiler.quoteShell & header.command[3 .. ^1]
      else: header.command
    refusal = header.refusalTemplate
  for place, configuration in header.matrix:
    for target_header in header.targets:
      let
        target = configuration.targetIn(target_header)
        directory = directoryRun(path, root, target_header, place)
        extension = if target == Target.JavaScript: "js" else: ExeExt
        executable = directory / path.splitFile.name.changeFileExt(extension)
        options = [
          LUT_OPTIONS_BY_TARGET[target],
          "--nimCache:" & directory.quoteShell,
          "--out:" & executable.quoteShell,
          configuration,
        ].filterIt(it.len > 0).join(" ")
        options_rerun = [LUT_OPTIONS_BY_TARGET[target], configuration].filterIt(it.len > 0)
            .join(" ")
      var run = Run(
        file: path,
        target: target,
        configuration: configuration,
        action: header.action,
        executable: executable,
        execution: @[executable],
        refusal: refusal,
      )
      try:
        run.command = fillCommand(head, target, options, path, absolute.parentDir, compiler)
        run.rerun =
          fillCommand(head, target, options_rerun, path, absolute.parentDir, compiler).spacesJoined
      except ValueError:
        doAssert header.command.nameUnfilled.len > 0,
          "Template that `%` refuses names no unfilled `$` name; got `" & header.command &
              "` for `cmd`."
      if target == Target.JavaScript:
        if node.len == 0: run.refusal = "no Node.js on PATH for a JavaScript run"
        run.execution = @[node, REJECTIONS_STRICT, executable]
      result.add run
