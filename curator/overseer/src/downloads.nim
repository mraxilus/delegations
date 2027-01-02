## Read what shell text downloads from outside, and refuse download that nobody read about first.
##   Architect ruled that delegate reads publisher, source and age of each download in command of
##       its own, before command that takes it (#1525D38).
##     Package runs code as it installs, with all that session can read.
##   Each row of `DOWNLOADERS` is one way to bring something in, so new manager costs one row.
##   Verdict reads three facts: names command downloads, locks of tree, and transcript of session.
##     Lock names package that somebody read as it came in, so it asks for no read.
##     Transcript shows each earlier command, so delegate keeps no list by hand.
##   Cost: download inside script, behind variable, or by way no row names, passes unread.
##   Cost: transcript shows that delegate asked about name, and never what it concluded.
##     Reading holds both.
##   Cost: transcript is read whole, yet only for download no lock names.
##     Transcript of 343 MB took 0.3 s for rare name and 2.5 s for `git`, which stands in thousands
##         of its lines (debug build, container, 2027-01-01).

{.experimental: "strictFuncs".}

import std/[json, options, os, sequtils, strutils]
import ./[checks, findings, hooks]
from ./lags import ADDRESS_REPOSITORY
from ./transcripts import linesHolding
from ./tree import fieldsGit


type Download* = object  ## Define one download from outside that command asks for.
  tool*: string  ## Name tool that takes it, such as `pip`.
  name*: string  ## Name its package, its publisher as `owner/repository`, or its host.


