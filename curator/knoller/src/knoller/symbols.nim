## Resolve names of Nim source to symbols through compiler's own semantic pass.
##   Pass is `nimsuggest` of toolchain serving project's pin.
##   It serves fixers whose rule text cannot settle (`conversions.nim`).
##   Caller names, for each file asked, directory run starts in, file including it, and toolchain.
##     `koch` names them from tree it reads.
##     Command line names them from nearest nimble file (`command.nim`).
##   Text cannot tell conversion `x.T` from field or module path (`rigid3.Point`).
##   Nor can text find every use of name across modules.
##   Semantic pass of pin project runs on can, symbol by symbol.
##   One `nimsuggest --v3 --tester` serves each entry: file itself, or file including it.
##     It serves includer since included file compiles inside includer alone.
##   `nimsuggest` runs in project directory, so project's `nim.cfg` and `config.nims` apply.
##     Options caller names for file (`defines`) apply too, as its stubs compile it.
##   Define stubs pass is habit of caller's repository.
##     So knoller adds none, and command line names none.
##   Tester mode reads commands as `--stdin` does.
##     It prints `!EOF!` once ready and after each answer, with no help and no prompt.
##   `--stdin` prompts `> ` before each command on Windows.
##     That glues prompt to first line of every answer there.
##   Each file is checked first (`chkFile`).
##     File reporting error on C backend is asked again on JavaScript backend.
##     File failing both stays unresolved with its first error.
##       So fixers leave it, and their findings stay for hand.
##   Answer of file:
##     Symbol each site resolves to (`def`).
##     Global declarations named exactly as each name asked (`globalSymbols`).
##       They are read whole and filtered by Nim's own identity.
##   Site of included file asks `dus`, whose answer opens on same definition, then lists uses:
##     `def` there recompiles includer for each site, where `dus` recompiles only what is dirty.
##       `def` does so in `nimsuggest` of commit `27763495`, include query.
##     Measured 2026-10-04 on this container, 20 sites of shared suite of `rga_visualiser`: `def`
##         345 s, `dus` 50 s.
##     Site of entry keeps `def`, since `dus` there would list every use of common symbol such as
##         `float`.
##     Cost: included file pays that list, in output and never in compile.
##   Routine returning value answers its own declared name with its implicit `result`.
##     Answer is placed at start of routine's line.
##     Both pins served answer so (2026-10-03).
##     That answer reads as routine declared at site, where every use of it resolves.
##       So rename finds its declaration.
##   Entries run several at once, `PARALLEL` at most.
##     Each takes its input whole, so reading their output in turn lets later ones run meanwhile.
##   Run stands apart from reading of its answers (`ran`, `answered`).
##     So caller starts runs on threads of pool.
##     So run alike other (`isAlike`) reads answers of its own queries from one process of both.
##   Alike is same toolchain, options, entry and commands, in one directory or in two.
##     Two directories pass only where no configuration file stands at or above entry
##         (`isConfiguredAlike`).
##       Compiler reads configuration from folder of entry and each above it.
##       Script, or relative path of `nim.cfg`, may read directory run starts in.
##     Cost: `config.nims` of user may read that directory too, and is not looked for.
##       Compiler runs that file for every entry.
##   Run reads commands from file and writes answers to file, through shell's redirection.
##     Pipe holds 64 KiB.
##       Run whose answers fill it stops reading commands.
##       So writing every command first, through pipes, waits forever on entry of many sites.
##     Cost: two temporary files per run, removed once read.
##   Shell is `sh` on POSIX, where `poEvalCommand` runs line through it.
##   Shell is `cmd` on Windows, where `poEvalCommand` hands line to `CreateProcess` with no shell
##       between.
##     So nothing there would read redirection (`lineRedirected`).
##   Cost: `%` in path expands in `cmd` where it names variable, so such path reaches run changed.
##
##   Rejected: compiler as library inside knoller.
##     It compiles compiler into every build of knoller.
##     It binds knoller to one pin, while two pins can lex one glyph apart.
##     Rejected: `nim check --def` for each site, one compile of project per site. `nimsuggest`
##         ships with every toolchain knoller serves, so it costs no build.
##   Cost: one compile per entry.
##     Compile takes these, measured 2026-10-02 on this container, 2.2.12 and `27763495`:
##       About 2 s for module of curator.
##       5 to 9 s for front-end or suite of `rga_visualiser`.
##     Callers ask only files holding candidate, which their prefilter keeps few.
##   Cost: checkout project's lock restores, and native library, are needed to compile.
##     File lacking either stays unresolved.
##   Cost: branch of `when` that entry's defines leave untaken resolves nothing, so fixers leave
##       names there.

