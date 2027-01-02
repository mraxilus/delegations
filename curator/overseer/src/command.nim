## Parse command line of koch into options that its subcommands read.
##   Root `koch.nim` holds usage and dispatch, and suite reaches neither, so parser stands here.
##   Failure says which argument stopped parse, and echoes it, so typo reads as typo.
##     Koch prints it below usage, which is longer than screen.
##   Subcommand names each option that it does not read (`unread`), so typo of one passes no
##       subcommand.
##     Cost: option with no text, as `--branch:`, reads as unset, and so does `--root:.`.
##       So subcommand that reads neither passes them unnamed.
##
##   Cost: usage in `koch.nim` spells each option again.
##     `checker.nim` reads that text to judge options that records name.

{.experimental: "strictFuncs".}

import std/[parseopt, sequtils, strutils]


const  #  Spell values that option `--form` takes.
  FORM_TERMINAL* = "terminal"  ## Spell value of `--form` that prints finding in terminal form.
  FORM_LINE* = "line"  ## Spell value of `--form` that prints each finding on one line.
  SUBCOMMANDS_LISTING = ["build-home", "fetch-assets", "fix", "merges", "name-pages", "roll"]
    ## List subcommands that take more than one argument: files, pull requests, or prefixes of keys.


type  #  Define options that subcommands of koch read.
  Flag* = enum  ## Define option subcommand may read, as command line spells it.
    Root = "root"
    Branch = "branch"
    Base = "base"
    Beside = "beside"
    All = "all"
    Recent = "recent"
    Drive = "drive"
    Head = "head"
    Costs = "costs"
    Node = "node"
    Windows = "windows"
    Newer = "newer"
    Write = "write"
    DryRun = "dry-run"
    FormFinding = "form"

  Options* = object  ## Define parsed command line.
    command*: string
    project*: string
    rest*: seq[string]
    root*: string = "."
    branch*: string
    base*: string
    beside*: string  ## Locate tree whose projects stand in for those that lock pins.
    is_all*: bool
    is_recent*: bool
    is_drive*: bool
    is_head*: bool
    is_costs*: bool
    is_node*: bool
    is_windows*: bool
    is_newer*: bool
    is_write*: bool
    is_dry_run*: bool
    form*: string  ## Hold form `--form` names, as given; empty where none.


proc parseOptions*(arguments: openArray[string]): tuple[options: Options, failure: string] =
  ## Parse arguments, and say why where one stands that koch does not take.
  ##   Failure is empty where parse holds, and names first such argument else.
  ##   Command stays empty where none is given, which `koch.nim` answers with usage alone.
  result.options = Options()  # Fills default of `root`, which `result` alone lacks.
  var parser = initOptParser(@arguments)
  for kind, key, value in parser.getopt():
    case kind
    of cmdArgument:
      # Third argument onward is refused for every subcommand but those of `SUBCOMMANDS_LISTING`.
      #   Refusing third argument everywhere would make those subcommands impossible.
      #   Accepting it everywhere would let typo pass as argument nothing reads.
      if result.options.command.len == 0: result.options.command = key
      elif result.options.project.len == 0: result.options.project = key
      elif result.options.command in SUBCOMMANDS_LISTING: result.options.rest.add key
      else:
        result.failure = "subcommand takes one argument at most; got `" & key & "` for `" &
          result.options.command & "`"
        return
    of cmdLongOption, cmdShortOption:
      let typed = (if kind == cmdLongOption: "--" else: "-") & key
      case key
      of $Root: result.options.root = value
      of $Branch: result.options.branch = value
      of $Base: result.options.base = value
      of $Beside: result.options.beside = value
      of $All: result.options.is_all = true
      of $Recent: result.options.is_recent = true
      of $Drive: result.options.is_drive = true
      of $Head: result.options.is_head = true
      of $Costs: result.options.is_costs = true
      of $Node: result.options.is_node = true
      of $Windows: result.options.is_windows = true
      of $Newer: result.options.is_newer = true
      of $Write: result.options.is_write = true
      of $DryRun: result.options.is_dry_run = true
      of $FormFinding:
        if value notin ["", FORM_TERMINAL, FORM_LINE]:
          result.failure = "option takes `" & FORM_TERMINAL & "` or `" & FORM_LINE & "`; got `" &
            value & "` for `" & typed & "`"
          return
        result.options.form = value
      else:
        result.failure = "koch takes no such option; got `" & typed & "`"
        return
    of cmdEnd: discard


func given*(options: Options): set[Flag] =
  ## Read options command line set; `--root:.` is default and reads as unset.
  if options.root != ".": result.incl Root
  if options.branch.len > 0: result.incl Branch
  if options.base.len > 0: result.incl Base
  if options.beside.len > 0: result.incl Beside
  if options.is_all: result.incl All
  if options.is_recent: result.incl Recent
  if options.is_drive: result.incl Drive
  if options.is_head: result.incl Head
  if options.is_costs: result.incl Costs
  if options.is_node: result.incl Node
  if options.is_windows: result.incl Windows
  if options.is_newer: result.incl Newer
  if options.is_write: result.incl Write
  if options.is_dry_run: result.incl DryRun
  if options.form.len > 0: result.incl FormFinding


func unread*(options: Options, flags: set[Flag], has_project = false): seq[string] =
  ## List each option and argument that command line sets and subcommand does not read, as typed.
  ##   Subcommand reads options of flags, and arguments only where it takes project.
  result = toSeq(options.given - flags).mapIt("--" & $it)
  if not has_project and options.project.len > 0: result.add options.project & options.rest


func flagsPackages*(options: Options): set[Flag] =
  ## List options that `list-packages` reads, by what it is asked for.
  ##   Options of plan choose among projects, so they count only beside `--costs`.
  ##     Project named, or no option, asks for packages of that project or of every one.
  ##   `--windows` asks for what build for Windows needs too, so it counts beside project alone.
  result = {Root, FormFinding}
  if options.project.len > 0: result.incl Windows
  if options.is_costs and options.project.len == 0: result.incl {Base, All, Costs}