const  #  List ways to download, and how words of each one read.
  DOWNLOADERS = [
    (tools: @["apk"], subcommands: @["add"], is_one: false),
    (
      tools: @["apt", "apt-get", "brew", "conda", "dnf", "gem", "mamba", "nimble", "yum"],
      subcommands: @["install"],
      is_one: false,
    ),
    (tools: @["atlas"], subcommands: @["use"], is_one: false),
    (tools: @["bun", "npm", "pnpm", "yarn"], subcommands: @["add", "i", "install"], is_one: false),
    (tools: @["bun", "npm", "pnpm", "yarn"], subcommands: @["dlx", "exec", "x"], is_one: true),
    (tools: @["bunx", "npx", "pnpx", "uvx"], subcommands: @[""], is_one: true),
    (tools: @["cargo"], subcommands: @["add", "install"], is_one: false),
    (tools: @["docker", "podman"], subcommands: @["pull"], is_one: true),
    (tools: @["gh"], subcommands: @["repo clone"], is_one: true),
    (tools: @["git"], subcommands: @["clone"], is_one: true),
    (tools: @["go"], subcommands: @["get", "install"], is_one: false),
    (tools: @["go"], subcommands: @["run"], is_one: true),
    (tools: @["hf", "huggingface-cli"], subcommands: @["download"], is_one: true),
    (tools: @["pip", "pip3"], subcommands: @["download", "install"], is_one: false),
    (tools: @["pipx"], subcommands: @["install", "run"], is_one: true),
    (tools: @["uv"], subcommands: @["add", "pip install", "tool install"], is_one: false),
    (tools: @["uv"], subcommands: @["tool run"], is_one: true),
    (tools: @["yarn"], subcommands: @["global add"], is_one: false),
  ]
    ## List tools that download what their words name, each with subcommands that do.
    ##   Where `is_one`, first word alone names download, and rest go to what runs.
  TOOL_GIT = "git"  ## Name tool that clones, and whose every other subcommand but one asks nobody.
  SUBCOMMAND_ASKING = "ls-remote"  ## Name subcommand of git that asks other host.
  TOOLS_ADDRESS = ["curl", "wget"]  ## List tools that download from address.
  TOOLS_ASKING = ["apt-cache", "gh"]
    ## List tools beside those that download, whose command can ask who publishes something.
  TOOLS_NODE = ["bun", "bunx", "npm", "npx", "pnpm", "pnpx", "yarn"]
    ## List tools whose flags of `FLAGS_NODE` name package.
  MARK_CALL = "\"tool_use\""  ## Spell kind of item that is call, as line of transcript holds it.
  TOOLS_WEB = ["WebFetch", "WebSearch"]  ## List tools of harness that read page or search.
  WORDS_BEFORE = [
    "!", "command", "do", "else", "env", "exec", "if", "nice", "nohup", "stdbuf", "sudo", "then",
    "time", "timeout", "until", "while", "xargs", "{",
  ]
    ## List words that stand before command and run it, `sh` keywords among them.
  FLAGS_NAMING = ["--call", "--from", "--git", "--package"]
    ## List flags whose value names download, or command that opens with one.
    ##   They count right after subcommand, since later flag belongs to what runs.
  FLAGS_NODE = ["-c", "-p"]  ## List short flags of same kind, for `TOOLS_NODE` alone.
  FLAGS_DRY = ["--dry-run", "--no-install", "--simulate"]
    ## List flags under which tool downloads nothing.
  FLAG_DRY_APT = "-s"  ## Spell short flag of same kind, for `apt` and `apt-get` alone.
  FLAGS_VALUE = [
    "--abi", "--branch", "--cache-dir", "--config", "--constraint", "--depth", "--dest",
    "--editable", "--extra-index-url", "--features", "--filter", "--find-links", "--index-url",
    "--jobs", "--local-dir", "--loglevel", "--name", "--no-binary", "--only-binary", "--origin",
    "--path", "--platform", "--prefix", "--progress-bar", "--python", "--python-version",
    "--reference", "--registry", "--repo-type", "--requirement", "--revision", "--root",
    "--root-user-action", "--tag", "--target", "--timeout", "--version", "--with", "--workspace",
    "-C", "-b", "-c", "-d", "-e", "-f", "-i", "-j", "-n", "-o", "-p", "-r", "-t", "-w",
  ]
    ## List flags whose next word is value that names no download.
  FLAGS_SCRIPT = ["-c", "-e", "-m", "-p"]
    ## List flags by which interpreter takes its program from words, and so data from input.
  FLAG_SCRIPT_SHELL = "-c"  ## Spell only such flag of shell, whose `-e` is setting.
  FLAG_MODULE = "-m"  ## Spell flag by which Python runs module, as `python3 -m pip`.
  RUNNERS_INPUT = ["bash", "dash", "ksh", "node", "perl", "python", "python3", "ruby", "sh", "zsh"]
    ## List interpreters that run what their input holds.
  RUNNERS_FILE = @RUNNERS_INPUT & @[".", "source"]
    ## List commands that run file they name, as `bash <(curl ...)`.
  UNPACKERS = ["bsdtar", "gunzip", "tar", "unzip", "xz", "zstd"]
    ## List tools that unpack what their input holds.
  ENDINGS_RUN = [
    ".7z", ".appimage", ".apk", ".bat", ".bin", ".bz2", ".cjs", ".deb", ".dll", ".dmg", ".exe",
    ".gem", ".gguf", ".gz", ".jar", ".js", ".mjs", ".msi", ".nim", ".onnx", ".pkl", ".ps1", ".pt",
    ".pth", ".py", ".rb", ".rpm", ".safetensors", ".sh", ".so", ".tar", ".tgz", ".ts", ".vsix",
    ".wasm", ".whl", ".xz", ".zip", ".zst",
  ]
    ## List endings of file that runs, that unpacks to what runs, or that holds weights.
    ##   Address of other ending is page or document that delegate reads, so it passes.
  ENDINGS_LOCAL = [".deb", ".gz", ".go", ".rpm", ".tar", ".tgz", ".whl", ".zip"]
    ## List endings of word that is file of this machine, where package manager takes it.
  HOSTS_SHARED = [
    "bitbucket.org", "codeberg.org", "codeload.github.com", "github.com", "gitlab.com",
    "huggingface.co", "raw.githubusercontent.com",
  ]
    ## List hosts that many publishers share, where first two parts of path name one.
  HOSTS_LOCAL = ["127.0.0.1", "localhost"]  ## List hosts of this machine.
  OURS = ADDRESS_REPOSITORY.split("://", maxsplit = 1)[1].split('/', maxsplit = 1)[1]
    ## Name this repository, as `owner/repository`.
  LOCKS = [("*atlas.lock", @["atlas"]), ("*package-lock.json", @TOOLS_NODE)]
    ## Pair pattern of lock with tools whose packages it names.
  INSTALLERS_SKILL = ["add-skill", "openskills", "skills"]
    ## List packages that install skills from outside into repository or home.
  LETTERS_NAME = Letters + Digits + {'-', '_'}
    ## List characters that go on with name, so `left-pad` stands in no `left-pads`.
  PATHS_UNKEPT = ["-", "/dev/null"]  ## List names of file under which nothing is kept.
  TOOL_MODE = "chmod"  ## Name tool that lets file run.


