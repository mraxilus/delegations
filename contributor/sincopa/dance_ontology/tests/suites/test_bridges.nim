## Hold library of app to what Kotlin calls: same routines, each with same arguments in same order.
##   Java finds each routine by its name alone, and only as it is called on phone.
##     Name or argument that differs would break app there, and no compiler reads both sides.

{.experimental: "strictFuncs".}

import std/[os, strutils, tables, unittest]


const
  PATH_PROJECT = currentSourcePath().parentDir.parentDir.parentDir
  PREFIX = "Java_dance_Core_"
  LUT_NIM_BY_KOTLIN = {
    "Long": "int64", "Int": "cint", "Boolean": "bool", "Double": "cdouble", "Float": "cfloat",
    "ByteArray": "ByteArray", "ShortArray": "ShortArray", "FloatArray": "FloatArray"
  }.toTable
    ## Name type of Nim for each one that crosses.


func between(text, opening, closing: string): string =
  ## Get what stands between first opening and closing that follows it.
  let start = text.find(opening) + opening.len
  text[start ..< text.find(closing, start)]


func plain(name: string): string = name.replace("_", "").toLowerAscii
  ## Write name as both languages do, whose cases differ (`isNew`, `is_new`).


func readKotlin(text: string): Table[string, seq[string]] =
  ## Get each argument of each routine that Kotlin names, with its type, and last what it returns.
  for part in text.split("external fun ")[1..^1]:
    let
      name = part[0..<part.find('(')]
      after = part[part.find(')') + 1 .. ^1].splitLines[0].strip
    for argument in part.between("(", ")").split(','):
      if ':' notin argument: continue
      let (named, kind) = (argument.split(':')[0].strip, argument.split(':')[1].strip)
      result.mgetOrPut(name, @[]).add named.plain & ": " & LUT_NIM_BY_KOTLIN[kind]
    let kind = if after.startsWith(":"): LUT_NIM_BY_KOTLIN[after[1..^1].strip] else: ""
    result.mgetOrPut(name, @[]).add kind


func readNim(text: string): Table[string, seq[string]] =
  ## Get same of each routine that library exports, past environment and class.
  for part in text.split("\nproc ")[1..^1]:
    let pragma = "exportc: \"" & PREFIX
    if pragma notin part: continue
    let name = part.between(pragma, "\"")
    var arguments: seq[string]
    for group in part.between("(", ")").split(';'):
      let kind = group.split(':')[1].strip
      for named in group.split(':')[0].split(','): arguments.add named.strip.plain & ": " & kind
    let after = part[part.find(')') + 1 ..< part.find("{.")].strip(chars = {':', ' ', '\n'})
    doAssert arguments[0..1] == ["env: Env", "class: Handle"]
    result[name] = arguments[2..^1] & after


suite "Internal: Bridge of the app":
  test "library exports each routine that Kotlin calls, with same arguments, and no other":
    let
      kotlin = readFile(PATH_PROJECT / "phone" / "android" / "Core.kt").readKotlin
      nim = readFile(PATH_PROJECT / "phone" / "bridge.nim").readNim
    check kotlin.len >= 20
    for name, arguments in kotlin:
      checkpoint name
      check nim.getOrDefault(name) == arguments
    for name in nim.keys: check name in kotlin