{.experimental: "strictFuncs".}

import std/[options, os, osproc, sequtils, strutils, tables, tempfiles]
import ./views


type  #  Define question to semantic pass, its run and its answer.
  Symbol* = object  ## Define symbol name resolves to: kind, qualified name, definition.
    kind*: string  ## Name symbol kind, as compiler names it, e.g. `skType`.
                   ##   Kind is `routine` for routine whose own name pass answers with its result.
                   ##     Compiler's kind stays unread there.
    name*: string  ## Name symbol by qualified name, e.g. `system.float`.
    section*: string  ## Name command section line answers, e.g. `def` or `use`.
    signature*: string  ## Tell overloads apart by type of symbol as compiler spells it.
    file*: string  ## Locate definition by absolute path, separators written `/` (`slashed`).
    line*: int  ## Locate definition by one-based line.
    column*: int  ## Locate definition by zero-based byte column.

  Query* = object  ## Define what fixer asks of one file: sites to resolve, names to look up.
    path*: string  ## Locate file by repository-relative path.
    sites*: seq[(int, int)]  ## Locate each name by one-based line and zero-based byte column.
    names*: seq[string]  ## Hold names whose global declarations to list.
    usages*: seq[(int, int)]  ## Locate site of each name whose every use to list (`use`).

  Request* = object  ## Define query of one file, and where and with what toolchain it runs.
    query*: Query
    root*: string  ## Hold absolute directory query's path is relative to.
    directory*: string  ## Start run in absolute directory, so project's configuration applies.
    includer*: string  ## Locate file whose compile holds query's file, by path relative to root.
    bin*: string  ## Locate toolchain serving pin by directory; empty names PATH.
    defines*: seq[string]
      ## List options compile of file takes before entry, as defines its stubs pass.
      ##   Caller names them, and empty names none.

  Answer* = object  ## Define what semantic pass answers for one file.
    path*: string  ## Locate file by repository-relative path.
    reason*: string  ## Explain why file stays unresolved; empty where it compiled.
    symbols*: Table[(int, int), Symbol]  ## Map site to symbol it resolves to; absent where none.
    globals*: Table[string, seq[Symbol]]  ## Map each name to its global declarations, any module.
    usages*: Table[(int, int), seq[Symbol]]
      ## Collect every line answering `use` at each site: definition and each use, of each
      ##     symbol there.

  Run* = object  ## Define one `nimsuggest` run: where, on what entry, for which files.
    root: string  ## Hold absolute directory query paths are relative to.
    directory: string  ## Name absolute directory it runs in.
    file: string  ## Locate entry it compiles by absolute path.
    bin: string  ## Locate toolchain serving pin by directory; empty names PATH.
    defines: seq[string]  ## List options it takes before entry.
    queries: seq[Query]

  Checked* = object  ## Define what compiler says of text it checks from stdin.
    errors*: seq[(int, string)]  ## List one-based line in text, and message, of each error there.
    unused*: seq[(int, string)]
      ## List one-based line in text, and name, of each symbol compiler hints at.
      ##   Hint says symbol is declared and never used there.
      ##   List is read where caller asks hints.
    is_clean*: bool  ## Tell whether compiler ran, and reported no error.
    reason*: string  ## Explain why compiler did not run; empty where it ran.

  Asked = object  ## Define `nimsuggest` run started: process, file of commands, file of answers.
    process: Process  ## Run itself; nil where `missing` says why none started.
    commands: string  ## Locate file process reads commands from, by path.
    answers: string  ## Locate file process writes answers to, by path.
    missing: string
      ## Explain why no run started, since toolchain holds no `nimsuggest`; empty if one did.

  Written* = object
    ## Define what run wrote, on C backend, and on JavaScript where C answered file with error.
    ##   So each caller whose run is alike reads answers of its own queries from it (`answered`).
    output: string  ## Hold answers run on C backend wrote.
    output_js: string  ## Hold answers run on JavaScript backend wrote; empty where none ran.
    is_retried: bool  ## Tell whether run on JavaScript backend ran.
    missing: string
      ## Explain why no run started, since toolchain holds no `nimsuggest`; empty if one did.


