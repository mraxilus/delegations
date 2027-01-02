## Hold what text field answers as browser does, by tables of what its field did.
##   Authority is Chromium 161 on Linux. Each row of both tables was run there on 2026-12-28, by
##       presses of its keys and its mouse.
##   Rows of words hold each place of their text: `¦` stands where piece ends, or caret stops.
##   Left out, since `typing.nim` parts them otherwise and says so: Chinese, Japanese and Korean
##       beside Latin letters, space of no width, one letter of equations, and place under accent.
##   Field here is small one of its own, which hands on each key and each letter.

{.experimental: "strictFuncs".}

import std/[algorithm, options, random, sequtils, strutils, tables, unicode, unittest]

import ../../src/glazier/typing
import ./broken_texts


const  #  Hold what field of browser did with each text and each run of keys.
  BROKEN = 3_000  ## Count random texts that hold bytes of no letter.
  MARK = "¦"  ## Split text of table at this, which no text of it holds.
  WORDS: seq[(string, string, string)] = @[  #!fix off
    # Pieces that second press marks, then stops of control with left, then of it with right.
    ("one¦ ¦two¦.¦three¦ ¦f¦-¦g", "one ¦two¦.¦three ¦f¦-¦g", "one¦ two¦.¦three¦ f¦-¦g"),
    ("  ¦a¦  ¦b¦  ", "  ¦a  ¦b  ", "  a¦  b¦  "),
    ("a¦ ¦∧¦ ¦b", "a ¦∧ ¦b", "a¦ ∧¦ b"),
    ("(¦a¦ ¦∧¦ ¦b¦)", "(¦a ¦∧ ¦b¦)", "(¦a¦ ∧¦ b¦)"),
    ("x_1¦ ¦y¦₂", "x_1 ¦y¦₂", "x_1¦ y¦₂"),
    ("3.14¦ ¦1,000¦ ¦v2.0", "3.14 ¦1,000 ¦v2.0", "3.14¦ 1,000¦ v2.0"),
    ("don't¦ ¦o'c", "don't ¦o'c", "don't¦ o'c"),
    ("a¦-¦-¦b¦  ¦c", "a¦--¦b  ¦c", "a¦--¦b¦  c"),
    ("a¦∧¦b", "a¦∧¦b", "a¦∧¦b"),
    ("¬¦a¦ ¦★¦b", "¬¦a ¦★¦b", "¬¦a¦ ★¦b"),
    ("Point¦ ¦12a", "Point ¦12a", "Point¦ 12a"),
    ("a¦/¦b¦:¦c¦;¦d", "a¦/¦b¦:¦c¦;¦d", "a¦/¦b¦:¦c¦;¦d"),
    ("ab¦.¦  ¦cd", "ab¦.  ¦cd", "ab¦.¦  cd"),
    ("e1¦∨¦e2¦ ¦⟑¦ ¦e3", "e1¦∨¦e2 ¦⟑ ¦e3", "e1¦∨¦e2¦ ⟑¦ e3"),
    ("a¦.¦b", "a¦.¦b", "a¦.¦b"),
    ("1.2", "1.2", "1.2"),
    ("a¦.¦1", "a¦.¦1", "a¦.¦1"),
    ("1¦.¦a", "1¦.¦a", "1¦.¦a"),
    ("a¦,¦b", "a¦,¦b", "a¦,¦b"),
    ("1,2", "1,2", "1,2"),
    ("a'b", "a'b", "a'b"),
    ("a¦:¦b", "a¦:¦b", "a¦:¦b"),
    ("a_b", "a_b", "a_b"),
    ("é¦ ¦ü", "é ¦ü", "é¦ ü"),
    ("a¦.", "a¦.", "a¦."),
    (".¦a", ".¦a", ".¦a"),
    ("a¦&¦b", "a¦&¦b", "a¦&¦b"),
    ("a¦+¦b¦=¦c", "a¦+¦b¦=¦c", "a¦+¦b¦=¦c"),
    ("#¦1¦ ¦@¦x", "#¦1 ¦@¦x", "#¦1¦ @¦x"),
    ("\"¦a¦\"", "\"¦a¦\"", "\"¦a¦\""),
    ("a¦   ¦b", "a   ¦b", "a¦   b"),
    ("   ", "   ", "   "),
    ("a¦  ", "a  ", "a¦  "),
    ("x¦²", "x¦²", "x¦²"),
    ("Ωm", "Ωm", "Ωm"),
    ("½¦x", "½¦x", "½¦x"),
    ("a¦'", "a¦'", "a¦'"),
    ("1¦.", "1¦.", "1¦."),
    ("1¦.¦,¦2", "1¦.,¦2", "1¦.,¦2"),
    ("a_", "a_", "a_"),
    ("_¦ ¦_", "_ ¦_", "_¦ _"),
    (".¦_", "._", "._"),
    (".¦_a", "._a", "._a"),
    ("a¦.¦_b", "a¦._b", "a¦._b"),
    ("-¦_¦-", "-_-", "-_-"),
    ("(¦_x¦)", "(_x¦)", "(_x¦)"),
    ("a¦-¦_¦ ¦b", "a¦-_ ¦b", "a¦-_¦ b"),
    ("a¦ ¦_¦-¦_b", "a ¦_-_b", "a¦ _-_b"),
    ("5¦-¦_5", "5¦-_5", "5¦-_5"),
    ("_b_¦.", "_b_.", "_b_."),
    ("1¦ ¦_1_¦-¦b", "1 ¦_1_-¦b", "1¦ _1_-¦b"),
    (".¦₂", ".¦₂", ".¦₂"),
    ("-¦₂¦1", "-¦₂¦1", "-¦₂¦1"),
    ("a’b", "a’b", "a’b"),
    ("a·b", "a·b", "a·b"),
    ("v2¦.¦a", "v2¦.¦a", "v2¦.¦a"),
    ("2a", "2a", "2a"),
    ("a2", "a2", "a2"),
    ("1e¦-¦5", "1e¦-¦5", "1e¦-¦5"),
    ("-¦1.5", "-¦1.5", "-¦1.5"),
    ("a¦\"¦b", "a¦\"¦b", "a¦\"¦b"),
    ("a¦=¦=¦b", "a¦==¦b", "a¦==¦b"),
    ("a¦∧¦∨¦b", "a¦∧∨¦b", "a¦∧∨¦b"),
    ("a¦★¦★¦b", "a¦★★¦b", "a¦★★¦b"),
    ("a¦ ¦∨¦★¦ ¦b", "a ¦∨★ ¦b", "a¦ ∨★¦ b"),
    ("a¦.¦=¦b", "a¦.=¦b", "a¦.=¦b"),
    ("a¦=¦.¦b", "a¦=.¦b", "a¦=.¦b"),
    ("a¦ ¦.¦.¦=¦ ¦b", "a ¦..= ¦b", "a¦ ..=¦ b"),
    ("(¦(¦a¦)¦)", "((¦a¦))", "((¦a¦))"),
    ("a¦|¦b¦|¦|¦c", "a¦|¦b¦||¦c", "a¦|¦b¦||¦c"),
    ("a¦\\¦b", "a¦\\¦b", "a¦\\¦b"),
    ("a¦^¦b", "a¦^¦b", "a¦^¦b"),
    ("$¦1", "$¦1", "$¦1"),
    ("a¦$¦b", "a¦$¦b", "a¦$¦b"),
    ("a¦%", "a¦%", "a¦%"),
    ("a¦-¦-", "a¦--", "a¦--"),
    ("-¦-¦a", "--¦a", "--¦a"),
    ("a¦ ¦!¦ ¦b", "a ¦! ¦b", "a¦ !¦ b"),
    ("-¦ ¦-", "- ¦-", "-¦ -"),
    ("a¦.¦  ¦.¦b", "a¦.  ¦.¦b", "a¦.¦  .¦b"),
    ("x¦′¦y", "x¦′¦y", "x¦′¦y"),
    ("x¦″", "x¦″", "x¦″"),
    ("a¦…¦b", "a¦…¦b", "a¦…¦b"),
    ("a¦–¦b", "a¦–¦b", "a¦–¦b"),
    ("a¦\u00A0¦b", "a\u00A0¦b", "a¦\u00A0b"),
    ("\"¦\"¦a", "\"\"¦a", "\"\"¦a"),
    ("a¦<¦b¦>", "a¦<¦b¦>", "a¦<¦b¦>"),
    ("a_¦-¦b", "a_¦-¦b", "a_-¦b"),
    ("_a_", "_a_", "_a_"),
    ("¬¦¬¦a", "¬¬¦a", "¬¬¦a"),
    ("~¦a", "~¦a", "~¦a"),
    ("`¦a¦`", "`¦a¦`", "`¦a¦`"),
    ("→¦a", "→¦a", "→¦a"),
    ("a¦→¦→¦b", "a¦→→¦b", "a¦→→¦b"),
    ("∨¦.", "∨.", "∨."),
    (".¦∨", ".∨", ".∨"),
    ("①¦a", "①¦a", "①¦a"),
    ("a¦①", "a¦①", "a¦①"),
    ("ªb", "ªb", "ªb"),
    ("1;2", "1;2", "1;2"),
    ("1'2", "1'2", "1'2"),
    ("1’2", "1’2", "1’2"),
    ("1¦:¦2", "1¦:¦2", "1¦:¦2"),
    ("1¦·¦2", "1¦·¦2", "1¦·¦2"),
    ("a¦'¦1", "a¦'¦1", "a¦'¦1"),
    ("1¦'¦a", "1¦'¦a", "1¦'¦a"),
    ("1_¦.¦2", "1_¦.¦2", "1_.¦2"),
    ("a_¦.¦b", "a_¦.¦b", "a_.¦b"),
    ("2.5x", "2.5x", "2.5x"),
    ("x2.5", "x2.5", "x2.5"),
    ("1.2.3", "1.2.3", "1.2.3"),
    ("a¦.¦b¦.¦c", "a¦.¦b¦.¦c", "a¦.¦b¦.¦c"),
    ("L1¦ ¦/¦ ¦P", "L1 ¦/ ¦P", "L1¦ /¦ P"),
    ("line¦ ¦o¦→¦a", "line ¦o¦→¦a", "line¦ o¦→¦a"),
    ("Σ¦ ¦x", "Σ ¦x", "Σ¦ x"),
    ("a¦-¦1", "a¦-¦1", "a¦-¦1"),
    ("x¦'", "x¦'", "x¦'"),
    ("5¦%", "5¦%", "5¦%"),
    ("(¦1,2¦)", "(¦1,2¦)", "(¦1,2¦)"),
    ("−¦5", "−¦5", "−¦5"),
    ("1¦/¦2", "1¦/¦2", "1¦/¦2"),
    ("a¦₁¦₂", "a¦₁¦₂", "a¦₁¦₂"),
    ("e¦₁¦∧¦e¦₂", "e¦₁¦∧¦e¦₂", "e¦₁∧¦e¦₂"),
  ]  #!fix on
    ## Hold texts parted three ways, as Chromium parts them.
  LETTERS: seq[(string, seq[int], seq[int])] = @[  #!fix off
    # Letters by number, then bytes where caret stops, then bytes that each Backspace leaves.
    ("61 62", @[1, 2], @[1, 0]),
    ("65 301", @[3], @[1, 0]),
    ("e9", @[2], @[0]),
    ("65 301 323 78", @[5, 6], @[5, 3, 1, 0]),
    ("61 200d", @[4], @[1, 0]),
    ("61 200c", @[4], @[1, 0]),
    ("61 fe0f", @[4], @[0]),
    ("2764 fe0f", @[6], @[0]),
    ("2764 301", @[5], @[3, 0]),
    ("1f44d", @[4], @[0]),
    ("1f44d 1f3fd", @[8], @[0]),
    ("1f44d 1f3fd 301", @[10], @[8, 0]),
    ("270c fe0f 1f3fd", @[10], @[0]),
    ("61 1f3fd", @[5], @[1, 0]),
    ("1f3fd", @[4], @[0]),
    ("1f468 200d 1f469 200d 1f467", @[18], @[0]),
    ("1f468 1f3fd 200d 1f4bb", @[15], @[0]),
    ("2764 fe0f 200d 1f525", @[13], @[0]),
    ("1f468 200d", @[7], @[4, 0]),
    ("61 200d 1f468", @[8], @[4, 1, 0]),
    ("1f468 1f469", @[4, 8], @[4, 0]),
    ("1f1e9", @[4], @[0]),
    ("1f1e9 1f1ea", @[8], @[0]),
    ("1f1e9 1f1ea 1f1eb", @[8, 12], @[8, 0]),
    ("1f1e9 1f1ea 1f1eb 1f1f7", @[8, 16], @[8, 0]),
    ("61 1f1e9 1f1ea 62", @[1, 9, 10], @[9, 1, 0]),
    ("31 20e3", @[4], @[0]),
    ("31 fe0f 20e3", @[7], @[0]),
    ("23 fe0f 20e3", @[7], @[0]),
    ("61 20e3", @[4], @[1, 0]),
    ("31 32 20e3", @[1, 5], @[1, 0]),
    ("2192", @[3], @[0]),
    ("2194 fe0f", @[6], @[0]),
    ("1112 1161", @[6], @[3, 0]),
    ("1112 1161 11ab", @[9], @[6, 3, 0]),
    ("1112 1112 1161 11ab 11ab", @[15], @[12, 9, 6, 3, 0]),
    ("d558 11ab", @[6], @[3, 0]),
    ("d55c 11ab", @[6], @[3, 0]),
    ("d55c 1161", @[3, 6], @[3, 0]),
    ("d558 d55c", @[3, 6], @[3, 0]),
    ("4e00 4e01", @[3, 6], @[3, 0]),
    ("301 61", @[2, 3], @[2, 0]),
    ("20 20", @[1, 2], @[1, 0]),
    ("1d426 20 2227 20 1d427", @[4, 5, 8, 9, 13], @[9, 8, 5, 4, 0]),
    ("61 302 2080", @[3, 6], @[3, 1, 0]),
    ("1f3f4 e0067 e0062 e0065 e006e e0067 e007f", @[28], @[0]),
    ("61 1f1ea 1f1e9 1f44d 1f3fd", @[1, 9, 17], @[9, 1, 0]),
    ("1f468 200d 61 fe0f", @[7, 11], @[7, 4, 0]),
    ("1f468 200d 2764 fe0f", @[13], @[0]),
    ("1f468 1f469 1f467", @[4, 8, 12], @[8, 4, 0]),
    ("1f468 200d 1f469 1f467", @[11, 15], @[11, 0]),
    ("31 200d 1f469", @[8], @[0]),
    ("ac00 1161", @[6], @[3, 0]),
    ("ac01 1161", @[3, 6], @[3, 0]),
    ("ac00 11a8", @[6], @[3, 0]),
    ("ac01 11a8", @[6], @[3, 0]),
    ("1100 ac01", @[6], @[3, 0]),
    ("ac1c 1161", @[6], @[3, 0]),
    ("ac1b 1161", @[3, 6], @[3, 0]),
    ("d7a3 1161", @[3, 6], @[3, 0]),
    ("d788 1161", @[6], @[3, 0]),
    ("ac00 1100", @[3, 6], @[3, 0]),
  ]  #!fix on
    ## Hold letters that person sees as one, as Chromium 159 took them on 2027-01-01.
  UNDOS: seq[(string, string, string)] = @[  #!fix off
    # Text with caret at its end, then keys, then field after each undo and redo, and at end.
    ("ab", "'cd_ef' undo undo redo", "ab| ; ab| ; abcd ef| ; abcd ef|"),
    (
      "ab", "'cd' left 'x' undo undo undo redo redo",
      "abc|d ; ab| ; ab| ; abcd| ; abcx|d ; abcx|d",
    ),
    ("ab", "'cde' back 'f' undo undo redo", "abcde| ; ab| ; abcde| ; abcde|"),
    ("abcd", "back back undo undo redo", "abcd| ; abcd| ; ab| ; ab|"),
    ("abcd", "back back 'xy' undo undo redo", "abcd| ; abcd| ; abxy| ; abxy|"),
    ("abcd", "home delete delete undo undo redo", "|abcd ; |abcd ; |cd ; |cd"),
    ("abcd", "left left back delete undo undo redo", "ab|cd ; ab|cd ; a|d ; a|d"),
    ("ab cd", "back-word undo redo", "ab cd| ; ab | ; ab |"),
    ("ab cd ef", "back-word back-word undo undo redo", "ab cd | ; ab cd ef| ; ab cd | ; ab cd |"),
    ("ab cd", "home delete-word undo redo", "|ab cd ; | cd ; | cd"),
    ("ab cd", "all back undo redo", "[ab cd] ; | ; |"),
    ("ab cd", "all 'xyz' undo redo undo", "[ab cd] ; xyz| ; [ab cd] ; [ab cd]"),
    ("ab cd", "all back 'xyz' undo undo redo", "[ab cd] ; [ab cd] ; xyz| ; xyz|"),
    ("abcd", "mark-left mark-left back undo redo", "ab[cd] ; ab| ; ab|"),
    (
      "ab cd", "mark-left mark-left cut undo redo paste paste undo undo undo",
      "ab [cd] ; ab | ; ab cd| ; ab | ; ab [cd] ; ab [cd]",
    ),
    ("ab", "all copy end 'x' paste 'y' undo undo undo undo", "abxab| ; abx| ; ab| ; ab| ; ab|"),
    ("ab", "'cd' undo 'ef' undo undo redo redo", "ab| ; ab| ; ab| ; abef| ; abef| ; abef|"),
    ("ab", "'cd' undo 'ef' redo undo", "ab| ; abef| ; ab| ; ab|"),
    ("ab", "'c' back undo redo", "abc| ; ab| ; ab|"),
    ("ab", "'c' back back undo redo", "abc| ; a| ; a|"),
    ("abcd", "left left down", "abcd|"),
    ("abcd", "left left up", "|abcd"),
    ("abcd", "left left mark-down", "ab[cd]"),
    ("abcd", "left left mark-up", "[ab]cd"),
    ("ab", "'cd' undo redo", "ab| ; abcd| ; abcd|"),
    ("ab", "'cde' back 'f' back 'g' undo undo undo undo", "abcdf| ; abcde| ; ab| ; ab| ; ab|"),
    ("abcd", "home 'xy' delete delete 'z' undo undo undo", "|abcd ; |abcd ; |abcd ; |abcd"),
    ("abcd", "left left delete back undo undo", "ab|d ; ab|cd ; ab|cd"),
    ("ab cd", "back-word 'xy' undo undo", "ab cd| ; ab cd| ; ab cd|"),
    ("ab cd", "back-word back back undo undo", "ab cd| ; ab cd| ; ab cd|"),
    ("ab ", "'cd' back-word undo undo", "ab cd| ; ab | ; ab |"),
    ("ab cd", "back back-word undo undo", "ab c| ; ab cd| ; ab cd|"),
    ("ab cd ef", "home delete delete-word undo undo", "|b cd ef ; |ab cd ef ; |ab cd ef"),
    (
      "ab cd ef", "home 'xy' delete-word 'z' undo undo undo",
      "xy|ab cd ef ; |ab cd ef ; |ab cd ef ; |ab cd ef",
    ),
    ("ab", "all copy end paste 'xy' undo undo", "abab| ; ab| ; ab|"),
    ("ab", "all copy end paste back back undo undo", "abab| ; ab| ; ab|"),
    ("abcd", "mark-left cut 'xy' undo undo", "abc| ; abc[d] ; abc[d]"),
    ("abcd", "mark-left cut back undo undo", "abc| ; abc[d] ; abc[d]"),
    ("ab", "'cd' left right 'ef' undo undo", "abcd| ; ab| ; ab|"),
    ("ab", "'cd' end 'ef' undo undo", "abcd| ; ab| ; ab|"),
    ("ab", "'cd' mark-left mark-right 'ef' undo undo", "abcd| ; ab| ; ab|"),
    ("ab", "'cd' mark-left 'ef' undo undo", "abc[d] ; ab| ; ab|"),
    ("abcd", "back mark-left back undo undo", "ab[c] ; abcd| ; abcd|"),
    ("abcd", "mark-left mark-left 'x' undo mark-left", "ab[cd] ; a[bcd]"),
    ("abcd", "left left mark-right mark-right 'x' undo mark-left", "ab[cd] ; ab[c]d"),
    ("abcd", "mark-left cut undo paste", "abc[d] ; abcd|"),
    ("ab", "home back undo 'x' back back undo undo", "|ab ; x|ab ; |ab ; |ab"),
    ("", "'one_two' undo redo '_three' undo undo", "| ; one two| ; one two| ; | ; |"),
    ("ab", "all copy end paste undo undo", "ab| ; ab| ; ab|"),
    (
      "one two", "home 'x' undo right-word 'y' undo undo",
      "|one two ; one| two ; one| two ; one| two",
    ),
    (
      "abc", "mark-left 'd' 'e' back back undo undo undo redo redo redo",
      "abde| ; ab[c] ; ab[c] ; abde| ; ab| ; ab| ; ab|",
    ),
    ("abc", "back 'd' delete left delete undo undo undo", "ab|d ; abc| ; abc| ; abc|"),
  ]  #!fix on
    ## Hold runs of keys, with what Chromium's field held: `|` is caret, brackets are marks.
  FIELD = 7'u32  ## Name field that keys go to.
  RUNS = 2000  ## Count random runs of keys, each undone and redone whole.
  SEED = 20261228