func toName(text: string): string =
  ## Read name under which delegate can ask about download: package, `owner/repository` or host.
  ##   Package loses its version and its extras, so `skills@latest` names `skills`.
  ##   Value that holds command, as after `npx -c`, names its first word.
  ##   Empty for local path, for host of this machine, and where variable hides name.
  var
    rest = text.strip.split(Whitespace, maxsplit = 1)[0]
    is_address = true
  if rest.len == 0 or rest[0] in {'$', '.', '/', '~'} or rest.startsWith("file:"): return
  if "://" in rest: rest = rest.split("://", maxsplit = 1)[1]
  elif rest.startsWith("git@"): rest = rest[4..^1].replace(':', '/')
  elif rest.startsWith("github:"): rest = "github.com/" & rest[7..^1]
  else: is_address = false

  # Name publisher on host that many share, else host.
  #   Account before `@` of host is no part of its name.
  var parts = rest.split({'/', '?', '#'})
  if is_address: parts[0] = parts[0].split('@')[^1].split(':')[0]
  if parts[0] in HOSTS_SHARED:
    if parts.len < 3: return  # Variable hides publisher, as in `https://github.com/$1`.
    result = parts[1] & "/" & parts[2].split('@')[0]
    result.removeSuffix(".git")
  elif is_address:
    if parts[0] notin HOSTS_LOCAL: result = parts[0]
  elif '*' notin rest and '{' notin rest and not ENDINGS_LOCAL.anyIt(rest.endsWith(it)):
    let stop = rest.find({'!', ',', ':', ';', '<', '=', '>', '@', '[', '~'}, start = 1)
    result = if stop < 0: rest else: rest[0..<stop]
  if '$' in result or '`' in result: result = ""


func atCommand(words: openArray[Word]): int =
  ## Locate word that names tool, past words that only run it, and past `python3 -m`.
  ##   Cost: flag of such word that takes value, as `sudo -u name`, hides tool.
  while result < words.high:
    let text = words[result].text
    if text notin WORDS_BEFORE and ('=' notin text or text[0] == '-') and
        (result == 0 or text.len == 0 or text[0] notin Digits + {'-'}):
      break
    inc result
  if words[result].text.lastPathPart.startsWith("python") and result + 2 < words.len and
      words[result + 1].text == FLAG_MODULE:
    result += 2


func tool(words: openArray[Word]): string =
  ## Name tool that command runs, without its folder.
  words[words.atCommand].text.lastPathPart


func isRedirection(text: string): bool =
  ## Decide whether word sends output to file or reads input from one, as `2>log` and `<` do.
  let bare = text.strip(trailing = false, chars = Digits)
  bare.len > 0 and bare[0] in {'<', '>'}