const  #  Name `nimsuggest`, its commands, and parts of its answers.
  NIMSUGGEST = "nimsuggest"  ## Name tool every toolchain ships beside compiler.
  PARALLEL = 4  ## Bound entries running at once.
  MARK_END = "!EOF!"  ## Name line tester mode prints once ready and after each answer.
  SEVERITY_ERROR = "Error"  ## Name severity of `chk` answer that leaves file unresolved.
  BACKEND_JS = "--backend:js"  ## Ask for JavaScript backend, for file C rejects.
  KIND_RESULT = "skResult"  ## Name kind of routine's implicit `result`.
  SUFFIX_RESULT = ".result"  ## End qualified name of implicit `result`.
  KIND_ROUTINE = "routine"  ## Classify routine declared at site whose answer is its result.
  COMMAND_SITE = "def"  ## Resolve site of entry itself: its definition alone.
  COMMAND_INCLUDED = "dus"
    ## Resolve site of included file: its definition first, then each use of it.
  COMMAND_USES = "use"  ## List definition and every use of each symbol at site.
  TEMP_PREFIX = "knoller_suggest_"  ## Open name of each temporary file of run.
  FILE_STDIN = "stdinfile.nim"  ## Name file of source compiler reads from stdin.
  CODES_MISSING = [126, 127, 9009]
    ## Exit codes of shell where compiler did not start: 126 and 127 of `sh`, 9009 of `cmd`.
  FILE_TEXT = "text.nim"  ## Name file holding text compiler reads, in check's private directory.
  FILE_OUTPUT = "output.txt"  ## Name file holding what compiler says, in check's private directory.
  MARK_ERROR = " Error: "  ## Separate place and message of error line of compiler.
  MARK_UNUSED = "is declared but not used [XDeclaredButNotUsed]"
    ## Close hint compiler gives of private symbol its module never uses.
  TEMP_COMMANDS = ".commands"  ## Name extension of file run reads commands from.
  TEMP_ANSWERS = ".answers"  ## Name extension of file run writes answers to.
  FILES_CONFIGURATION = ["nim.cfg", "config.nims"]
    ## List configuration compiler reads in folder of entry and in each folder above it.
  EXTENSIONS_ENTRY = [".nims", ".nim.cfg", ".nimcfg"]
    ## List extensions of configuration of one entry, beside it.


func slashed*(path: string; separator = DirSep): string =
  ## Read path with each separator written `/`, as git and every rule here write it.
  ##   So path compares and splits alike on Windows, where `/` joins with `\`.
  ##   Separator `/` keeps path as given, since `\` is character of name there.
  if separator == '/': path else: path.replace(separator, '/')


func toSymbol*(line: string): Option[Symbol] =
  ## Read symbol of one answer line: section, kind, name, type, file, line, column, doc, ….
  let fields = line.split('\t')
  if fields.len < 7: return none(Symbol)
  try:
    some(
      Symbol(
        kind: fields[1],
        name: fields[2],
        section: fields[0],
        signature: fields[3],
        file: fields[4].slashed,
        line: fields[5].parseInt,
        column: fields[6].parseInt,
      ),
    )
  except ValueError: none(Symbol)


func blocksAnswer*(output: string): seq[seq[string]] =
  ## Split output of tester mode into one block of answer lines per command.
  ##   Mark printed once ready opens first answer, and each answer ends at mark.
  ##     So text before first mark is no answer, and output with no mark holds none.
  ##     So answer no mark closes was cut short, and reads as none.
  var
    current: seq[string]
    is_ready = false
  for line in output.splitLines:
    if line == MARK_END:
      if is_ready: result.add current
      current = @[]
      is_ready = true
    elif is_ready and line.len > 0: current.add line