func toMarks(text: string): (string, seq[int]) =
  ## Read text of table, and place of each mark in it.
  for part in text.split(MARK):
    if result[0].len > 0 or result[1].len > 0: result[1].add result[0].len
    result[0].add part
  result[1] = result[1].deduplicate


func toText(typed: Typed): string =
  ## Read text of field.
  for i in 0..<typed.len: result.add typed.text[i]


func shown(typed: Typed): string =
  ## Write field as table does.
  let (text, first, last) =
    (typed.toText, min(typed.start, typed.caret), max(typed.start, typed.caret))
  if first == last: text[0..<first] & "|" & text[first..^1]
  else: text[0..<first] & "[" & text[first..<last] & "]" & text[last..^1]


proc press(steps: var Steps, typed: var Typed, kept: var string, key: string) =
  ## Answer one key as program with field does; letters stand in quotes.
  const strokes = {
    "back": Stroke.EraseLetterLeft, "delete": Stroke.EraseLetterRight,
    "back-word": Stroke.EraseLeft, "delete-word": Stroke.EraseRight,
    "left": Stroke.LetterLeft, "right": Stroke.LetterRight,
    "left-word": Stroke.WordLeft, "right-word": Stroke.WordRight,
    "home": Stroke.TextStart, "up": Stroke.TextStart,
    "end": Stroke.TextEnd, "down": Stroke.TextEnd,
  }.toTable
  let is_marking = key.startsWith("mark-")
  var (after, edit) = (typed, none(Edit))
  case key
  of "undo", "redo":
    let step = if key == "undo": steps.stepBack else: steps.stepOn
    if step.isSome: typed = step.get[1]
    return
  of "cut", "copy":
    kept = typed.toText[min(typed.start, typed.caret)..<max(typed.start, typed.caret)]
    if key == "cut": (after, edit) = (typed.insert(""), some(Edit.Whole))
  of "paste": (after, edit) = (typed.insert(kept), some(Edit.Whole))
  of "all": (after.start, after.caret) = (0, typed.len)
  elif key.startsWith("'"):
    for letter in key[1..^2].replace('_', ' ').runes:
      after = typed.insert($letter)
      steps.note(FIELD, typed, after, Edit.Letters)
      typed = after
    return
  else:
    let stroke = strokes[if is_marking: key["mark-".len..^1] else: key]
    (after, edit) = (typed.struck(stroke, is_marking, as_windows = false), stroke.toEdit)
  if after.text != typed.text: steps.note(FIELD, typed, after, edit.get)
  elif edit.isNone: steps.close()
  typed = after



