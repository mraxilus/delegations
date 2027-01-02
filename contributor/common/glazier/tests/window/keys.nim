## Name keys of controls as page does, so suites play what was recorded there.

{.experimental: "strictFuncs".}

import std/strutils

import ../../src/glazier/controls


func toKey*(name: string): KeyControl =
  ## Name key as page does.
  case name
  of "ArrowLeft": KeyControl.Left
  of "ArrowRight": KeyControl.Right
  of "ArrowUp": KeyControl.Up
  of "ArrowDown": KeyControl.Down
  of "Home": KeyControl.Home
  of "End": KeyControl.End
  of "Backspace": KeyControl.Backspace
  of "Delete": KeyControl.Delete
  of "Insert": KeyControl.Insert
  of "Tab": KeyControl.Tab
  of "Enter": KeyControl.Enter
  of "Escape": KeyControl.Escape
  of "a": KeyControl.A
  of "c": KeyControl.C
  of "v": KeyControl.V
  of "x": KeyControl.X
  of "y": KeyControl.Y
  of "z": KeyControl.Z
  else: KeyControl.Letter


func toKeys*(name: string): (KeyControl, set[Modifier]) =
  ## Name key and those that are held with it, whose names stand before its own.
  let parts = name.split('+')
  result[0] = parts[^1].toKey
  for modifier in Modifier:
    if $modifier in parts: result[1].incl modifier

func unquoted*(words: string): string = words.strip(chars = {'"'})
  ## Read text that recording puts in quotes where it holds blank.