func declaredAt(symbol: Symbol, path: string, site: (int, int)): Symbol =
  ## Read symbol answered at site of file at repository-relative path.
  ##   Symbol is routine declared there where answer is its implicit result on that line.
  ##   Else symbol is answer itself.
  if symbol.kind != KIND_RESULT or not symbol.file.endsWith("/" & path) or
      symbol.line != site[0] or not symbol.name.endsWith(SUFFIX_RESULT):
    return symbol
  Symbol(
    kind: KIND_ROUTINE,
    name: symbol.name[0 ..< ^SUFFIX_RESULT.len],
    file: symbol.file,
    line: site[0],
    column: site[1],
  )


func pathIncluded(file, line: string): string =
  ## Read path, relative to directory of files, that `include` on line of file names; empty where
  ##     line holds none.
  let s = line.strip
  if not s.startsWith("include "): return
  let named = s["include ".len .. ^1].strip(chars = {'"', ' '})
  normalizedPath(file.parentDir / (if named.endsWith(".nim"): named else: named & ".nim")).slashed


func includer*(files: openArray[(string, string)], path: string): string =
  ## Read file whose `include` names path, followed up to file nothing includes.
  ##   Read path itself where nothing includes it.
  ##   Files are path and text, paths relative to one directory.
  result = path
  for _ in 0 .. files.len:
    var found = ""
    for (file, text) in files:
      if not file.endsWith(".nim"): continue
      for line in text.splitLines:
        if file.pathIncluded(line) == result: found = file
      if found.len > 0: break
    if found.len == 0: return
    result = found


func enclosing*(files: openArray[(string, string)], path: string): (string, string) =
  ## Read text of file whose `include` names path, before and after that line.
  ##   So text it includes checks inside them.
  ##   Both are empty where nothing includes path.
  for (file, text) in files:
    if not file.endsWith(".nim"): continue
    let lines = text.split('\n')
    for k, line in lines:
      if file.pathIncluded(line) != path: continue
      return (lines[0 ..< k].mapIt(it & "\n").join, lines[k + 1 .. ^1].join("\n"))


func lineRedirected*(
  tool: string; arguments: openArray[string]; commands, answers: string; cmd = "";
  is_merged = false; directory = "",
): string =
  ## Render line running tool with arguments.
  ##   Tool reads commands from file and writes answers to file.
  ##   Line runs through `sh` where `cmd` is empty, else through `cmd` at that path, as Windows
  ##       needs.
  ##   Every word is quoted there, since no path holds `"` on Windows.
  ##   `/d` skips AutoRun commands, and `/v:off` reads `!` as itself.
  ##   `/s` strips outer quotes alone.
  ##   Where caller merges (`is_merged`), errors go to file of answers too, as both shells write.
  ##   Where caller names directory, line moves into it first, so run moves no directory of caller.
  ##     `startProcess` given `workingDir` moves that of whole process on POSIX, around spawn.
  ##     So threads of pool would move it under each other (`pools.nim`).
  let merged = if is_merged: " 2>&1" else: ""
  if cmd.len == 0:
    let moved = if directory.len > 0: "cd " & directory.quoteShellPosix & " && " else: ""
    return moved & (@[tool] & @arguments).mapIt(it.quoteShellPosix).join(" ") & " < " &
      commands.quoteShellPosix & " > " & answers.quoteShellPosix & merged
  let
    moved = if directory.len > 0: "cd /d \"" & directory & "\" && " else: ""
    inner = moved & (@[tool] & @arguments).mapIt('"' & it & '"').join(" ") & " < \"" &
      commands & "\" > \"" & answers & '"' & merged
  '"' & cmd & "\" /d /v:off /s /c \"" & inner & '"'


func commands(run: Run): string =
  ## Render every command queries of run make, in order: check, sites, names and uses of each file.
  ##   Each command quotes its file, since `nimsuggest` reads unquoted file up to first `:`.
  ##     Every path on Windows holds one after its drive.
  for query in run.queries:
    let
      file = run.root / query.path
      command = if file == run.file: COMMAND_SITE else: COMMAND_INCLUDED
    result.add "chkFile \"" & file & "\"\n"
    for (line, column) in query.sites:
      result.add command & " \"" & file & "\":" & $line & ":" & $column & "\n"
    for name in query.names: result.add "globalSymbols " & name & "\n"
    for (line, column) in query.usages:
      result.add COMMAND_USES & " \"" & file & "\":" & $line & ":" & $column & "\n"
  result.add "quit\n"