func isTakingInput(words: openArray[Word]): bool =
  ## Decide whether command runs or unpacks what pipe feeds it, as `| sh` does.
  if not words[0].is_piped: return false
  let name = words.tool
  if name in UNPACKERS: return true
  if name notin RUNNERS_INPUT: return false
  let
    rest = words[words.atCommand + 1 .. ^1].mapIt(it.text)
    flags = if name in SHELLS: @[FLAG_SCRIPT_SHELL] else: @FLAGS_SCRIPT
  "-s" in rest or "-" in rest or
    rest.allIt((it.startsWith("-") or it.isRedirection) and it[0..min(1, it.high)] notin flags)


func isRunningFile(words: openArray[Word]): bool =
  ## Decide whether command runs file that `<(...)` after it gives, as `bash <(curl ...)` does.
  ##   Later operand is data, as in `python3 read.py <(curl ...)`.
  words.tool in RUNNERS_FILE and words[^1].text == "<" and
    words[words.atCommand + 1 ..< words.high].allIt(it.text.startsWith("-"))


func isSaving(words: openArray[Word]): bool =
  ## Decide whether `curl` or `wget` keeps what it reads in file, rather than show it.
  let is_wget = words.tool == "wget"
  result = is_wget
  for k, word in words:
    let
      text = word.text
      is_short = text.startsWith("-") and not text.startsWith("--")
      next = if k < words.high: words[k + 1].text else: ""
      flag = if is_wget: 'O' else: 'o'  # Short flag whose value names file.
    if text == "--spider" or text == "--head" or (not is_wget and is_short and 'I' in text):
      return false
    if text.startsWith(">"):
      result = (if text.strip(chars = {'>'}).len > 0: text.strip(chars = {'>'}) else: next) notin
        PATHS_UNKEPT
    elif text.startsWith("--output"): result = next notin PATHS_UNKEPT
    elif is_short and flag in text:
      let value = text[text.find(flag) + 1 .. ^1]
      result = (if value.len > 0: value else: next) notin PATHS_UNKEPT
    elif text.startsWith("--remote-name") or (is_short and 'O' in text): result = true


func namesAddress(words: openArray[Word]; is_taken: bool): seq[string] =
  ## Name publisher of each address `curl` or `wget` downloads what runs from.
  ##   File runs where other command takes it as input (`is_taken`), or where its ending says so.
  ##     Ending is read from address and from name of file that keeps it.
  func isRunning(text: string): bool =
    ## Decide whether ending says that file runs, past query of address.
    let bare = text.split({'?', '#'})[0].toLowerAscii
    for ending in ENDINGS_RUN:
      if bare.endsWith(ending): return true

  if not is_taken and not (words.isSaving and words.anyIt(it.text.isRunning)): return
  for word in words:
    if "://" in word.text: result.add word.text.toName


func namesPackage(words: openArray[Word]): seq[string] =
  ## Name each package, image or repository that command downloads through row of `DOWNLOADERS`.
  let
    name = words.tool
    rows = DOWNLOADERS.filterIt(name in it.tools)
  if rows.len == 0: return
  var
    plain: seq[string]  # Words that are neither flag nor value of one.
    named: seq[string]  # Values of flags that name download.
    k = words.atCommand + 1
  while k < words.len:
    let
      text = words[k].text
      parts = text.split('=', maxsplit = 1)
      is_at_package = rows.anyIt(plain.join(" ") in it.subcommands)
    if text in FLAGS_DRY or (text == FLAG_DRY_APT and name.startsWith("apt")): return
    if is_at_package and (parts[0] in FLAGS_NAMING or (name in TOOLS_NODE and text in FLAGS_NODE)):
      if parts.len == 1: inc k
      if k < words.len: named.add (if parts.len == 2: parts[1] else: words[k].text)
    elif text in FLAGS_VALUE: inc k
    elif text.isRedirection:
      if text[^1] in {'<', '>'}: inc k  # File of redirection stands as next word.
    elif not text.startsWith("-"): plain.add text
    inc k
  for (_, subcommands, is_one) in rows:
    for subcommand in subcommands:
      let opening = subcommand.splitWhitespace
      if plain.len < opening.len or plain[0..<opening.len] != opening: continue
      var rest = plain[opening.len..^1]
      if is_one: rest = if named.len > 0 or rest.len == 0: @[] else: rest[0..0]
      if name == TOOL_GIT: rest.keepItIf(':' in it)  # Path of local clone holds none.
      return (named & rest).mapIt(it.toName)


