## cipra lo du'u le jitro samtci be lo minde be'o po'u `tools/build.nim` mapti le tarmi poi `koch`
##     tcidu lo minde ne'i ke'a
##   .i le pagbu poi cuxna lo minde cu selkra le linji po'u `case paramStr(1)` gi'e vasru ro minde
##       poi `koch` pilno ke'a ku'o ta'i lo jimca po'u `of "<subcommand>":` noi lidne `else:` to
##       `CASE_SCRIPT` .e `subcommandsDispatch` pe `checker.nim` pe `curator` toi
##   .i `koch` cpacu lo du'u xu kau le vi selgu'a cu ponse `drive` .a `head` .a `system` kei le
##       pagbu po'o to `CONTRIBUTOR.md` toi
##   .i se ki'u bo `runner` smali'a ro minde poi `koch` na ka'e tcidu ke'a
##
## ni'o lo mupli cu terfa'i de'i `2026-11-11` bu'u lo jimca be `git` be'o pe le samtci pe lo
##     mivyselci'a
##   .i le pagbu poi cuxna lo minde cu pu selkra `case arguments[0]`
##   .i se ki'u bo `koch` pu tcidu no minde pe le jitro samtci
##   .i `koch drive` pu jitro no da
##   .i `koch list-packages` pu cusku no bakfu pe le vi selgu'a
##
## ni'o `readSubcommands` fukpi `subcommandsDispatch`
##   .i ki'u bo le vi selgu'a cu cpacu no datnyvei pe `curator`
##   .i le jitro samtci cu se tcidu ta'i lo selci'a ca lo nu fanva kei gi'e vasru no linji poi
##       selpli vi

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[strutils, unittest]


const  # lo stodi pe le cipra pe le jitro samtci
  TEXT_SCRIPT = staticRead("../../tools/build.nim")  ## le jitro samtci poi selpu'i
  OPENING_DISPATCH = "case paramStr(1)"
    ## le linji poi le pagbu poi cuxna lo minde cu selkra ke'a to `CASE_SCRIPT` pe `curator` toi
  MARK_BRANCH = "of \""
    ## lo krasi be lo jimca poi cusku pa minde to `MARK_DISPATCH` pe `curator` toi
  CLOSING_DISPATCH = "else:"
    ## le linji poi le pagbu poi cuxna lo minde cu selfa'o ke'a to `CASE_END` pe `curator` toi
  SUBCOMMANDS_KOCH = ["drive", "head", "system"]
    ## lo minde pe le jitro samtci ge'u zi'e poi `koch` pilno ke'a
    ##   .i le vi selgu'a cu ponse ro le minde



func readSubcommands(text: string): seq[string] =
  ## tcidu lo minde poi le jitro samtci cu cuxna ke'a ku'o ta'i lo nu `koch` tcidu le minde
  ##   .i tcidu lo cmene poi se sitna ne'i ro jimca poi se lidne le linji poi le pagbu poi cuxna lo
  ##       minde cu selkra ke'a ku'o gi'e lidne le linji poi le pagbu cu selfa'o ke'a
  var is_inside = false
  for line in text.splitLines:
    let stripped = line.strip
    if stripped.startsWith(OPENING_DISPATCH):
      is_inside = true
      continue
    if not is_inside: continue
    if stripped == CLOSING_DISPATCH: break
    if not stripped.startsWith(MARK_BRANCH): continue
    let subcommand = stripped[MARK_BRANCH.len .. ^1].split('"')[0]
    if subcommand.len > 0 and subcommand notin result: result.add subcommand



suite "Internal: Build script":
  test "Build script dispatches each subcommand that koch reaches, where koch reads dispatch":
    let subcommands = TEXT_SCRIPT.readSubcommands
    checkpoint "le cipra cu tcidu lo minde po'u `" & $subcommands & "`"
    for subcommand in SUBCOMMANDS_KOCH:
      # ja'i `CASE_SCRIPT` pe `curator` `koch` cpacu lo minde le pagbu po'o
      check subcommand in subcommands  # `CASE_SCRIPT` pe `curator`