proc ask(run: Run, is_js: bool): Asked =
  ## Start `nimsuggest` on entry of run.
  ##   It reads every command its queries make from file, and writes its answers to file.
  ##     So neither process waits on pipe other leaves full.
  ##   Toolchain holding no `nimsuggest` starts none, and says so.
  ##     So each file stays unresolved with that reason rather than reading empty output as answer.
  var arguments = @["--v3", "--tester"] & run.defines
  if is_js: arguments.add BACKEND_JS
  arguments.add run.file
  let tool =
    if run.bin.len == 0: findExe(NIMSUGGEST) else: run.bin / NIMSUGGEST.addFileExt(ExeExt)
  if tool.len == 0 or not fileExists(tool):
    result.missing =
      if run.bin.len == 0: "no nimsuggest on PATH" else: "no nimsuggest in " & run.bin
    return

  # Run through shell, which redirects both streams to files.
  let (written, path) = createTempFile(TEMP_PREFIX, TEMP_COMMANDS)
  written.write run.commands
  written.close
  result.commands = path
  result.answers = path.changeFileExt(TEMP_ANSWERS)
  let
    cmd = when defined(windows): getEnv("ComSpec", "cmd.exe") else: ""
    line = lineRedirected(
      tool, arguments, result.commands, result.answers, cmd, directory = run.directory
    )
  result.process = startProcess(line, options = {poEvalCommand})


proc outputRead(asked: Asked): string =
  ## Wait for started run, and read answers it wrote, removing both its files.
  ##   Answers are empty where no run started.
  if asked.missing.len > 0: return
  discard asked.process.waitForExit
  asked.process.close
  if fileExists(asked.answers): result = readFile(asked.answers)
  removeFile(asked.commands)
  removeFile(asked.answers)


func answersRead(run: Run; output, missing: string): seq[Answer] =
  ## Read answers of run from output it wrote, in order commands went: check, sites, names of
  ##     each file. Run that never started answers each file unresolved, with reason `missing`
  ##     gives.
  let blocks = output.blocksAnswer
  var at = 0
  for query in run.queries:
    var answer = Answer(path: query.path)
    if at < blocks.len:
      for line in blocks[at]:
        let fields = line.split('\t')
        if fields.len > 7 and fields[3] == SEVERITY_ERROR and answer.reason.len == 0:
          answer.reason = fields[7].strip(chars = {'"'}) & " at line " & fields[5]
    elif missing.len > 0: answer.reason = missing
    else: answer.reason = "nimsuggest answered nothing"
    inc at
    for site in query.sites:
      if at < blocks.len and blocks[at].len > 0:
        # `dus` orders its lines by file, so use may stand before definition.
        let
          defined = blocks[at].mapIt(it.toSymbol).filterIt(
            it.isSome and it.get.section == COMMAND_SITE
          )
          symbol = if defined.len > 0: defined[0] else: blocks[at][0].toSymbol
        if symbol.isSome: answer.symbols[site] = symbol.get.declaredAt(query.path, site)
      inc at
    for name in query.names:
      var found: seq[Symbol]
      if at < blocks.len:
        for line in blocks[at]:
          let symbol = line.toSymbol
          if symbol.isSome and symbol.get.name.split('.')[^1].identity == name.identity:
            found.add symbol.get
      answer.globals[name] = found
      inc at
    for site in query.usages:
      var found: seq[Symbol]
      if at < blocks.len:
        for line in blocks[at]:
          let symbol = line.toSymbol
          if symbol.isSome: found.add symbol.get
      answer.usages[site] = found
      inc at
    result.add answer


func merged(answers, again: seq[Answer]): seq[Answer] =
  ## Read each answer of run on C backend, or answer of run on JavaScript.
  ##   Read JavaScript answer only where C left that file unresolved and JavaScript resolved it.
  for i, answer in answers:
    result.add(if answer.reason.len == 0 or again[i].reason.len > 0: answer else: again[i])


func toRuns*(requests: openArray[Request]): seq[Run] =
  ## Read run each request asks, in order of requests.
  ##   Requests whose includer is one file share one run, with options first of them names.
  for request in requests:
    let file = request.root / request.includer
    var at = result.mapIt(it.file).find(file)
    if at < 0:
      result.add Run(
        root: request.root,
        directory: request.directory,
        file: file,
        bin: request.bin,
        defines: request.defines,
      )
      at = result.high
    result[at].queries.add request.query