func downloads*(command: string; is_run = false): seq[Download] =
  ## Read each download from outside this repository that shell text asks for, each once.
  ##   Words split as shell splits them (`wordsShell`), so quoted text downloads nothing.
  ##   Script that shell runs reads as shell text of its own; `is_run` says that text is one.
  ##     `sh -c "$(curl ...)"` runs what it reads, so its address is download of any ending.
  let commands = command.wordsShell
  for k, words in commands:
    let
      at = words.atCommand
      script = words.toOpenArray(at, words.high).scriptShell
    if script.isSome:
      result.add script.get.downloads(is_run = true)
      continue
    let
      tool = words.tool
      names =
        if tool notin TOOLS_ADDRESS: words.namesPackage
        else:
          # Download runs as script, through pipe, as file of other command, or once it may run.
          words.namesAddress(
            (is_run and command.strip[0] in {'$', '`'}) or
              (k < commands.high and commands[k + 1].isTakingInput) or
              (k > 0 and commands[k - 1].isRunningFile) or
              (words.isSaving and commands[k + 1 .. ^1].anyIt(it.tool == TOOL_MODE))
          )
    for name in names:
      if name.len > 0 and name != OURS: result.add Download(tool: tool, name: name)
  result = result.deduplicate


func toPlain(text: string): string = text.toLowerAscii.replace('_', '-')
  ## Drop case, and write `_` as `-`, since registries read either as one name.


func isNaming(text, name: string): bool =
  ## Decide whether text holds name as word of its own, both in plain form (`toPlain`).
  var at = text.find(name)
  while at >= 0:
    let stop = at + name.len
    if (at == 0 or text[at - 1] notin LETTERS_NAME) and
        (stop == text.len or text[stop] notin LETTERS_NAME):
      return true
    at = text.find(name, at + 1)


func isAsking(command, name: string): bool =
  ## Decide whether command asks about name in plain form, and downloads nothing of it.
  ##   Tool that downloads also asks, as `npm view` does, save git, where `ls-remote` alone asks.
  ##     So `grep` or `git commit` over name asks nobody.
  ##   Question names it in own words, or through variable, as `for p in foo; do npm view $p`.
  ##   Cost: post through `gh` whose text holds name reads as question too.
  if not command.toPlain.isNaming(name): return false
  if command.downloads.anyIt(it.name.toPlain == name): return false
  for words in command.wordsShell:
    let
      tool = words.tool
      is_question =
        if tool == TOOL_GIT: words.anyIt(it.text == SUBCOMMAND_ASKING)
        else:
          tool in TOOLS_ADDRESS or tool in TOOLS_ASKING or DOWNLOADERS.anyIt(tool in it.tools)
    if is_question and words.anyIt(it.is_expanded or it.text.toPlain.isNaming(name)): return true


proc isAnswered(transcript, id: string): bool =
  ## Decide whether answer of call came back, and not as error.
  for line in transcript.linesHolding([id]):
    let e =
      try: line.parseJson
      except JsonParsingError, ValueError: continue
    for item in e{"message", "content"}.getElems:
      if item{"tool_use_id"}.getStr == id and not item{"is_error"}.getBool: return true