suite "Internal: Typing":
  test "text is parted into words, and control steps over them, as Chromium does":
    for (pieces, stops_left, stops_right) in WORDS:
      let (text, ends) = pieces.toMarks
      check stops_left.toMarks[0] == text and stops_right.toMarks[0] == text
      for place in 0..text.len:
        if place < text.len and (ord(text[place]) and 0xC0) == 0x80: continue  # Inside letter.
        let first = (@[0] & ends).filterIt(it <= min(place, text.len - 1))[^1]
        check text.pieceAround(place, as_windows = false) ==
            (first, (ends & @[text.len]).filterIt(it > first)[0])
        check text.stopBefore(place) ==
            (@[0] & stops_left.toMarks[1]).filterIt(it < max(place, 1))[^1]
        check text.stopAfter(place, as_windows = false) ==
            (stops_right.toMarks[1] & @[text.len]).filterIt(it > min(place, text.len - 1))[0]


  test "caret and keys that erase go by letters as person sees them, as Chromium does":
    for (letters, stops, lengths) in LETTERS:
      let text = letters.split(' ').mapIt($Rune(parseHexInt(it))).join
      var
        rights, lefts, forwards, backs: seq[int]
        typed = text.toTyped(0, 0)
      while typed.caret < text.len:
        typed = typed.struck(Stroke.LetterRight, is_marking = false)
        rights.add typed.caret
      while typed.caret > 0:
        typed = typed.struck(Stroke.LetterLeft, is_marking = false)
        lefts.add typed.caret
      while typed.len > 0:
        typed = typed.struck(Stroke.EraseLetterRight, is_marking = false)
        forwards.add text.len - typed.len
        check typed.caret == 0
      typed = text.toTyped(text.len, text.len)
      while typed.len > 0:
        typed = typed.struck(Stroke.EraseLetterLeft, is_marking = false)
        backs.add typed.len
        check typed.caret == typed.len and typed.toText == text[0..<typed.len]
      check (letters, rights, backs) == (letters, stops, lengths)
      check (letters, forwards, lefts) == (letters, stops, (@[0] & stops[0..^2]).reversed)


  test "letter typed over what is marked takes its place, and what does not fit stays out":
    check "abcd".toTyped(1, 3).insert("xyz") == "axyzd".toTyped(4, 4)
    check "abcd".toTyped(3, 1).insert("") == "ad".toTyped(1, 1)
    check "ab".toTyped(2, 2).insert("é\0c") == "abé".toTyped(4, 4)  # Zero ends text.
    let full = 'a'.repeat(BYTES_TYPED - 2)
    check full.toTyped(0, 0).insert("bc") == toTyped("b" & full, 1, 1)
    check full.toTyped(0, 0).insert("é") == full.toTyped(0, 0)  # Letter of two bytes, room for one.
    check full.toTyped(0, 1).insert("éc") == toTyped("é" & full[1..^1], 2, 2)


  test "words on Windows end where next one starts, as source of Chromium has it":
    let text = "abc def  hij.k ∧ l"
    var (place, stops) = (0, newSeq[int]())
    while place < text.len:
      place = text.stopAfter(place, as_windows = true)
      stops.add place
    check stops == @[4, 9, 12, 13, 15, 19, 20]  # `ShouldSkipSpaceWhenMovingRight`.
    check text.pieceAround(5, as_windows = true) == (4, 9)  # `selectTrailingWhitespaceEnabled`.
    check text.pieceAround(12, as_windows = true) == (12, 13)


  test "undo and redo give field what Chromium gives it, marks among it":
    for (start, keys, states) in UNDOS:
      var
        (steps, kept) = (Steps(), "")
        typed = start.toTyped(start.len, start.len)
        held: seq[string]
      for key in keys.split(' '):
        steps.press(typed, kept, key)
        if key in ["undo", "redo"]: held.add typed.shown
      held.add typed.shown
      check (start, keys, held.join(" ; ")) == (start, keys, states)


  test "undo goes back over fields, and gives each its own text":
    var steps = Steps()
    func at(text: string): Typed = text.toTyped(text.len, text.len)
      ## Give field with this text, and caret at its end.
    steps.note(1, "ab".at, "abx".at, Edit.Letters)
    steps.note(2, "cd".at, "cdy".at, Edit.Letters)
    steps.note(1, "abx".at, "abxz".at, Edit.Letters)
    check steps.fields.toSeq == @[1'u32, 2, 1]
    check steps.stepBack == some((1'u32, "abx".at))
    check steps.stepBack == some((2'u32, "cd".at))
    check steps.stepOn == some((2'u32, "cdy".at))
    check steps.stepBack.isSome
    steps.note(2, "cd".at, "cdw".at, Edit.Letters)  # New key forgets both steps undone.
    check steps.stepOn.isNone
    check steps.stepBack == some((2'u32, "cd".at))


  test "steps of field are forgotten once program writes it, and those of others stand":
    var steps = Steps()
    func at(text: string): Typed = text.toTyped(text.len, text.len)
      ## Give field with this text, and caret at its end.
    steps.note(1, "ab".at, "abx".at, Edit.Letters)
    steps.note(2, "cd".at, "cdy".at, Edit.Letters)
    steps.meet(1, "abx")
    steps.meet(2, "cdy")
    steps.meet(3, "other")
    check steps.fields.toSeq == @[1'u32, 2]
    check steps.stepBack.get[0] == 2
    steps.meet(2, "cd")  # Undone step still stands for redo.
    check steps.fields.toSeq == @[1'u32, 2]
    steps.meet(1, "new")
    check steps.stepBack.isNone
    check steps.stepOn == some((2'u32, "cdy".at))
    steps.drop(2)
    check not steps.isHolding


  test "oldest step goes once no more are kept":
    var steps = Steps()
    func at(text: string): Typed = text.toTyped(text.len, text.len)
      ## Give field with this text, and caret at its end.
    for i in 0..STEPS_TYPED: steps.note(1, ($i).at, ($(i + 1)).at, Edit.Whole)
    var last = none((uint32, Typed))
    for _ in 0..<STEPS_TYPED: last = steps.stepBack
    check last == some((1'u32, "1".at))
    check steps.stepBack.isNone


  test "undo of all keys gives back text that they found, and redo what they left":
    var draws = initRand(SEED)
    const keys = [
      "'a'", "'b_c'", "'∧'", "'e\u0301'", "'\u{1f44d}\u{1f3fd}'", "back", "delete", "back-word",
      "delete-word", "left", "right", "mark-left", "mark-right", "left-word", "right-word", "home",
      "end", "up", "mark-down", "all", "cut", "copy", "paste",
    ]
    var count_changed = 0
    for _ in 0..<RUNS:
      var
        (steps, kept) = (Steps(), "")
        typed = "one two".toTyped(3, 3)
      for _ in 0..<draws.rand(1..12):
        steps.press(typed, kept, draws.sample(keys))
        check typed.toText.validateUtf8 == -1
      let text = typed.toText
      if not steps.isHolding: continue
      inc count_changed
      while (let step = steps.stepBack; step.isSome): typed = step.get[1]
      check typed.toText == "one two"
      while (let step = steps.stepOn; step.isSome): typed = step.get[1]
      check typed.toText == text
    check count_changed > RUNS div 2


  test "pasted lines are joined by blanks, and breaks at their end go":
    # Each row holds what was copied, then what field of Chromium took.
    for (text, joined) in [
      ("ab\n", "ab"), ("ab\r\n", "ab"), ("\n\n", ""), ("", ""), ("ab", "ab"),
      ("\nab", " ab"), ("a\n\nb", "a  b"), ("a\nb\r\nc", "a b c"), ("a\rb\r", "a b"),
    ]:
      var letters = text.toSeq
      check letters[0..<letters.joinLines].join == joined


  test "each build takes the rules of its own system, unless it is told otherwise":
    let text = "one two"
    check text.stopAfter(0) == (when defined(windows): 4 else: 3)
    check text.pieceAround(0) == (0, when defined(windows): 4 else: 3)
    check text.toTyped(0, 0).struck(Stroke.WordRight, is_marking = false).caret == text.stopAfter(0)


  test "words on Windows also end where blanks before the first one do":
    check "  ab cd".stopAfter(0, as_windows = true) == 2
    check "  ab cd".stopAfter(0, as_windows = false) == 4


  test "an accent belongs to the sign before it, as to a letter":
    let text = "∧\u0338b"
    check text.pieceAround(0, as_windows = false) == (0, text.len - 1) and text.stopAfter(
      0,
      as_windows = false
    ) == text.len - 1


  test "a key that erases a word takes what is marked, and no more":
    for stroke in [Stroke.EraseLeft, Stroke.EraseRight]:
      for (start, caret) in [(1, 5), (5, 1)]:
        let erased = "one two".toTyped(start, caret).struck(
          stroke,
          is_marking = false,
          as_windows = false
        )
        check erased.toText == "owo" and (erased.start, erased.caret) == (1, 1)


  test "a letter after an undo, or after steps of another field went, begins a step of its own":
    func at(text: string): Typed = text.toTyped(text.len, text.len)
      ## Give field with this text, and caret at its end.
    var steps: Steps
    steps.note(1, "".at, "a".at, Edit.Letters)
    steps.close()
    steps.note(1, "a".at, "ab".at, Edit.Letters)
    check steps.stepBack == some((1'u32, "a".at))
    steps.note(1, "a".at, "ac".at, Edit.Letters)
    check steps.stepBack == some((1'u32, "a".at))
    var others: Steps
    others.note(2, "".at, "x".at, Edit.Letters)
    others.note(1, "".at, "a".at, Edit.Letters)
    others.drop(2)
    others.note(1, "a".at, "ab".at, Edit.Letters)
    check others.stepBack == some((1'u32, "a".at))


  test "field of longest text is held whole, and longer one is cut":
    let text = 'x'.repeat(BYTES_TYPED + 5)
    check text.toTyped(0, text.len).toText == 'x'.repeat(BYTES_TYPED - 1)
    check text.toTyped(0, text.len).caret == BYTES_TYPED - 1


  test "a longer text is cut between two letters, and never within one":
    # Letters of one to four bytes, each moved on by up to four bytes before them.
    for letter in ["x", "é", "字", "🙂"]:
      for count_before in 0..4:
        let
          text = 'a'.repeat(count_before) & letter.repeat(BYTES_TYPED)
          typed = text.toTyped(0, text.len)
          count = (BYTES_TYPED - 1 - count_before) div letter.len
        check typed.toText == 'a'.repeat(count_before) & letter.repeat(count)
        check typed.caret == typed.len
    # Text that ends just there is whole.
    let whole = "é".repeat((BYTES_TYPED - 1) div 2) & 'a'.repeat((BYTES_TYPED - 1) mod 2)
    check whole.toTyped(0, 0).toText == whole


  test "a cut letter counts as one sign, and no key puts the caret past the text":
    # Pasted text, or name of file, can hold any byte. Page shows U+FFFD for what is no letter.
    for _ in 1..BROKEN:
      let broken = drawBroken()
      checkpoint escape(broken.bytes)
      for (place, shown) in broken.starts:
        check broken.toClean(broken.bytes.stopBefore(place)) == broken.clean.stopBefore(shown)
        for as_windows in [false, true]:
          check broken.toClean(broken.bytes.stopAfter(place, as_windows)) ==
              broken.clean.stopAfter(shown, as_windows)
          let (first, last) = broken.bytes.pieceAround(place, as_windows)
          check (broken.toClean(first), broken.toClean(last)) == broken.clean.pieceAround(
            shown,
            as_windows
          )
      for stroke in Stroke:
        let typed = broken.bytes.toTyped(0, broken.bytes.len).struck(stroke, is_marking = true)
        check typed.caret in 0..typed.len


  test "a longer text of such bytes alone is cut where the field is full":
    for byte in ["\x80", "\xff", "\xe2"]:
      check byte.repeat(BYTES_TYPED + 9).toTyped(0, 0).len == BYTES_TYPED - 1