proc ran*(run: Run): Written =
  ## Start run on C backend, and again on JavaScript where C answers any file with error.
  ##   Run so as `resolve` does, and read what each wrote.
  ##   So thread of pool runs it (`pools.nim`).
  let first = run.ask(is_js = false)
  result.missing = first.missing
  result.output = first.outputRead
  if run.answersRead(result.output, result.missing).anyIt(it.reason.len > 0):
    result.output_js = run.ask(is_js = true).outputRead
    result.is_retried = true


func answered*(run: Run, written: Written): seq[Answer] =
  ## Read answers of queries of run from what run alike it wrote (`isAlike`).
  ##   Read them as `resolve` reads them, by paths of its own queries.
  ##   Run on JavaScript answers each file C left unresolved and it resolved.
  result = run.answersRead(written.output, written.missing)
  if written.is_retried:
    result = result.merged(run.answersRead(written.output_js, written.missing))


proc isConfiguredAlike(entry, a, b: string): bool =
  ## Decide whether compile of entry reads alike from either directory.
  ##   It does in one directory, or where no configuration file could read directory run starts in.
  ##   Compiler reads these (`nimconf.nim` of compiler):
  ##     `nim.cfg` and `config.nims` of folder of entry and of each above it.
  ##     File of entry beside it.
  ##   Script may read directory it runs in (`getCurrentDir`).
  ##   Relative `--nimblePath` or `--lib` of `nim.cfg` resolves from that directory
  ##       (`commands.nim`).
  ##   So any such file keeps each run.
  if a == b: return true
  for extension in EXTENSIONS_ENTRY:
    if fileExists(entry.changeFileExt(extension)): return false
  for directory in entry.parentDir.parentDirs:
    if FILES_CONFIGURATION.anyIt(fileExists(directory / it)): return false
  true


proc isAlike*(a, b: Run): bool =
  ## Decide whether two runs start one process, so what one run wrote answers both.
  ##   They do where toolchain, options, entry and commands are same, in one directory or in two.
  ##   Two directories pass only where no configuration file stands at or above entry
  ##       (`isConfiguredAlike`).
  a.bin == b.bin and a.defines == b.defines and a.file == b.file and
      a.commands == b.commands and isConfiguredAlike(a.file, a.directory, b.directory)


proc resolve*(requests: openArray[Request]): seq[Answer] =
  ## Answer each request through `nimsuggest` of its toolchain.
  ##   File that compiles on no backend is answered unresolved with reason.
  ##   Requests whose includer is one file share one run, with options first of them names
  ##       (`toRuns`).
  let runs = requests.toRuns

  # Start runs several at once on C backend, then again on JavaScript where C reported error.
  var k = 0
  while k < runs.len:
    let batch = runs[k .. min(k + PARALLEL, runs.len) - 1]
    var started: seq[Asked]
    for run in batch: started.add run.ask(is_js = false)
    var retried: seq[(Run, seq[Answer], Asked)]
    for i, run in batch:
      let answers = run.answersRead(started[i].outputRead, started[i].missing)
      if answers.allIt(it.reason.len == 0): result.add answers
      else: retried.add (run, answers, run.ask(is_js = true))
    for (run, answers, asked) in retried:
      result.add answers.merged(run.answersRead(asked.outputRead, asked.missing))
    k += PARALLEL

func toErrors(output: string): seq[(int, string)] =
  ## Read line and message of each error compiler reports in text it read from stdin:
  ##   `stdinfile.nim(L, C) Error: …`.
  for line in output.splitLines:
    if not line.startsWith(FILE_STDIN & "("): continue
    let
      close = line.find(')')
      marker = line.find(MARK_ERROR)
    if close < 0 or marker < close: continue
    let place = line[FILE_STDIN.len + 1 ..< close].split(',')
    try: result.add (place[0].strip.parseInt, line[marker + MARK_ERROR.len .. ^1])
    except ValueError: discard


