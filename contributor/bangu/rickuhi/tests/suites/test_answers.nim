## Hold what each search takes as number in answer of model, on each backend.
##   JavaScript knows no whole number apart from others, and its `getInt` fails past 32 bits.
##   So number counts by its value, and answer with number past every list gives nothing.

{.experimental: "strictFuncs".}

import std/[options, strutils, unittest]

import ricysoho

import ../../src/rickuhi


const  #  List numbers as model could write them, and texts that each search reads.
  WHOLE = ["$1", "$1.0", "$1e0"]  ## List forms of one whole number.
  OTHERS = [
    "$1.5", "\"$1\"", "-$1", "0", "101", "4294967297", "4294967386", "99999999999999999999",
    "1e300", "null", "true", "[$1]",
  ]
    ## List what names no line, no repair and no chance, two of them so past 32 bits.
  TEXT_BROKEN = "mi klma le zarci"
  TEXT_SLIP = "mi nelci le mlatu"
  TEXT_PRONOUN = "la .alis. cu tavla lo ractu .i ri cmila"


proc isPicked(number, chance: string): bool =
  ## Test whether answer with number of repair and chance picks one.
  let
    fault = TEXT_BROKEN.faults(TEXT_BROKEN.readTextMarked.toNif)[0]
    answer = """{"repair": $1, "word": "klama", "chance": $2}"""
  TEXT_BROKEN.pick(fault, answer % [number, chance]).isSome


proc countSlips(sentence, chance: string): int =
  ## Count slips that answer gives, with number of line and chance.
  let answer = """{"slips": [{"sentence": $1, "written": "mlatu", "meant": "gerku",
"chance": $2}]}"""
  TEXT_SLIP.slips(TEXT_SLIP.passages[0], answer % [sentence, chance]).len


proc isReferred(chance: string): bool =
  ## Test whether answer with chance names what writer meant.
  let use = TEXT_PRONOUN.uses(TEXT_PRONOUN.readTextMarked.toNif)[0]
  TEXT_PRONOUN.referent(use, """{"meant": "la .alis", "chance": $1}""" % chance).isSome



suite "Internal: Numbers of Answers":
  test "Whole number counts by its value, however model writes it":
    for form in WHOLE:
      checkpoint form
      check isPicked(form % "1", form % "95")
      check countSlips(form % "1", form % "95") == 1
      check (form % "95").isReferred


  test "Other number, and value of other kind, gives nothing and raises nothing":
    for form in OTHERS:
      checkpoint form
      check not isPicked(form % "1", "95")
      check not isPicked("1", form % "95")
      check countSlips(form % "1", "95") == 0
      check countSlips("1", form % "95") == 0
      check not (form % "95").isReferred
