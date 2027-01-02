## zbasu lo cmalu cartu be lo tarmi be lo lertarmi mu'i lo cipra to `5176` .e `OpenType 1.9.1` toi
##   .i ci cipra cu pilno ti
##   .i se ki'u bo ti na pagbu pa cipra
##   .i ro pagbu cu lidne le drata ta'i le porsi pe la'o gy. FontForge .gy.
##   .i la'e di'u cu se porsi ne'i ro krasi lertai be lo lerfu pe la zbalermorna

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, tables]

import ../../tools/outlines


type Dot* = (int, int, bool)  ## pa stuzi pe pa korbi .e lo du'u le korbi cu pagre ri


const
  (WIDTH_PLAIN*, WIDTH_NOMINAL*) = (600, 353)
    ## le ni ganra be pa tarmi poi cusku no namcu be'o .e le ni ganra poi pa namcu cu se jmina ke'a
  MADE_PRIVATE = 12  ## le klani be lo bivjetka be le sivni liste
  SIZE_BASE = 1000  ## le klani be lo pagbu be pa `em` ne'i le krasi be lo latmo lerfu
  KEY_LINE* = 256 + 3
    ## pa cmene poi ponse re bivjetka to `5176, Table 9. UnderlinePosition` toi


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
  numbers.mapIt(char(28) & it.toBytes16).join & (if key < 256: $char(key)
      else: char(12) & char(key - 256))


func tableMade*(
  codes: openArray[string], parts, texts: openArray[string] = [], is_named = false
): tuple[table: string, at_shapes: int] =
  ## pa cartu poi vasru ro tarmi pe `codes` ku'o .e le stuzi be le liste be ri
  ##   .i `parts` cu se cpedu ta'i pa stuzi pe le sivni liste
  ##   .i ro lertarmi cu ponse pa cmene va'o lo nu `is_named` cu jetnu
  ##   .i `texts` cu du ro selci'a poi le lertai cu cusku ke'a
  let texts_laid = texts.indexed
  func opened(at_names, at_shapes, at_private: int): string =
    ## ro pagbu poi lidne lo tarmi
    "\x01\x00\x04\x02" & ["A"].indexed & [(if is_named: entry(KEY_LINE, -100) &
        entry(5, 0, 0, 0, 0) & entry(15, at_names) else: "") & entry(17, at_shapes) &
        entry(18, MADE_PRIVATE, at_private)].indexed & texts_laid & "\0\0"
  let
    shapes = codes.indexed
    names = if is_named: "\x01\x00\x01" & char(codes.len - 2) else: ""
    at_names = opened(0, 0, 0).len
    at_shapes = at_names + names.len
  (opened(at_names, at_shapes, at_shapes + shapes.len) & names & shapes &
      entry(20, WIDTH_PLAIN) & entry(21, WIDTH_NOMINAL) & entry(19, MADE_PRIVATE) &
      parts.indexed, at_shapes)


func glyphMade*(contours: openArray[seq[Dot]], is_short: bool): string =
  ## pa lertarmi ta'i la'o gy. TrueType .gy. to `OpenType 1.9.1, glyf` toi
  ##   .i pa stuzi cu se cusku le muvdu be fi le lidne
  ##   .i la'e di'u cu pilno pa bivjetka .a no bivjetka va'o lo nu `is_short` cu jetnu
  let dots = contours.toSeq.concat
  var
    flags, moves: array[2, string]
    bits = dots.mapIt(ord(it[2]))
  for side, (short, same) in [(2, 16), (4, 32)]:
    var last = 0
    for k, dot in dots:
      let
        value = if side == 0: dot[0] else: dot[1]
        move = value - last
      last = value
      if is_short and move == 0: bits[k] = bits[k] or same
      elif is_short and abs(move) < 256:
        bits[k] = bits[k] or short or (if move > 0: same else: 0)
        moves[side].add char(abs(move))
      else: moves[side].add move.toBytes16
  # pa sinxa poi se krefu cu se ciska pa roi
  var k = 0
  while k < bits.len:
    var n = k
    while is_short and n + 1 < bits.len and bits[n+1] == bits[k]: inc n
    flags[0].add(if n > k: char(bits[k] or 8) & char(n - k) else: $char(bits[k]))
    k = n + 1
  var (ends, last) = ("", -1)
  for contour in contours:
    last += contour.len
    ends.add last.toBytes16
  result = contours.len.toBytes16 & repeat('\0', 8) & ends & toBytes16(3) & "..." & flags[0] &
      moves[0] & moves[1]
  if result.len mod 2 == 1: result.add '\0'


func baseMade*(glyphs: openArray[string], is_long = false): OrderedTable[string, string] =
  ## ro cartu pe pa lertai poi vasru `glyphs`
  ##   .i le lertarmi `k` cu ganra `600 + 100 * k`
  var (loca, at) = ("", 0)
  for glyph in glyphs.toSeq & "":
    loca.add(if is_long: toBytes16(at shr 16) & at.toBytes16 else: toBytes16(at div 2))
    at += glyph.len
  {"glyf": glyphs.toSeq.join, "loca": loca, "head": repeat('\0', 18) & SIZE_BASE.toBytes16 &
      repeat('\0', 30) & toBytes16(ord(is_long)) & "\0\0", "hhea": repeat('\0', 34) &
      glyphs.len.toBytes16, "hmtx": toSeq(0..<glyphs.len).mapIt(toBytes16(600 + 100 * it) &
      "\0\0").join}.toOrderedTable