func toUnused(output: string): seq[(int, string)] =
  ## Read line and name of each symbol compiler hints is declared and never used.
  ##   Read them in text compiler read from stdin.
  ##   Hint reads `stdinfile.nim(L, C) Hint: 'name' is declared but not used […]`.
  for line in output.splitLines:
    if not line.startsWith(FILE_STDIN & "(") or not line.endsWith(MARK_UNUSED): continue
    let
      close = line.find(')')
      first = line.find('\'', close)
      last = line.rfind('\'', 0, line.len - MARK_UNUSED.len)
    if close < 0 or first < 0 or last <= first: continue
    try: result.add (line[FILE_STDIN.len + 1 ..< close].split(',')[0].strip.parseInt,
                     line[first + 1 ..< last])
    except ValueError: discard


proc checked*(
  text, directory, nim: string; defines: openArray[string]; is_hinting = false
): Checked =
  ## Check text by compiler `nim` under defines, read from stdin in directory.
  ##   So its imports and configuration resolve as for file there, and nothing is written there.
  ##   Cache sits in private temporary directory removed after.
  ##   Reason says why compiler did not run.
  ##   Where caller asks hints (`is_hinting`), each symbol hint names declared and never used reads
  ##       too.
  ##   Shell gives compiler text from file and writes its output and errors to file.
  ##     Both files stand in that directory, and run takes streams of caller.
  ##     So run opens no pipe (`lineRedirected`).
  ##     Child another thread starts meanwhile inherits each pipe open then (`pools.nim`).
  ##       Its copy of write end of pipe of text would keep compiler waiting on end of text for
  ##           ever.
  ##   Compiler `findExe` finds nowhere runs no shell, and says so.
  ##     `sh` and `cmd` give missing command exit codes of their own.
  ##     So code alone would not tell it on each platform.
  if findExe(nim).len == 0:
    result.reason = "compiler did not run: no compiler at " & nim
    return
  let cache = createTempDir("knoller_check_", "")
  defer: removeDir(cache)
  let
    hints = if is_hinting: "--hints:on" else: "--hints:off"
    arguments = @["check", hints, "--warnings:off", "--nimcache:" & cache] & @defines & @["-"]
    cmd = when defined(windows): getEnv("ComSpec", "cmd.exe") else: ""
    line = lineRedirected(
      nim,
      arguments,
      cache / FILE_TEXT,
      cache / FILE_OUTPUT,
      cmd,
      is_merged = true,
      directory = directory,
    )
  writeFile(cache / FILE_TEXT, text)
  var
    output = ""
    code = CODES_MISSING[1]
  try:
    let process = startProcess(line, options = {poEvalCommand, poParentStreams})
    code = process.waitForExit
    process.close
    if fileExists(cache / FILE_OUTPUT): output = readFile(cache / FILE_OUTPUT)
  except OSError as e: output = e.msg
  let last = if output.strip.len == 0: "no output" else: output.strip.splitLines[^1]
  if code in CODES_MISSING:
    result.reason = "compiler did not run: " & last
    return
  result.errors = output.toErrors
  if is_hinting: result.unused = output.toUnused
  result.is_clean = code == 0 and result.errors.len == 0
  if not result.is_clean and result.errors.len == 0: result.errors.add (0, last)


func cleanBut(checked: Checked; ignored: openArray[int]): Checked =
  ## Read check as clean where compiler ran and each error stands on zero-based line of `ignored`.
  ##   Caller reads errors of those lines itself.
  result = checked
  if not checked.is_clean and checked.reason.len == 0 and checked.errors.len > 0 and
      checked.errors.allIt(it[0] - 1 in ignored):
    result.is_clean = true


proc checkedBackend*(
  text, directory, nim: string;
  defines: openArray[string];
  is_hinting = false;
  ignored: openArray[int] = [],
): tuple[checked: Checked, defines: seq[string]] =
  ## Check text as `checked` does, on C backend, else on JavaScript where C refuses it.
  ##   Check asks JavaScript as semantic pass asks file C rejects.
  ##   Defines name backend that answered.
  ##   Error on zero-based line of `ignored` leaves check clean, since caller reads it itself.
  result = (checked(text, directory, nim, defines, is_hinting).cleanBut(ignored), @defines)
  if result.checked.is_clean or result.checked.reason.len > 0: return
  let js = checked(text, directory, nim, @defines & @[BACKEND_JS], is_hinting).cleanBut(ignored)
  if js.is_clean: result = (js, @defines & @[BACKEND_JS])
