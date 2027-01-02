## zbasu pa cmalu cartu po'u `CFF` mu'i lo cipra to `tools/outlines.nim` .e `5176` toi
##   .i re cipra cu pilno ti
##   .i se ki'u bo ti na pagbu pa cipra
##   .i ro pagbu cu lidne le drata ta'i le porsi pe la'o gy. FontForge .gy.
##   .i la'e di'u cu se porsi ne'i ro krasi lertai be lo lerfu pe la zbalermorna

{.experimental: "strictFuncs".}

import std/[sequtils, strutils]

import ../../tools/outlines


const
  (WIDTH_PLAIN*, WIDTH_NOMINAL*) = (600, 353)
    ## le ni ganra be pa tarmi poi cusku no namcu be'o .e le ni ganra poi pa namcu cu se jmina ke'a
  MADE_PRIVATE = 12  ## le klani be lo bivjetka be le sivni liste


func indexed(items: openArray[string]): string =
  ## pa liste be lo selci'a to `5176, 5` toi
  result = items.len.toBytes16
  if items.len == 0: return
  result.add char(2)
  var at = 1
  for item in @items & "":
    result.add at.toBytes16
    at += item.len
  result.add items.join


func entry(key: int, numbers: varargs[int]): string =
  ## pa cmima be pa liste be lo namcu be'o poi se cmene to `5176, 4` toi
  numbers.mapIt(char(28) & it.toBytes16).join & char(key)


func tableMade*(
  codes: openArray[string], parts: openArray[string] = [], is_named = false
): tuple[table: string, at_shapes: int] =
  ## pa cartu poi vasru ro tarmi pe `codes` ku'o .e le stuzi be le liste be ri
  ##   .i `parts` cu se cpedu ta'i pa stuzi pe le sivni liste
  ##   .i ro lertarmi cu ponse pa cmene va'o lo nu `is_named` cu jetnu
  func opened(at_names, at_shapes, at_private: int): string =
    ## ro pagbu poi lidne lo tarmi
    "\x01\x00\x04\x02" & ["A"].indexed & [(if is_named: entry(5, 0, 0, 0, 0) & entry(15, at_names)
        else: "") &
        entry(17, at_shapes) & entry(18, MADE_PRIVATE, at_private)].indexed & "\0\0\0\0"
  let
    shapes = codes.indexed
    names = if is_named: "\x01\x00\x01" & char(codes.len - 2) else: ""
    at_names = opened(0, 0, 0).len
    at_shapes = at_names + names.len
  (opened(at_names, at_shapes, at_shapes + shapes.len) & names & shapes &
      entry(20, WIDTH_PLAIN) & entry(21, WIDTH_NOMINAL) & entry(19, MADE_PRIVATE) &
      parts.indexed, at_shapes)