proc isRead*(transcript, name: string): bool =
  ## Decide whether earlier call of transcript asked about name, and its answer came back.
  ##   Call asks through command (`isAsking`), or through tool of harness that reads page.
  ##   Answer that came back as error tells nothing, and so does call still open.
  ##     So one message that asks and downloads side by side is refused.
  ##   Line is parsed only where it holds call and name as word of its own, since usual name, as
  ##       `git`, stands in thousands of lines.
  ##   Cost: question that spells name in third way, as `PyYaml` for `pyyaml`, goes unseen.
  let plain = name.toPlain
  for line in transcript.linesHolding([name, plain, plain.replace('-', '_')].deduplicate):
    if MARK_CALL notin line or not line.toPlain.isNaming(plain): continue
    let e =
      try: line.parseJson
      except JsonParsingError, ValueError: continue
    for item in e{"message", "content"}.getElems:
      let
        tool = item{"name"}.getStr
        input = item{"input"}
      if (tool == "Bash" and input{"command"}.getStr.isAsking(plain)) or
          (tool in TOOLS_WEB and ($input).toPlain.isNaming(plain)):
        if transcript.isAnswered(item{"id"}.getStr): return true


proc pathsTranscript(data: JsonNode): seq[string] =
  ## Locate transcript of session that hook names, then that of subagent where one calls.
  ##   Harness names session's alone, and gives id of subagent beside it.
  result = @[data{"transcript_path"}.getStr]
  let agent = data{"agent_id"}.getStr
  if agent.len > 0:
    result.add result[0].changeFileExt("") / "subagents" / ("agent-" & agent & ".jsonl")


proc checkDownloads*(root: string; data: JsonNode): seq[Finding] =
  ## Report each download of Bash call that no lock names and nobody asked about before.
  ##   Root gives locks, and hook data gives command and transcript.
  ##   Transcript that reads as nothing passes call, since no verdict stands on it.
  var wanted = data{"tool_input", "command"}.getStr.downloads
  for (pattern, tools) in LOCKS:
    if not wanted.anyIt(it.tool in tools): continue
    for path in fieldsGit(root, ["ls-files", "-z", "--", pattern]):
      let lock =
        try: readFile(root / path)
        except IOError: continue  # Git lists lock that move of project took off disk.
      wanted.keepItIf(
        it.tool notin tools or
          ("\"" & it.name & "\"" notin lock and "/" & it.name & "\"" notin lock)
      )
  if wanted.len == 0: return
  var transcript = ""
  for path in data.pathsTranscript:
    try: transcript.add readFile(path)
    except IOError: discard
  if transcript.len == 0: return
  for name in wanted.mapIt(it.name).deduplicate:
    if transcript.isRead(name): continue
    result.add finding(
      "",
      0,
      Check.DownloadUnread,
      "Delegate reads publisher, source and age of each download before it takes it, in command " &
        "of its own (GUIDE.md, How to add a dependency); got `" & name & "`.",
      help = "ask in command that downloads nothing, as `npm view " & name & "`, `gh api`, " &
        "`curl` of its page or WebFetch, read answer, then call this one again",
    )


func checkInstallers*(command: string): seq[Finding] =
  ## Report command that runs or installs known installer of skills.
  ##   Each skill here is written here: skill is text delegate obeys, with scripts it can run
  ##       (row 38 of #1525).
  ##   Scoped package is package of its own, so `@a/skills` passes.
  ##   Cost: installer of other name passes here, and so do plugin that holds skill, and skill that
  ##       `git clone` or `curl` brings. Reading holds those.
  for taken in command.downloads:
    let name = taken.name
    if taken.tool notin TOOLS_NODE or name[0] == '@' or name.lastPathPart notin INSTALLERS_SKILL:
      continue
    return @[finding(
      "",
      0,
      Check.InstallerSkill,
      "Each skill is written in this repository, and none is installed from outside " &
        "(CURATOR.md, Repository map); got `" & name & "`.",
      help = "ask for what skill does on issue labelled `curator`",
    )]
