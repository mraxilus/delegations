## Enforce that declaration carries doc, and where it states its doc and its type, and fix it.
##   Declaration carries doc (Article VI.1).
##   It states its doc and its type in their positions (VI.9, X.12; STYLE.md §5).
##   Fix runs through `koch fix`.
##   Missing doc: each declaration `declared.nim` reads takes doc, with two exceptions.
##     Parameter, generic placeholder and binding off global reach take none (VI.1).
##     Field, enum member and name inside section take doc that is optional
##         (`is_optional`; D1 c and `D2 a` of #1020).
##     Names one line declares share one doc, so that line reports once.
##     Name on line opening inside bracket is part of expression, and takes none.
##       E.g. field of tuple type, or parameter of routine type.
##     Routine declared on such line takes its own, as in `compiles(block: …)`.
##     Operator takes doc as routine of plain name does, from its head (`declared.heads`).
##       Borrowed or poisoned one passes, and planned one takes doc (`PRAGMAS_EXEMPT`; #2055).
##     Doc counts where it trails declaration's line or last line of its value or type.
##     It counts too where it opens line below either at deeper indent.
##     Routine's doc opens line below signature.
##     Value of binding runs on over each line of code below it at deeper indent, as branch
##         of `when`.
##     Line of enum members ends on itself, since `,` closing it opens next member.
##   Section takes one doc wherever its names took one before D1 c of #1020
##       (`declared.sectionsBare`).
##     Section is `const`, `let`, `var` or `type` alone on its line.
##     It takes that doc even where each name inside it holds doc (`D3 a` of #1020).
##     `type` takes it at every reach, as each type does.
##     `const`, `let` or `var` takes it at global reach alone.
##       It does so since binding inside routine or block opening scope is local.
##       It does so also since V.10 moves binding of entry block, which reaches whole module,
##           into routine.
##     Comment trailing keyword counts at every reach, since stage comment stands on own line
##         (VI.4).
##     So do comment right above keyword at its indent, and `##` doc right below it.
##       Doc position moves that `##` doc (`sectionsDoc`).
##       Plain `#` comment above keyword inside body counts not, since stage comment stands
##           there.
##     Fixer writes `#  TODO: Document.` joined to keyword line.
##       It writes `#` and two spaces since `nim doc` reads none there (D1 b of #1020).
##   Fixer writes `## TODO: Document.` where doc position puts doc and `nim doc` reads it.
##     Placeholder joins declaration's one line where joined line fits and holds no comment.
##     Else it stands on next line, one level in.
##     Routine's stands as first line of its body.
##     Inside body, `nim doc` reads no doc of declaration but routine (`declared.linesBodied`).
##       So fixer writes `#  TODO: Document.` there, and doc after that mark counts
##           (D1 b of #1020).
##     Value or type over lines takes it after `=` closing its first line, where it fits.
##     Else it stands joined to its last line, or on line below, one level in.
##     `case` value takes it on line below its last branch.
##     Doc never joins first line inside string or bracket opening there, nor stands below `=`
##         closing it.
##       Nim parses none in either place.
##     Value opening `block` takes it above, after `#` and two spaces.
##   Doc holding other TODO, after either mark, holds design note (VIII.3), never text.
##     Fixer moves note above declaration as `#` comment, and doc takes placeholder of its place.
##     Doc of several lines, which lexer joins at any indent, opening with note stays for hand.
##       It stays since its outline may elaborate note or text.
##   Missing doc passes these:
##     One-line borrow or forward stacked under group comment (VI.1).
##       Stack is run of routines on one line each, at one indent, group comment right above it.
##       That group comment is `#` and never doc.
##     Code inside `quote do:`, whose generator carries docs through parameter.
##     Doc on line above declaration that is no routine, at its indent.
##       Such doc stands out of place rather than missing.
##       Doc that only blank lines and `#` comments stand above is module's.
##         So declaration below it takes its own.
##   Forward declaration takes doc of its routine.
##     It does so since `nim doc` reads doc there and drops doc of definition.
##       Read in `nim doc` of Nim 2.2.12 and 2.4.0.
##     Fixer leaves its move for hand.
##   Doc position (VI.9): each doc stands where `nim doc` reads it, in one position for each
##       shape (STYLE.md §5).
##     One-line doc of type, field, binding and enum member stands as follows:
##       On declaration's own line, two spaces before `##`, where joined line fits `LINE_MAX`.
##       Otherwise on next line, one level in.
##         Next-line doc of several lines stands there too, as does doc under line holding `#`
##             comment.
##     Doc trailing line keeps lines below that continue it, value over lines among them.
##       Lexer joins each such line to it as one doc.
##   Doc above type, field, global binding or enum member moves where missing doc writes it
##       (`target`).
##     It moves only where blank line or `#` comment stands above it.
##     Doc right below other code, or that declaration holds as its own, stays: either may own it.
##     Doc that only blank lines and `#` comments stand above stays too, as doc of module (#980).
##       It stays since `nim doc` reads it so (`nim jsondoc` of Nim 2.4.0).
##       Decisions of #980: `D3 a` on file's start, `D1 a` on comments above.
##     Doc below code or other doc moves, though `nim doc` reads module's there too.
##       It moves since hand that wrote it above declaration meant it for that one.
##   One-line doc inside value over lines moves after `=` ending first line where it fits.
##     Else it moves after close of value.
##     `nim doc` reads none inside such value.
##     Binding of any reach reads so, and so doc missing doc counts on first line inside value
##         moves.
##   Inside body, doc of type, field, binding and enum member takes same position after `#` and
##       two spaces.
##     It does so since `nim doc` reads none there (suite "Article VI.9"; D1 b of #1020).
##     Each move writes that mark, and one-line `##` doc in place takes it where it stands.
##     Trailing doc of several lines takes next line, one level in, marked (STYLE.md §5).
##       It does so since `#` line below trailing comment joins it not (#1221).
##         So comment form would read two claims there.
##     Doc of routine keeps `##`, nested or not.
##     So does doc in body of template, which `nim doc` reads where it expands.
##     So does doc in entry block, which `nim doc` reads too.
##     `##` right below doc of routine joins it, and `nim doc` reads it there, so it stays
##         routine's.
##   Doc Nim reads not takes `#` and two spaces (`marked`; VI.9, D1 b of #1020).
##     Doc Nim reads not is doc of section and of value opening `block`, at any reach.
##     `#` and one space in such place is form #1070 and #1092 wrote, so it counts as doc.
##       Doc position gives it its mark where it trails keyword of section, at every reach.
##       It does so too where it stands on own line above keyword or value at global reach.
##       On such own line inside body it stays plain comment, since stage comment stands there
##           (VI.4).
##   Value of binding opening `block`, at any reach (D1 c of #1020):
##     `block:` stays on its `=` line, so body takes one indent.
##     Doc stands on own lines above declaration, after `#` and two spaces
##         (suite "Article VI.9").
##       It does so since `nim doc` reads none there.
##       It does so also since `##` above top-level declaration joins module's.
##     Blank line stands above that doc, but not in these places (`blocks`):
##       Where line above opens body holding it, as `if` or section keyword.
##       Where stage comment heads its paragraph inside body.
##       Where file opens.
##   Missing doc writes `#  TODO: Document.` there for global such value.
##     Comment there counts as its doc, and so does `##` doc that doc position moves there.
##     Doc position moves doc after `block:`, with lines lexer joins to it, or else first in
##         body, there.
##       It marks `##` above, and plain `#` above at global reach, and adds blank line above.
##     Doc inside or after `block:` with comment above it too waits for hand.
##     So does `block` opening below `=` of value, never of routine's head, as lambda's, whose
##         body needs dedent.
##     `##` above stays its owner's (`movesBlock`) where it is one of these:
##       Doc that routine, module or other declaration holds.
##       Doc that opens body of routine, foreign one among them.
##       Doc lexer joins to doc trailing code above.
##   Doc opening body of block call opens is doc Nim reads as no call's (suite "Article VI.9").
##     E.g. such call is `suite`, `test` or template taking body.
##     Nim reads it as none in `suite` or `test`, and as module's where template expands body at
##         top level.
##     So `##` right below call's line takes `#` and two spaces where it stands
##         (`movesCall`; D1 b of #1020).
##       Each line lexer joins to it takes them too.
##     Such doc stays call's, after either mark (`linesCallDoc`).
##       Comment above local keyword or value opening `block` holds none of it.
##       Doc moving above either takes blank line between two docs.
##     Call's line opens statement outside brackets, and declares in no section (`linesCalling`).
##       It also opens with name, never keyword, and ends on `:`.
##     `quote do:` opens generated code instead.
##   Routine's doc opens line after its signature, at indent of its body.
##     Doc on signature line, after blank line or off that indent moves there.
##   Doc of section at any reach stands on keyword line, after `#` and two spaces
##       (D1 b and D1 c of #1020).
##     Else it stands on own lines above keyword, where joined line is too long, or doc runs
##         over lines.
##     Each place takes `#` and two spaces, since `nim doc` reads none there (suite "Article VI.9").
##     It does so also since `##` above keyword joins module's (suite "Article VI.9").
##     So doc position does these (`movesSection`):
##       `##` on keyword line or above it takes that mark.
##       So does plain `#` on keyword line at any reach, and above it at global reach.
##       Doc lexer joins over lines below keyword line moves above it.
##       One-line doc above global keyword or right below any joins keyword line where it fits.
##       Else doc right below keyword moves above it.
##     `#` comment below keyword stays, since it may head first group of names.
##     So does `##` there where section holds doc on keyword line or above it.
##     So does `##` there where name below keyword opens `block`, which owns it.
##   Comment above keyword of section inside routine, block or entry block stays where it stands.
##     It stays since stage comment (VI.4), or doc of block holding section, as of `suite`,
##         stands there too.
##     `##` doc right below keyword is section's beside it.
##     Section in body of `quote do:` is generator's, whose reach is where macro expands.
##     Section opening inside bracket is part of expression.
##     Neither rule reads either.
##   Doc position reads declaration as one of these (`sections`):
##     Line of code inside `type`, `const`, `let` or `var` section, at any depth of object, enum
##         or branch.
##     Such keyword's own line holding one declaration.
##   So doc position reads value opening `block` too.
##   Line that continues expression, or stands in body of value, as of `block`, declares nothing.
##   Doc above and routine's doc it reads from declarations missing doc reads (`movesPlaced`).
##   Default of parameter (X.12): type goes where literal default gives exactly that type:
##     `int` of integer literal, `float` of float literal, `bool` of `true` or `false`.
##     `string` of string literal, `char` of character literal.
##     `T` of `default(T)`, and `Option[T]` of `none(T)`.
##     `float = 0`, `cfloat = 0.0`, `HalfTurns = 0` and named constant stay.
##       They stay since there literal fixes another type, or none.
##   Default read in routine, routine type and lambda.
##     Template and macro stay, since their parameter without type reads otherwise.
##   Checks and fixers share one reading (`placements`, `blocks`, `sectionsDoc`, `movesDoc`,
##       `defaults`).
##     So each rule is written once (Article II.1).
##     `placements` reads where doc of each declaration stands and where `nim doc` reads it
##         (`target`).
##     `blocks` reads where doc of value opening `block` stands.
##     `sectionsDoc` reads where doc of section stands.
##     Missing doc writes from each (`writesDoc`).
##     `blocks` and `sectionsDoc` read comment above through one helper (`commentAbove`).
##     `placements` and `sectionsDoc` read generated code and lines inside bracket through two
##         more.
##       These two are `generated` and `linesNested`.
##     `blocks` and `sectionsDoc` read doc opening body of call through two more
##         (`linesCalling`, `linesCallDoc`).
##       `movesCall` reads call's line through first of them.
##
##   Cost: scanner, never parser (`tokens.nim`); declaration it cannot place surely stays.
##   Cost: doc opening line right below declaration's counts though value runs on past it.
##     E.g. first line inside bracket, where `nim doc` reads none (`nim jsondoc` of Nim 2.2.12
##         and 2.4.0).
##   Cost: doc trailing first line of value over brackets, or of signature, stays unread there.
##   Cost: `#` comment right above global value opening `block`, at its indent, reads as its
##       doc.
##     It reads so though it may remark on line above it.
##     So doc position marks it.
##     Comment right above global keyword of section reads as its doc too.
##       Doc position joins one-line such comment to keyword line.
##   Cost: `#` and one space that #1070 and #1092 wrote reads as plain comment inside body
##       in these places:
##     Own line above keyword of section.
##     Own line above value opening `block`.
##   So its mark waits for hand there.
##   Cost: lowercase label trailing keyword of section reads as its doc, at every reach.
##   Cost: `##` above local binding stays, where no doc of binding stands.
##   Cost: `#` and two spaces on line below local declaration stay, though joined line fits.
##   Cost: `#` and two spaces where `nim doc` reads doc count as no doc there.
##   Cost: body of call reads as body (`declared.linesBodied`), so doc of name there takes `#`
##       and two spaces.
##     It does so though `nim doc` reads that doc where template expands body at top level.
##   Cost: `##` trailing call's line, and `##` opening its body under blank line, stay as they
##       stand.
##   Cost: helper of nested calls standing under group comment passes too, as `f(g(a), h(b))`.
##     Tokens tell not conversion from call, so no count of calls tells forward from logic.
##     `isForwarding` gives each body that reads as forward.
##   Cost: forward declaration reads by name alone.
##     It is routine without body where any overload of its name follows.
##   Cost: literal with suffix (`0'u8`) and raw string keep their type, though it is exact.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]
import ./[declared, form, precedence, reports, tokens, views]


type  #  Define doc to write and doc to move, and declaration that takes it.
  ShapeWrite {.pure.} = enum  ## Define how fixer writes doc of declaration.
    Join  ## Join doc to declaration's first line.
    Below  ## Place doc on own line below line `at`, one level in.
    Note  ## Mark doc on line `at` holding design note: note moves above, and doc waits for text.
    Hand  ## Leave doc of several lines for hand, since it opens with design note.
    Split  ## Leave missing doc for hand, since doc in its place would split what stands there.
    Forward  ## Mark forward declaration with no doc, whose routine follows: move stays for hand.
    Above  ## Place doc above declaration, after `#` and two spaces, where value opens `block`.
    Keyword  ## Join doc of section to its keyword line, after `#` and two spaces.

  WriteDoc = object
    ## Define one doc to write: declaration with none in its place, or with note as its doc.
    line: int  ## Locate declaration by zero-based line.
    shape: ShapeWrite  ## Tell how fixer writes doc, or why it leaves it for hand.
    at: int  ## Locate zero-based line doc is written on, or below.
    offset: int  ## Locate `##` opening note on line `at` by byte offset; `-1` for none.
    indent: int  ## Count spaces before doc written on own line, or before note moved above.
    is_clear: bool  ## Tell whether line above declaration is blank, opens its body, or is absent.
    is_unread: bool
      ## Tell whether `nim doc` reads not doc of declaration, so it takes `#` and two spaces.
    got: string  ## Echo declaration, e.g. `const SAMPLES`, or doc holding note, in message.

  Placement = object
    ## Define where doc of declaration stands, and what decides where `nim doc` reads it.
    ##   So missing doc and doc position read one place.
    line: int  ## Locate declaration by zero-based line.
    kind: KindName
    last: int  ## Bound declaration by zero-based line its value, type or signature ends on.
    doc: Option[tuple[line, offset: int]]
      ## Locate doc standing in place by zero-based line, and by byte offset of its `##` there.
      ##   Offset is its indent where doc stands on own line.
    is_trailing: bool  ## Tell whether doc in place trails code of its line.
    is_outlined: bool
      ## Tell whether line below doc in place opens doc too, which lexer joins to it.
    is_stacked: bool  ## Tell whether one-line borrow or forward stands under group comment (VI.1).
    is_exempt: bool  ## Tell whether pragma leaves doc of operator nothing to add (`isExempt`).
    is_unread: bool
      ## Tell whether declaration but routine stands inside body.
      ##   There `nim doc` reads none of its doc, so it takes `#` and two spaces
      ##       (`declared.linesBodied`; D1 b of #1020).
    is_optional: bool
      ## Tell whether name stands on line no section keyword opens (D1 c, `D2 a` of #1020).
      ##   Such name is field, enum member, or name inside section, whose doc is optional.
      ##   Members keyword line lists share its doc.
    is_above: bool
      ## Tell whether doc stands on line above, at declaration's indent.
      ##   It is true only where neither block above nor module owns that doc.
    is_forward: bool
      ## Tell whether declaration is forward one, with no body, whose routine follows.
    is_block: bool
      ## Tell whether value of binding opens `block`, on declaration's line or on line below `=`.
    is_equals: bool
      ## Tell whether `=` closes first line outside bracket, with no string or comment past it.
    is_case: bool
      ## Tell whether value is `case` expression, whose doc trailing last branch reads not.
    is_split: bool
      ## Tell whether doc written below declaration would split what stands there.
      ##   Line there stands inside bracket of routine's signature, or past one around routine.
      ##   Or it opens block doc, which lexer reads as text of doc above it.
    is_commented_first: bool  ## Tell whether comment trails code of declaration's line.
    is_commented_last: bool  ## Tell whether comment trails code of line value or type ends on.
    first: string  ## Hold text of declaration's line.
    closing: string  ## Hold text of line value or type ends on.
    indent_body: int  ## Count spaces before doc on own line: body's indent, else one level in.
    shown: string  ## Show declaration as message echoes it, e.g. `const SAMPLES`.

  Shape {.pure.} = enum  ## Define move doc takes.
    Join  ## Join next-line doc to declaration's line.
    Split  ## Split trailing doc widening line onto next line.
    SplitUnread  ## Move trailing doc of several lines inside body to next line, marked.
    Indent  ## Move next-line doc that cannot join to indent one level in.
    Above  ## Move doc above declaration where missing doc writes it.
    Inside  ## Join one-line doc inside value to `=` ending its first line.
    Close  ## Move one-line doc inside value after its close.
    BlockInside  ## Move doc first in body of value opening `block` above it, marked unread.
    BlockAfter  ## Move doc trailing `block:` above declaration, marked unread.
    BlockHash  ## Rewrite `##` as `#` and two spaces in doc above value opening `block`.
    BlockMark  ## Give plain `#` doc above value opening `block` at global reach its mark.
    BlockBlank  ## Give doc above value opening `block` blank line above it.
    BlockTwice  ## Leave doc inside or after `block:`, and comment above it, for hand to join.
    BlockBelow  ## Leave for hand `block` opening below `=`, since body needs dedent.
    Signature  ## Move doc on routine's signature line to line after it.
    Blank  ## Remove blank line between routine's signature and its doc.
    Body  ## Give routine's doc indent of body.
    MarkUnread  ## Rewrite `##` doc inside body, which `nim doc` reads not, with `#` and two spaces.
    CallHash  ## Rewrite `##` as `#` and two spaces in doc opening body of block call.
    SectionHash  ## Rewrite `##` as `#` and two spaces in doc on keyword line of section.
    SectionMark  ## Give plain `#` doc on keyword line of section at global reach its mark.
    SectionOutline  ## Move doc on keyword line that lexer joins over lines above keyword, marked.
    SectionAbove  ## Join one-line doc above keyword of section to keyword line, marked unread.
    SectionHashAbove  ## Rewrite `##` as `#` and two spaces in doc above keyword of section.
    SectionMarkAbove  ## Give plain `#` doc above keyword of section at global reach its mark.
    SectionBelow  ## Join `##` doc right below keyword to its line, else move it above, marked.

  MoveDoc = object
    ## Define one doc to move: declaration line, shape, lines replacing span that holds both.
    line: int  ## Locate declaration by zero-based line, which report names.
    shape: Shape  ## Move doc takes, which message names.
    first: int  ## Locate zero-based first line replaced: doc's line above, or declaration's own.
    last: int  ## Locate zero-based last line replaced.
    lines: seq[string]  ## Hold lines standing from `first` to `last` once doc moves; none for hand.
    origins: seq[int]  ## Trace each of `lines` to zero-based line of source; `-1` for none.
    got: string  ## Echo declaration in message, e.g. `const N`.
    indent: int  ## Count indent of doc as found, which message echoes where indent is wrong.

  ValueBlock = object
    ## Define binding whose value opens `block`, and where its doc stands (D1 b and D1 c of #1020).
    ##   Doc stands on own lines above its declaration, after `#` and two spaces.
    ##   Blank line stands above them.
    line: int  ## Locate declaration by zero-based line.
    reach: Reach  ## Mark reach of binding, so plain comment above it inside body is no doc (VI.4).
    is_below: bool  ## Tell whether `block` opens on line below `=`, so body takes two indents.
    above: int
      ## Locate zero-based first line of comment right above declaration, at its indent;
      ##     `line` for none.
    is_clear: bool
      ## Tell whether line above `above` is blank or opens body holding declaration, or is none.
    is_hashed: bool  ## Tell whether comment above holds `##` doc.
    inside: int
      ## Locate zero-based first line of `##` doc after `block:`, else first in its body;
      ##     `-1` for none.
    ends: int  ## Locate zero-based last line of that doc, as lexer joins it.
    offset: Option[int]
      ## Locate `##` of doc trailing `block:` by byte offset; none for doc on own line.
    shown: string  ## Show declaration as message echoes it, e.g. `const LUT`.

  Section = object
    ## Define section bare keyword opens, at any reach, and where its doc stands.
    ##   Its doc stands so (D1 b, D1 c and `D3 a` of #1020):
    ##     On keyword line, after `#` and two spaces.
    ##     Else on own lines above keyword, where that line is too long.
    line: int  ## Locate keyword by zero-based line.
    keyword: string  ## Name keyword opening section, e.g. `const`.
    reach: Reach  ## Reach binding takes on keyword's line, which every name of section shares.
    offset: int
      ## Locate comment trailing keyword, its doc at every reach, by byte offset; `-1` for none.
    joined: int
      ## Locate zero-based last line lexer joins to `##` doc trailing keyword; else `line`.
    above: int
      ## Locate zero-based first line of comment right above keyword, at its indent;
      ##     `line` for none.
    is_hashed: bool  ## Tell whether comment above holds `##` doc.
    below: int
      ## Locate zero-based first line of `##` doc right below keyword.
      ##   Locate it only where either holds:
      ##     Section holds no other doc.
      ##     Inside routine, block or entry block, section holds none on keyword line.
      ##   `-1` for none, and for doc above name whose value opens `block`, which is that name's.
    ends: int  ## Locate zero-based last line of doc right below keyword.
    is_called: bool
      ## Tell whether comment right above keyword is doc opening body of call (`linesCallDoc`).
      ##   So doc moving above keyword takes blank line between two docs.

  Default = object
    ## Define type to drop from parameter: byte span from name's end to `=`, and type read.
    line: int  ## Locate parameter by zero-based line.
    start: int  ## Locate parameter's name by byte offset.
    first: int  ## Bound parameter's name by byte offset after it.
    after: int  ## Locate `=` by byte offset.
    got: string  ## Quote parameter as written.


const  #  List keywords that declare or continue, and spell docs that wait.
  ROUTINES_DEFAULTED = ["converter", "func", "iterator", "method", "proc"]
    ## List keywords whose parameter without type takes type of its default.
  STEP_INDENT = 2  ## Count spaces one level indents (Article X.1).
  TEXT_EMPTY = "TODO: Document."
    ## Spell text of doc waiting for honest text (Article VI.1); `skips.nim` reaches it.
  DOC_EMPTY = "## " & TEXT_EMPTY  ## Hold doc waiting for text, where `nim doc` reads it.
  COMMENT_EMPTY = MARK_UNREAD & TEXT_EMPTY
    ## Hold doc waiting for text where `nim doc` reads none.
    ##   E.g. doc of section or of value opening `block`.
    ##   `#` and two spaces mark it (VI.9; D1 b of #1020).
  PRAGMAS_EXEMPT = ["borrow", "error"]
    ## List pragmas that leave doc of operator nothing to add (VI.1).
    ##   Borrow does what its base type does, and message of `error` says what to call instead.
    ##   Message that opens with `TAG_NOTE` plans operator, which takes its doc (IV.1).
    ##   Cost: borrow or poison with no comment near it passes too.
  TAG_NOTE = "TODO:"  ## Open text of doc holding design note in place of text (VIII.3).


func wordFirst(code: string): string =
  ## Read leading identifier of code line.
  let s = code.strip
  var k = 0
  while k < s.len and s[k] in {'a' .. 'z', 'A' .. 'Z', '0' .. '9', '_'}: inc k
  s[0 ..< k]


func isDoc(code, kept: string): bool =
  ## Decide whether line holds `##` doc alone, never block doc.
  let text = kept.strip
  code.strip.len == 0 and text.startsWith("##") and not text.startsWith("##[")


func isDocTrailing(code, kept: string): bool =
  ## Decide whether `##` doc trails code of line.
  let at = kept.find('#', code.strip(leading = false).len)
  code.strip.len > 0 and at >= 0 and kept.continuesWith("##", at)


func isOpeningBlock(code: string): bool =
  ## Decide whether code line ends opening `block`, labelled or not.
  let s = code.strip
  if not s.endsWith(":"): return false
  let words = s[0 ..< ^1].splitWhitespace
  words.len > 1 and (words[^1] == "block" or words[^2] == "block")


func isBlockBelow(code: openArray[string], i: int): bool =
  ## Decide whether code line `i` ends on `=` and next line holding code opens `block` alone.
  ##   Only where that `block`, labelled or not, stands at deeper indent.
  ##   Never where `=` closes head of routine, as lambda's.
  let head = code[i].strip
  if not head.endsWith(" ="): return false
  var spoken = head[0 ..< ^1]  # Identifiers alone, each apart.
  for c in spoken.mitems:
    if c notin {'a' .. 'z', 'A' .. 'Z', '0' .. '9', '_'}: c = ' '
  if spoken.splitWhitespace.anyIt(it in KEYWORDS_ROUTINE): return false
  var k = i + 1
  while k < code.len and code[k].strip.len == 0: inc k
  if k >= code.len or code[k].indentWidth <= code[i].indentWidth: return false
  let words = code[k].splitWhitespace
  words == @["block:"] or (words.len == 2 and words[0] == "block" and words[1].endsWith(":"))


func section(code: openArray[string], i: int): string =
  ## Read keyword of section holding binding on line `i`, e.g. `const`; `binding` where none.
  if code[i].wordFirst in KEYWORDS_SECTION: return code[i].wordFirst
  for k in countdown(i - 1, 0):
    if code[k].strip.len == 0 or code[k].indentWidth >= code[i].indentWidth: continue
    let word = code[k].wordFirst
    return if word in KEYWORDS_SECTION: word else: "binding"
  "binding"


func isJoinable(line: string; is_commented: bool; doc: string): bool =
  ## Decide whether doc joins line: line holds no comment, and joined line fits.
  not is_commented and not (line.strip(leading = false) & ' '.repeat(GAP_COMMENT) & doc).isWide


func marked(texts: openArray[string]): seq[string] =
  ## Write each line of doc where `nim doc` reads none, each stripped, after its mark.
  ##   Lines stand so (VI.2; D1 b of #1020):
  ##     First line of text after `#` and two spaces.
  ##     Each line below it as many spaces deeper than first as it stood, so outline keeps its
  ##         steps.
  ##   Run of `#` opening line becomes one, and stands alone where line holds no text.
  var shift = none(int)
  for text in texts:
    let
      rest = text.strip(trailing = false, chars = {'#'})
      body = rest.strip(trailing = false)
      step = rest.len - body.len
    if body.len == 0:
      result.add "#"
      continue
    if shift.isNone: shift = some(STEP_UNREAD - step)
    result.add "#" & ' '.repeat(max(step + shift.get, 1)) & body


func markedAt(texts: openArray[string], is_unread: bool): seq[string] =
  ## Write doc lines with mark of their place.
  ##   They take `#` and two spaces where `nim doc` reads none (`marked`), else stay as given.
  if is_unread: texts.marked else: @texts


func stepPlain(text: string): int =
  ## Count spaces between `#` opening comment and its text.
  let rest = text[1 .. ^1]
  rest.len - rest.strip(trailing = false).len


func generated(code: seq[string]): seq[bool] =
  ## Mark each line of code inside body of `quote do:`, which generator writes (VI.1).
  result = newSeq[bool](code.len)
  for k, line in code:
    if not line.strip.endsWith("quote do:"): continue
    var below = k + 1
    while below < code.len and
        (code[below].strip.len == 0 or code[below].indentWidth > line.indentWidth):
      result[below] = true
      inc below


func linesNested(source: string, tokens: seq[Token]): seq[bool] =
  ## Mark each line whose first token of code stands inside bracket, so expression holds it.
  result = newSeq[bool](source.count('\n') + 1)
  var
    ended = newSeq[bool](result.len)  # Line token of code ends on.
    depth = 0  # Brackets open before token.
  for t in tokens:
    if t.kind == KindToken.Comment: continue
    if not ended[t.line] and depth > 0: result[t.line] = true
    ended[t.lineLast(source)] = true
    if t.kind == KindToken.Open: inc depth
    elif t.kind == KindToken.Close: depth = max(depth - 1, 0)


func linesCalling(source: string, declaring: seq[string]): seq[bool] =
  ## Mark each line opening body of block that call opens, as `suite "…":` does.
  ##   Such line opens statement outside brackets, and continues no expression.
  ##   It declares in no section of `declaring`.
  ##   Its first word is name, never keyword, and its last token is `:`.
  ##   `quote do:` opens generated code, whose docs read where macro expands, so it opens none.
  let
    code = source.codeOnly.split('\n')
    tokens = source.tokens
  result = newSeq[bool](code.len)
  var
    firsts = newSeqWith(code.len, -1)  # First code token opening each line.
    befores = newSeqWith(code.len, -1)  # Code token right before that one.
    lasts = newSeqWith(code.len, -1)  # Last code token ending on each line.
    depths = newSeq[int](code.len)  # Brackets open before line's first token.
    depth = 0
    previous = -1  # Last code token read.
  for k, t in tokens:
    if t.kind == KindToken.Comment: continue
    if firsts[t.line] < 0 and (previous < 0 or tokens[previous].lineLast(source) < t.line):
      (firsts[t.line], befores[t.line], depths[t.line]) = (k, previous, depth)
    lasts[t.lineLast(source)] = k
    if t.kind == KindToken.Open: inc depth
    elif t.kind == KindToken.Close: depth = max(depth - 1, 0)
    previous = k
  for d in 0 ..< code.len:
    if firsts[d] < 0 or lasts[d] < 0 or depths[d] > 0 or declaring[d].len > 0: continue
    let
      word = code[d].wordFirst
      before = befores[d]
    if tokens[lasts[d]].spelling(source) != ":" or tokens[firsts[d]].kind != KindToken.Word or
        word.isKeyword or code[d].strip.endsWith("quote do:"):
      continue
    if before >= 0:
      let text = tokens[before].spelling(source)
      if tokens[before].kind in {KindToken.Open, KindToken.Comma} or text in OPERATORS_KEYWORD or
          (tokens[before].kind == KindToken.Operator and text notin [":", "="]):
        continue
    result[d] = true


func linesCallDoc(lines, code, kept: seq[string]; calling: seq[bool]): seq[bool] =
  ## Mark each line of comment opening body of block that call opens (`linesCalling`).
  ##   Comment stands right below call's line, at deeper indent, and is one of these:
  ##     `##` doc with each line lexer joins to it.
  ##     `#` comment whose first line `#` and two spaces mark.
  ##       It holds each own-line `#` line below that first line, at its column.
  ##       Lines group as `outlines.nim` groups comment.
  ##   Nim reads it as doc of no call (suite "Article VI.9").
  result = newSeq[bool](lines.len)
  for c in 0 ..< lines.len - 1:
    if not calling[c]: continue
    let
      first = c + 1
      text = kept[first].strip
    if code[first].strip.len > 0 or lines[first].indentWidth <= lines[c].indentWidth: continue
    if isDoc(code[first], kept[first]):
      var k = first
      while k < lines.len and isDoc(code[k], kept[k]):
        result[k] = true
        inc k
    elif text.isUnread:
      let column = lines[first].indentWidth
      var k = first
      while k < lines.len and code[k].strip.len == 0 and lines[k].indentWidth == column and
          kept[k].strip.startsWith("#") and not kept[k].strip.startsWith("##") and
          not kept[k].strip.startsWith("#["):
        result[k] = true
        inc k


func indentBody(lines, code, kept: openArray[string]; first, indent: int): int =
  ## Read indent of body of routine at `indent`, whose lines open at zero-based line `first`.
  ##   It is that of first line there but comment, since comment above code can stand anywhere.
  ##     String alone is body too, though `code` blanks it and `kept` does.
  ##   Routine with no body below takes one level in.
  var k = first
  while k < lines.len and code[k].strip.len == 0 and
      (lines[k].strip.len == 0 or kept[k].strip.len > 0):
    inc k
  if k < lines.len and lines[k].indentWidth > indent: lines[k].indentWidth
  else: indent + STEP_INDENT


func isForwarding(tokens: openArray[Token], source: string): bool =
  ## Decide whether body of routine reads as forward: one expression, one operator at most (VI.1).
  ##   One operator passes, since `m ∧ n` is alias of operator (III.2).
  ##     Body applying two derives value of its own.
  ##   No keyword of statement passes: `if` decides, `proc` makes closure, `discard` drops value.
  ##     `return` opening body passes, since value it hands on is same without it.
  ##     Iterator forwards by one walk with one yield: `for x in xs: yield x`.
  ##   Semicolon refuses body, since it parts two statements.
  ##   `.`, `:` and `=` apply nothing, since they stand for field, type and named argument.
  ##     Keyword after `.` names field.
  ##   Cost: assignment, constructor and interpolated string read as calls, so they pass.
  ##   Cost: each prefix counts, and so does range, so `f($a, $b)` and `a in {B..C}` take doc.
  ##   Cost: keyword inside type refuses body, as in `cast[proc ()](p)`.
  var
    operators = 0
    walk: seq[string]  # Keywords of iterator's walk, in order.
  for k, t in tokens:
    let text = t.spelling(source)
    case t.kind
    of KindToken.Semicolon: return false
    of KindToken.Operator:
      if text notin [".", ":", "="]: inc operators
    of KindToken.Word:
      if (k == 0 and text == "return") or (k > 0 and tokens[k-1].spelling(source) == "."): continue
      if text in ["for", "yield"]: walk.add text
      elif text in KEYWORDS_STATEMENT: return false
      elif text == "not" or text in OPERATORS_KEYWORD: inc operators
    else: discard
  operators <= 1 and (walk.len == 0 or walk == @["for", "yield"])


func placements(source: string): seq[Placement] =
  ## Read where doc of each declaration that takes one stands, once for each line.
  ##   Read also what decides where `nim doc` reads it.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    kept = source.codeAndComments.split('\n')
    tokens = source.tokens
    partners = tokens.partners
    starts = source.lineStarts
    quoted = code.generated  # Line inside `quote do:` body, generated code.
    nested = source.linesNested(tokens)  # Line whose first token of code stands inside bracket.
    bodied = source.linesBodied  # Line inside body, where `nim doc` reads no doc.
  var
    continues = newSeq[bool](lines.len)
      # Line whose statement runs on, where one of these holds:
      #   String or comment spans past it.
      #   Its last token is `,`, or operator closing on `=` or `&`.
    ended = newSeq[bool](lines.len)  # Line token of code ends on, closing `"""` among them.
    spanned = newSeq[bool](lines.len)  # Line token from line above runs into.
    commented = newSeq[bool](lines.len)  # Line comment trails code on, or block comment closes on.
    trailing = newSeqWith(lines.len, -1)  # Byte offset of `##` doc trailing code of each line.
    opening = newSeq[bool](lines.len)  # Line doc opens, line doc or block, with no code before.
    trailing_unread = newSeqWith(lines.len, -1)  # Byte offset of doc Nim reads not trailing code.
    opening_unread = newSeq[bool](lines.len)  # Line doc Nim reads not opens, with no code before.
    endings = newSeq[string](lines.len)  # Spelling of last token of code on each line.
    keywords = newSeqWith(lines.len, -1)  # First routine keyword token on each line.

  func endPast(j: int): int =
    ## Read zero-based line string or comment spanning past line `j` closes on; `j` where none.
    result = j
    while result + 1 < lines.len and spanned[result+1]: inc result

  func endSignature(i: int): tuple[line: int, opener: Option[int]] =
    ## Read zero-based line signature of routine on line `i` ends on, and token opening its body.
    ##   It ends on line of `=` opening body, else on line of its last token, as forward
    ##       declaration's.
    ##   String body opens runs past it.
    var (j, last) = (keywords[i], keywords[i])
    if j < 0: return (i, none(int))
    while j < tokens.len:
      let t = tokens[j]
      if t.kind == KindToken.Comment:
        inc j
        continue
      if t.line > tokens[last].lineLast(source) and
          lines[t.line].indentWidth <= lines[i].indentWidth:
        break
      if t.kind == KindToken.Operator and t.spelling(source) == "=":
        return (endPast(t.line), some(j))
      last = if t.kind == KindToken.Open and partners[j] > j: partners[j] else: j
      j = last + 1
    (endPast(tokens[last].lineLast(source)), none(int))

  func isExempt(i: int): bool =
    ## Decide whether signature on line `i` holds pragma of `PRAGMAS_EXEMPT`, on any of its lines.
    ##   Pragma of parameter is none of routine, and nor is value of pragma.
    let (e, opener) = endSignature(i)
    var j = keywords[i]
    while j < tokens.len and tokens[j].line <= e and some(j) != opener:
      if tokens[j].kind != KindToken.Open:
        inc j
        continue
      if tokens[j].spelling(source) == "{.":
        var is_first = true  # Token opens pragma, so it is its name.
        for k in j+1..<partners[j]:
          if tokens[k].kind == KindToken.Comment: continue
          if is_first and tokens[k].spelling(source).isWordAmong(PRAGMAS_EXEMPT):
            # Message stands after `:`, and its quotes open it.
            let message = if k + 2 < partners[j]: tokens[k+2].spelling(source) else: ""
            return not message.strip(chars = {'"', ' ', '\n'}).startsWith(TAG_NOTE)
          is_first = tokens[k].kind == KindToken.Comma
      j = max(partners[j], j) + 1

  func isBracketed(i, e: int): bool =
    ## Decide whether bracket opened on lines `i` to `e` of signature stays open past them.
    ##   Decide it for bracket around routine that closes there too.
    ##   Doc written below such line would split expression, or stand outside routine.
    let k = keywords[i]
    if k < 0: return false
    var depth = 0
    for j in k ..< tokens.len:
      if tokens[j].line > e: break
      if tokens[j].kind == KindToken.Open: inc depth
      elif tokens[j].kind == KindToken.Close: dec depth
      if depth < 0: return true
    depth > 0

  func endValue(i: int): int =
    ## Read zero-based line declaration on line `i` ends on, value or type.
    ##   It is first line closing its brackets whose statement runs on no further.
    var depth = 0
    for j in i..<code.len:
      for c in code[j]:
        if c in {'(', '[', '{'}: inc depth
        elif c in {')', ']', '}'}: dec depth
      if depth <= 0 and not continues[j]: return j
    i

  func endBinding(i: int): int =
    ## Read zero-based line value of binding on line `i` ends on.
    ##   It is that of `endValue`, then each line of code below it at deeper indent.
    ##     E.g. branch of `when` or body of `block`, which Nim reads as part of value.
    result = endValue(i)
    let indent = lines[i].indentWidth
    var k = result + 1
    while k < code.len:
      if code[k].strip.len == 0:
        inc k
        continue
      if code[k].indentWidth <= indent: break
      result = endValue(k)
      k = result + 1

  func isDelegation(j: int): bool =
    ## Decide whether line `j` declares borrow, or forward whose whole body stands on it.
    if code[j].wordFirst notin KEYWORDS_ROUTINE: return false
    if "{.borrow" in code[j]: return true
    let opener = endSignature(j).opener
    if opener.isNone or tokens[opener.get].line > j: return false

    # Read body to its end, which is line whose next code stands no deeper.
    let first = opener.get + 1
    var after = first
    while after < tokens.len and (tokens[after].line == j or
        lines[tokens[after].line].indentWidth > lines[j].indentWidth):
      if tokens[after].kind != KindToken.Comment and tokens[after].lineLast(source) > j:
        return false
      inc after
    after > first and isForwarding(tokens.toOpenArray(first, after - 1), source)

  func docPlaced(i, e: int; kind: KindName; is_unread: bool): Option[tuple[line, offset: int]] =
    ## Read line and byte offset of doc standing in place for declaration of `kind` on line `i`.
    ##   Declaration's value or signature ends on line `e`.
    ##   Doc in place trails either line, or opens first line below either at deeper indent.
    ##     But for routine it opens below its signature alone.
    ##   None where no doc stands so.
    ##   Doc Nim reads not counts where `is_unread`.
    for j in [i, e]:
      if trailing[j] >= 0: return some((line: j, offset: trailing[j]))
      if is_unread and trailing_unread[j] >= 0:
        return some((line: j, offset: trailing_unread[j]))
    let top = if kind == KindName.Routine: e else: i
    for j in [top, e]:
      var below = j + 1
      while below < lines.len and lines[below].strip.len == 0: inc below
      if below < lines.len and (opening[below] or (is_unread and opening_unread[below])) and
          lines[below].indentWidth > lines[i].indentWidth:
        return some((line: below, offset: lines[below].indentWidth))
    none(tuple[line, offset: int])

  # Mark lines statements run past or open inside brackets, docs trail or open, and routine
  #     keywords.
  var depth = 0  # Brackets open before token.
  for k, t in tokens:
    let last = t.lineLast(source)
    for line in t.line..<last:
      continues[line] = true
      spanned[line+1] = true
    if keywords[t.line] < 0 and t.spelling(source) in KEYWORDS_ROUTINE: keywords[t.line] = k
    if t.kind == KindToken.Comment:
      let
        is_doc = t.spelling(source).startsWith("##")
        is_unread = t.spelling(source).isUnread
      if ended[t.line]:
        commented[t.line] = true
        if is_doc and trailing[t.line] < 0: trailing[t.line] = t.first - starts[t.line]
        if is_unread and trailing_unread[t.line] < 0:
          trailing_unread[t.line] = t.first - starts[t.line]
      elif is_doc and not spanned[t.line]: opening[t.line] = true
      elif is_unread and not spanned[t.line]: opening_unread[t.line] = true
      if last > t.line: commented[last] = true
      continue
    ended[last] = true
    let text = t.spelling(source)
    endings[last] = text
    if t.kind == KindToken.Open: inc depth
    elif t.kind == KindToken.Close: depth = max(depth - 1, 0)
    continues[last] = t.kind == KindToken.Comma or
        (t.kind == KindToken.Operator and (text.endsWith("=") or text.endsWith("&")))

  # Mark each borrow or forward in stack: run of such on one line each, at one indent (VI.1).
  #   Group comment heads run at that indent, `#` and never doc.
  #   Walk down reads each routine once, and none where no such comment stands above.
  var stacked = newSeq[bool](lines.len)
  for i in 1 ..< lines.len:
    if keywords[i] < 0 or lines[i-1].indentWidth != lines[i].indentWidth: continue
    if not stacked[i-1]:
      let above = lines[i-1].strip
      if not above.startsWith("#") or above.startsWith("##"): continue
    stacked[i] = isDelegation(i)

  # First line holding code or opening doc: doc whose run opens there is doc of module.
  var heading = lines.len
  for k in 0 ..< lines.len:
    if code[k].strip.len > 0 or opening[k]:
      heading = k
      break

  # Read each declaration that takes doc, once for each line, operator among them.
  var
    found = source.declarations
    exempt = newSeq[bool](lines.len)  # Line of operator that needs no doc.
  for h in source.heads:
    if not h.is_operator: continue
    found.add Declared(keyword: h.keyword, kind: KindName.Routine, line: h.line, name: h.name)
    exempt[h.line-1] = isExempt(h.line - 1)
  var seen: seq[int]  # Line of each declaration read, so names sharing line read once.
  for d in found:
    let i = d.line - 1
    if i < 0 or i >= lines.len or i in seen or quoted[i]: continue
    if d.kind in {KindName.Parameter, KindName.Placeholder}: continue
    if nested[i] and d.kind != KindName.Routine: continue
    if d.kind == KindName.Binding and d.reach != Reach.Global: continue
    seen.add i
    let
      (e, is_bodied) =
        case d.kind
        of KindName.Routine:
          let signature = endSignature(i)
          (signature.line, signature.opener.isSome)
        of KindName.Member: (endPast(i), true)
        of KindName.Binding: (endBinding(i), true)
        else: (endValue(i), true)
      is_unread = d.kind != KindName.Routine and bodied[i]
      doc = docPlaced(i, e, d.kind, is_unread)
      indent = lines[i].indentWidth

    # Read doc above at declaration's indent, which block opening above may own.
    #   Also read line below signature, whose indent routine's doc takes.
    #   Doc under blank lines and `#` comments alone is module's, as `nim doc` reads it (#980:
    #       `D3 a` on file's start, `D1 a` on comments above).
    var top = i - 1
    while top >= 0 and opening[top] and lines[top].indentWidth == indent: dec top
    let
      is_owned = heading > top or (lines[top].strip.len > 0 and lines[top].indentWidth < indent)
    result.add Placement(
      line: i,
      kind: d.kind,
      last: e,
      doc: doc,
      is_trailing: doc.isSome and code[doc.get.line].strip.len > 0,
      is_outlined: doc.isSome and doc.get.line + 1 < lines.len and opening[doc.get.line + 1],
      is_stacked: d.kind == KindName.Routine and stacked[i],
      is_exempt: d.kind == KindName.Routine and exempt[i],
      is_unread: is_unread,
      is_optional: d.kind != KindName.Routine and code[i].wordFirst notin KEYWORDS_SECTION,
      is_above: d.kind != KindName.Routine and i > 0 and opening[i-1] and
        lines[i-1].indentWidth == indent and not is_owned,
      is_forward: d.kind == KindName.Routine and not is_bodied and not exempt[i] and
        found.anyIt(it.kind == KindName.Routine and it.name == d.name and it.line > d.line),
      is_block: d.kind == KindName.Binding and (code[i].isOpeningBlock or code.isBlockBelow(i)),
      is_equals: endings[i] == "=" and not (i + 1 < lines.len and spanned[i+1]) and
        code[i].count({'(', '[', '{'}) <= code[i].count({')', ']', '}'}),
      is_case: " = case " in code[i],
      is_split: (d.kind == KindName.Routine and isBracketed(i, e)) or
        (e + 1 < lines.len and opening[e+1] and lines[e+1].strip.startsWith("##[")),
      is_commented_first: commented[i],
      is_commented_last: commented[e],
      first: lines[i],
      closing: lines[e],
      indent_body:
        if d.kind == KindName.Routine: lines.indentBody(code, kept, e + 1, indent)
        else: indent + STEP_INDENT,
      shown:
        case d.kind
        of KindName.Routine: d.keyword & " " & d.name
        of KindName.Binding: code.section(i) & " " & d.name
        else: ($d.kind).toLowerAscii & " " & d.name,
    )


func sections(source: string): seq[string] =
  ## Read keyword of section each line of code declares in, e.g. `const`.
  ##   Read it for line opening there, outside brackets, that continues no expression.
  ##   Keyword is empty for other line, and for section keyword alone on its line.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    tokens = source.tokens
  result = newSeq[string](lines.len)
  var
    firsts = newSeqWith(lines.len, -1)  # First token of each line opening there.
    lasts = newSeqWith(lines.len, -1)  # Last code token ending on each line.
    depths = newSeq[int](lines.len)  # Brackets open before line's first token.
    spanned = newSeq[bool](lines.len)  # Line inside or opening token spanning lines.
    depth = 0
  for k, t in tokens:
    let last = t.lineLast(source)
    if firsts[t.line] < 0 and (k == 0 or tokens[k - 1].lineLast(source) < t.line):
      firsts[t.line] = k
      depths[t.line] = depth
    if last > t.line:
      for line in t.line .. last: spanned[line] = true
    if t.kind != KindToken.Comment: lasts[last] = k
    if t.kind == KindToken.Open: inc depth
    elif t.kind == KindToken.Close: depth = max(depth - 1, 0)

  # Find line that encloses each line of code: nearest above at shallower indent, `-1` where none.
  #   One pass finds it, so long block costs its length, and not its square.
  var
    enclosing = newSeqWith(lines.len, -1)
    opened: seq[int]  # Lines whose block still runs, each at deeper indent than one before.
  for d in 0 ..< lines.len:
    if code[d].strip.len == 0: continue
    let indent = code[d].indentWidth
    while opened.len > 0 and code[opened[^1]].indentWidth >= indent: opened.setLen(opened.len - 1)
    if opened.len > 0: enclosing[d] = opened[^1]
    opened.add d

  for d in 0 ..< lines.len:
    let first = firsts[d]
    if first < 0 or code[d].strip.len == 0 or spanned[d] or depths[d] > 0 or lasts[d] < 0:
      continue
    let
      word = code[d].wordFirst
      stripped = code[d].strip
      ending = tokens[lasts[d]]
      text_ending = ending.spelling(source)
    if word in KEYWORDS_ROUTINE or stripped in KEYWORDS_SECTION or stripped.startsWith("{"):
      continue

    # Line continuing expression declares nothing, but value it opens may hold doc.
    #   Section keyword opens statement, wherever token before it stands.
    let is_opening = text_ending == "=" or code[d].isOpeningBlock or ending.kind == KindToken.Open
    if not is_opening and (ending.kind in {KindToken.Open, KindToken.Comma, KindToken.Operator} or
        text_ending in OPERATORS_KEYWORD):
      continue
    if first > 0 and word notin KEYWORDS_SECTION:
      var previous = first - 1
      while previous > 0 and tokens[previous].kind == KindToken.Comment: dec previous
      let before = tokens[previous]
      if before.kind in {KindToken.Open, KindToken.Comma} or
          (before.kind == KindToken.Operator and before.spelling(source) != ":") or
          before.spelling(source) in OPERATORS_KEYWORD:
        continue

    # Declaration context: section keyword on line, or above it through enclosing lines.
    #   Line inside body of value, as of `block`, declares in no section.
    var
      section = if word in KEYWORDS_SECTION: word else: ""
      parent = d
    while section.len == 0 and code[parent].indentWidth > 0:
      parent = enclosing[parent]
      if parent < 0 or code[parent].wordFirst in KEYWORDS_ROUTINE: break
      let above = code[parent].strip
      if above notin KEYWORDS_SECTION and (above.endsWith("=") or above.isOpeningBlock): break
      if code[parent].wordFirst in KEYWORDS_SECTION: section = code[parent].wordFirst
    result[d] = section


func ownership(source: string, found: seq[Placement]): tuple[owned: seq[bool], heading: int] =
  ## Read each line of `##` doc that declaration of `found` holds in place, or that routine holds.
  ##   Routine there is one whose name no declaration reads, operator among them.
  ##   Read also first line holding code or opening doc.
  ##     So doc opening there is module's (#980: `D3 a` on file's start, `D1 a` on comments
  ##         above).
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    kept = source.codeAndComments.split('\n')
  result.owned = newSeq[bool](lines.len)
  for p in found:
    if p.doc.isSome: result.owned[p.doc.get.line] = true
  for h in source.heads:
    var below = h.last  # Zero-based line after signature.
    while below < lines.len and lines[below].strip.len == 0: inc below
    if below < lines.len and isDoc(code[below], kept[below]): result.owned[below] = true
  result.heading = lines.len
  for k in 0..<lines.len:
    if code[k].strip.len > 0 or kept[k].strip.startsWith("##"):
      result.heading = k
      break


func commentAbove(
  lines, code, kept: seq[string]; owned, called: seq[bool]; heading, line: int; is_global: bool
): tuple[top: int, is_hashed: bool] =
  ## Read zero-based first line of comment right above line `line`, at its indent.
  ##   Read `line` where none, and read whether it holds `##` doc.
  ##   Walk stops at `##` doc that code above, module, routine or declaration (`owned`) holds,
  ##       as lexer joins it.
  ##     Line `heading` marks module's doc.
  ##   Off global reach, `#` comment counts where `#` and two spaces mark it, or deeper below such
  ##       line.
  ##     It counts so since stage comment stands there (VI.4; D1 b of #1020).
  ##     `##` doc opening body of routine, foreign one among them, is that one's.
  ##   Doc after either mark opening body of block that call opens, as `suite`, is that call's
  ##       (`called`).
  ##   Helper is template, since routine that captures parameter copies it at each call.
  ##     Function in its place copied each line of file for each section (read in C).
  let indent = lines[line].indentWidth

  template isLineDoc(k: int): bool =
    ## Decide whether line `k` holds `##` doc alone.
    k >= 0 and k < lines.len and isDoc(code[k], kept[k])

  result.top = line
  while result.top > 0:
    let
      k = result.top - 1
      text = kept[k].strip
    if code[k].strip.len > 0 or lines[k].indentWidth != indent or not text.startsWith("#") or
        text.startsWith("#[") or text.startsWith("#!") or called[k]:
      break
    if not text.startsWith("##"):
      if not is_global and text.stepPlain < STEP_UNREAD: break
      result.top = k
      continue
    var start = k  # First line of doc lexer joins line `k` into.
    while start > 0 and start.isLineDoc and (isLineDoc(start - 1) or
        isDocTrailing(code[start-1], kept[start-1])):
      dec start
    if start == heading or owned[start] or
        toSeq(start..k).anyIt(not it.isLineDoc or lines[it].indentWidth != indent):
      break
    let
      opener = if start > 0: code[start - 1].wordFirst else: ""
      is_opening = start > 0 and code[start - 1].strip.len > 0 and
        lines[start - 1].indentWidth < indent and
        (not opener.isKeyword or opener in KEYWORDS_ROUTINE)
        # Doc opens body of routine, foreign one among them, or of block call opens, as
        #     `suite`, so it is that one's.
    if not is_global and is_opening: break
    result.is_hashed = true
    result.top = start

  # Off global reach, doc opens with its mark, so deeper lines above first such line hold none.
  if not is_global:
    while result.top < line and not kept[result.top].strip.startsWith("##") and
        not kept[result.top].strip.isUnread:
      inc result.top


func blocks(source: string; found: seq[Placement]; declaring: seq[string]): seq[ValueBlock] =
  ## Read each binding whose value opens `block`, at any reach.
  ##   Read each of `found` that reads so.
  ##   Read each line declaring in `const`, `let` or `var` section of `declaring`, with reach of
  ##       its binding.
  ##   Read where its doc stands:
  ##     Comment right above it at its indent (`commentAbove`).
  ##     `##` doc trailing `block:` with lines lexer joins to it, else `##` doc first in its body.
  ##   Doc opening body of call is no stage comment, so doc below it takes blank line above.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    kept = source.codeAndComments.split('\n')
    called = linesCallDoc(lines, code, kept, source.linesCalling(declaring))
  var
    (owned, heading) = source.ownership(found)
    reaches = newSeqWith(lines.len, Reach.Local)
      # Reach of binding keyword line declares, and of section bare keyword opens.
  for d in source.declarations:
    if d.kind == KindName.Binding and d.line in 1 .. lines.len: reaches[d.line - 1] = d.reach
  for bare in source.sectionsBare:
    if bare.line in 1 .. lines.len: reaches[bare.line - 1] = bare.reach

  func reachAt(d: int): Reach =
    ## Read reach of binding on line `d`: of its keyword line, else of bare keyword above it.
    ##   Every name of section shares reach of bare keyword.
    ##   That reach serves where reading of declarations passes over name.
    if code[d].wordFirst in KEYWORDS_SECTION: return reaches[d]
    var k = d - 1
    while k >= 0 and (code[k].strip.len == 0 or code[k].indentWidth >= code[d].indentWidth): dec k
    if k >= 0 and code[k].strip in KEYWORDS_SECTION: reaches[k] else: Reach.Local

  func isLineDoc(k: int): bool =
    ## Decide whether line `k` holds `##` doc alone.
    k >= 0 and k < lines.len and isDoc(code[k], kept[k])

  func trailing(k: int): Option[int] =
    ## Read byte offset of `##` doc trailing code of line `k`; none where line has none.
    let at = kept[k].find('#', code[k].strip(leading = false).len)
    if code[k].strip.len > 0 and at >= 0 and kept[k][at .. ^1].startsWith("##"): some(at)
    else: none(int)

  # Read each binding opening `block`, once for each line.
  #   Read placement that names it, then line declaring in section.
  #   Reading of declarations may pass over such line.
  var candidates: seq[(int, string, Reach)]  # Line of declaration, its echo, and reach.
  for p in found:
    if p.is_block: candidates.add (p.line, p.shown, Reach.Global)
  for d, section in declaring:
    if section notin KEYWORDS_BINDING or candidates.anyIt(it[0] == d) or
        not (code[d].isOpeningBlock or code.isBlockBelow(d)):
      continue
    let
      stripped = code[d].strip
      named = if stripped.wordFirst == section: stripped[section.len .. ^1] else: stripped
    candidates.add (d, section & " " & named.identifierAt(0), d.reachAt)

  # Read doc trailing `block:` or first in body of each, which no comment above other takes.
  for (i, shown, reach) in candidates.sortedByIt(it[0]):
    let is_below = code.isBlockBelow(i)
    var b = ValueBlock(
      line: i,
      reach: reach,
      is_below: is_below,
      above: i,
      inside: -1,
      ends: -1,
      offset: if is_below: none(int) else: i.trailing,
      shown: shown,
    )
    var below = i + 1
    while below < lines.len and lines[below].strip.len == 0: inc below
    if b.offset.isSome: b.inside = i
    elif not is_below and below.isLineDoc and lines[below].indentWidth > lines[i].indentWidth:
      b.inside = below
      owned[below] = true
    if b.inside >= 0:
      b.ends = b.inside
      while isLineDoc(b.ends + 1): inc b.ends
    result.add b

  # Read comment right above each at its indent.
  #   Read also whether one of these stands above it:
  #     Blank line.
  #     Line opening its body.
  #     Stage comment heading its paragraph inside body.
  #     None.
  for b in result.mitems:
    let indent = lines[b.line].indentWidth
    (b.above, b.is_hashed) = commentAbove(
      lines, code, kept, owned, called, heading, b.line, is_global = b.reach == Reach.Global
    )
    let
      top = b.above
      opener = if top > 0: code[top-1].strip else: ""
      remark = if top > 0: kept[top-1].strip else: ""  # Comment right above doc, if any.
    b.is_clear = top == 0 or lines[top - 1].strip.len == 0 or
      (opener.len > 0 and lines[top - 1].indentWidth < indent and
        (opener.endsWith(":") or opener.endsWith("=") or opener in KEYWORDS_SECTION)) or
      (b.reach != Reach.Global and opener.len == 0 and remark.startsWith("#") and
        not remark.startsWith("##") and lines[top - 1].indentWidth == indent and
        not called[top - 1])


func sectionsDoc(source: string; found: seq[Placement]; declaring: seq[string]): seq[Section] =
  ## Read each section bare keyword opens, at any reach (`declared.sectionsBare`), and its doc.
  ##   Doc is one of these:
  ##     Comment trailing keyword, with `##` lines lexer joins to it.
  ##     Comment right above keyword at its indent (`commentAbove`).
  ##   Else it is `##` doc right below keyword at deeper indent, with name below it.
  ##     Doc alone is what such section holds, so it stays there.
  ##     It never stands above name whose value opens `block`, which owns it.
  ##   Section in body of `quote do:`, or opening inside bracket, is none of ours.
  ##   Doc opening body of call right above keyword is call's.
  ##     So doc moving above keyword takes blank line between them.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    kept = source.codeAndComments.split('\n')
    quoted = code.generated
    nested = source.linesNested(source.tokens)
    called = linesCallDoc(lines, code, kept, source.linesCalling(declaring))
    (owned, heading) = source.ownership(found)

  func isLineDoc(k: int): bool =
    ## Decide whether line `k` holds `##` doc alone.
    k >= 0 and k < lines.len and isDoc(code[k], kept[k])

  # Read comment trailing keyword, with lines lexer joins to its `##` doc, and comment above it.
  for bare in source.sectionsBare:
    let i = bare.line - 1
    if i < 0 or i >= lines.len or quoted[i] or nested[i]: continue
    var s = Section(
      line: i,
      keyword: bare.keyword,
      reach: bare.reach,
      offset: -1,
      joined: i,
      below: -1,
      ends: -1,
    )
    let at = kept[i].find('#', code[i].strip(leading = false).len)
    s.offset = at
    if at >= 0 and kept[i][at .. ^1].startsWith("##"):
      while isLineDoc(s.joined + 1): inc s.joined
    (s.above, s.is_hashed) = commentAbove(
      lines, code, kept, owned, called, heading, i, is_global = s.reach == Reach.Global
    )
    s.is_called = i > 0 and called[i - 1]

    # Doc right below keyword, where section holds none on its line, nor above it at global reach.
    #   Comment above local keyword may be stage comment or doc of block holding it (VI.4).
    var k = i + 1
    while isLineDoc(k) and lines[k].indentWidth > lines[i].indentWidth: inc k
    var name = k  # First line of code below doc.
    while name < lines.len and code[name].strip.len == 0: inc name
    let is_named = name < lines.len and lines[name].indentWidth > lines[i].indentWidth
    if s.offset < 0 and (s.above == i or s.reach != Reach.Global) and k > i + 1 and is_named and
        not (k < lines.len and (code[k].isOpeningBlock or code.isBlockBelow(k))):
      (s.below, s.ends) = (i + 1, k - 1)
    result.add s


func linesDocType*(source: string): seq[int] =
  ## Read zero-based line opening doc of each type holding doc in its place.
  ##   Read it also for each section of types, whose doc stands in place of docs of its types.
  ##   Reader of verbs holds that doc to `Define` (VI.1; `verbs.nim`).
  if "type" notin source: return  # Declares none, as many suites do.
  let found = source.placements
  for p in found:
    if p.kind == KindName.Type and p.doc.isSome: result.add p.doc.get.line
  for s in source.sectionsDoc(found, source.sections):
    if s.keyword != "type": continue
    if s.offset >= 0: result.add s.line
    if s.above < s.line: result.add s.above
    if s.below >= 0: result.add s.below


func target(p: Placement, doc: string): (int, ShapeWrite) =
  ## Read line doc of placement takes, and how, where `nim doc` reads it.
  ##   Doc takes one of these places:
  ##     Below routine's signature.
  ##     On declaration's one line, else below it.
  ##     For value or type over lines, after `=` closing first line, else at its close.
  ##   Forward declaration's waits for doc its routine holds.
  ##   Value opening `block` takes it above, where `nim doc` reads none.
  ##   Doc text decides whether joined line fits.
  let
    shape_first =
      if p.first.isJoinable(p.is_commented_first, doc): ShapeWrite.Join else: ShapeWrite.Below
    shape_last =
      if p.closing.isJoinable(p.is_commented_last, doc): ShapeWrite.Join else: ShapeWrite.Below
  if p.is_forward: (p.last, ShapeWrite.Forward)
  elif p.is_split: (p.last, ShapeWrite.Split)
  elif p.kind == KindName.Routine: (p.last, ShapeWrite.Below)
  elif p.is_block: (p.line, ShapeWrite.Above)  # above, as `#` (D1 c of #1020)
  elif p.last == p.line: (p.line, shape_first)
  elif p.is_equals and shape_first == ShapeWrite.Join: (p.line, ShapeWrite.Join)  # below `=` none
  elif p.is_case: (p.last, ShapeWrite.Below)  # doc trailing last branch reads not
  else: (p.last, shape_last)


func writesDoc(source: string): seq[WriteDoc] =
  ## Find each declaration with no doc in its place, and each doc holding design note.
  let
    lines = source.split('\n')
    found = source.placements
    declaring = source.sections
    valued = source.blocks(found, declaring)

  # Section takes doc on its keyword line wherever its names took one (VI.1).
  #   `type` takes it at every reach, binding at global reach alone.
  #   Comment there counts at every reach, since stage comment stands on own line (VI.4).
  #   So does comment above keyword, but plain one inside body.
  #   So does `##` doc right below keyword that doc position moves there.
  for s in source.sectionsDoc(found, declaring):
    let is_required = s.keyword == "type" or s.reach == Reach.Global
    if not is_required or s.offset >= 0 or s.above < s.line or s.below >= 0: continue
    result.add WriteDoc(
      line: s.line,
      shape: ShapeWrite.Keyword,
      at: s.line,
      offset: -1,
      indent: lines[s.line].indentWidth,
      got: s.keyword,
    )

  for p in found:
    # Pass name whose doc is optional: field, enum member, and name inside section.
    if p.is_optional: continue

    # Pass value opening `block` that holds comment above it, or doc that doc position moves there.
    #   Pass any doc near value whose `block` opens below `=`, which hand moves.
    if p.is_block:
      let b = valued.filterIt(it.line == p.line)
      if b.len == 0 or b[0].above < p.line or b[0].inside >= 0 or (b[0].is_below and p.doc.isSome):
        continue
      result.add WriteDoc(
        line: p.line,
        shape: ShapeWrite.Above,
        at: p.line,
        offset: -1,
        indent: p.first.indentWidth,
        is_clear: b[0].is_clear,
        got: p.shown,
      )
      continue

    # Pass doc in place, unless it holds design note, after either mark.
    if p.doc.isSome:
      let
        (at, offset) = p.doc.get
        doc = lines[at][offset .. ^1].strip
        text = doc.strip(trailing = false, chars = {'#'}).strip
      if not text.startsWith(TAG_NOTE) or text == TEXT_EMPTY: continue
      result.add WriteDoc(
        line: p.line,
        shape: if p.is_outlined: ShapeWrite.Hand else: ShapeWrite.Note,
        at: at,
        offset: offset,
        indent: p.first.indentWidth,
        is_unread: p.is_unread,
        got: doc,
      )
      continue

    # Pass borrow or forward under group comment, and operator borrowed or poisoned anywhere.
    #   Pass doc above at declaration's indent, unless block opening above, or module, owns it.
    #   Write doc where `nim doc` reads it.
    if p.is_stacked or p.is_exempt or p.is_above: continue
    let (at, shape) = p.target(if p.is_unread: COMMENT_EMPTY else: DOC_EMPTY)
    result.add WriteDoc(
      line: p.line,
      shape: shape,
      at: at,
      offset: -1,
      indent: p.indent_body,
      is_unread: p.is_unread,
      got: p.shown,
    )
  result = result.sortedByIt(it.line)


func checkDocsMissing*(path, source: string): seq[Report] =
  ## Report declaration with no doc in its place, and doc holding design note (VI.1).
  ##   Named by its suite and `chain.nim` alone until static pass calls it (`fixes.nim`).
  for write in source.writesDoc:
    let help =
      case write.shape
      of ShapeWrite.Join, ShapeWrite.Below, ShapeWrite.Above, ShapeWrite.Split:
        "write a doc that says what the declaration is or does"
      of ShapeWrite.Keyword:
        "write the doc of the section on its keyword line, after `#` and two spaces"
      of ShapeWrite.Note, ShapeWrite.Hand:
        "move the design note out of the doc, and write the doc in place of `TODO: Document.`"
      of ShapeWrite.Forward: "move the doc of the routine to its forward declaration"
    let message =
      case write.shape
      of ShapeWrite.Join, ShapeWrite.Below, ShapeWrite.Above, ShapeWrite.Split:
        "Declaration takes doc comment; got `" & write.got & "`."
      of ShapeWrite.Keyword:
        "Section takes doc on its keyword line, after `#` and two spaces; got bare `" & write.got &
            "`."
      of ShapeWrite.Note, ShapeWrite.Hand:
        "Doc holds `TODO: Document.` and nothing else; got `" & write.got & "`."
      of ShapeWrite.Forward:
        "Forward declaration takes doc of its routine, which `nim doc` reads there; got `" &
            write.got & "`."
    result.add initReport(path, write.line + 1, Rule.DocMissing, message, help = help)


func fixDocsMissing*(path, source: string): Fix =
  ## Write each doc check reports, last first, but those left for hand.
  ##   Each line written new traces to none.
  let writes = source.writesDoc.filterIt(
    it.shape notin {ShapeWrite.Forward, ShapeWrite.Hand, ShapeWrite.Split}
  )
  var
    lines = source.split('\n')
    origin = toSeq(1..lines.len)
  for write in writes.sortedByIt(it.at).reversed:
    let empty = if write.is_unread: COMMENT_EMPTY else: DOC_EMPTY  # Placeholder its place takes.
    case write.shape
    of ShapeWrite.Join:
      lines[write.at] = lines[write.at].strip(leading = false) & ' '.repeat(GAP_COMMENT) & empty
    of ShapeWrite.Below:
      lines.insert(' '.repeat(write.indent) & empty, write.at + 1)
      origin.insert(0, write.at + 1)
    of ShapeWrite.Note:
      let note = lines[write.at][write.offset .. ^1].strip(trailing = false, chars = {'#'}).strip
      lines[write.at] = lines[write.at][0..<write.offset] & empty
      lines.insert(' '.repeat(write.indent) & "# " & note, write.line)
      origin.insert(0, write.line)
    of ShapeWrite.Above:
      lines.insert(' '.repeat(write.indent) & COMMENT_EMPTY, write.at)
      origin.insert(0, write.at)
      if not write.is_clear:
        lines.insert("", write.at)
        origin.insert(0, write.at)
    of ShapeWrite.Keyword:
      lines[write.at] = lines[write.at].strip(leading = false) & ' '.repeat(GAP_COMMENT) &
          COMMENT_EMPTY
    of ShapeWrite.Forward, ShapeWrite.Hand, ShapeWrite.Split: discard
  result.source = lines.join("\n")
  for write in writes: result.fixed.add initReport(path, write.line + 1, Rule.DocMissing)
  if writes.len > 0: result.origin = origin


func movesLine(
  source: string; valued: seq[ValueBlock]; declaring: seq[string]; bodied: seq[bool]
): seq[MoveDoc] =
  ## Find each doc of type, field, binding or enum member out of its position.
  ##   Find it by line it hangs from, which declares in section of `declaring`.
  ##   Such doc is one of these:
  ##     One-line doc that joins its line or takes indent one level in.
  ##     Trailing doc too wide.
  ##     Doc of several lines or under comment off that indent.
  ##     One-line doc inside value over lines.
  ##     One-line doc under bare `type`.
  ##   Inside body (`bodied`), where `nim doc` reads none, each such doc takes `#` and two spaces
  ##       (D1 b of #1020).
  ##     So does `##` doc in place.
  ##   Value opening `block` of `valued` is `movesBlock`'s.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    kept = source.codeAndComments.split('\n')
    tokens = source.tokens
    partners = tokens.partners
  var
    firsts = newSeqWith(lines.len, -1)  # First token of each line opening there.
    lasts = newSeqWith(lines.len, -1)  # Last code token ending on each line.
    depths = newSeq[int](lines.len)  # Brackets open before line's first token.
    spanned = newSeq[bool](lines.len)  # Line inside or opening token spanning lines.
    depth = 0
  for k, t in tokens:
    let last = t.lineLast(source)
    if firsts[t.line] < 0 and (k == 0 or tokens[k - 1].lineLast(source) < t.line):
      firsts[t.line] = k
      depths[t.line] = depth
    if last > t.line:
      for line in t.line .. last: spanned[line] = true
    if t.kind != KindToken.Comment: lasts[last] = k
    if t.kind == KindToken.Open: inc depth
    elif t.kind == KindToken.Close: depth = max(depth - 1, 0)

  func marker(k: int): Option[int] =
    ## Find byte offset of `#` trailing code of line `k`; none where line has none.
    let at = kept[k].find('#', code[k].strip(leading = false).len)
    if at < 0: none(int) else: some(at)

  func joined(k: int, doc: string): string =
    ## Join doc to line `k`, two spaces before its marker.
    lines[k].strip(leading = false) & ' '.repeat(GAP_COMMENT) & doc

  # Read each line of code opening there, outside brackets, with doc lines below it.
  for d in 0 ..< lines.len:
    let first = firsts[d]
    if first < 0 or code[d].strip.len == 0 or spanned[d] or depths[d] > 0 or lasts[d] < 0:
      continue
    let
      word = code[d].wordFirst
      stripped = code[d].strip
      ending = tokens[lasts[d]]
      text_ending = ending.spelling(source)
      indent = lines[d].indentWidth
      inner = ' '.repeat(indent + STEP_INDENT)
    var below = d + 1
    while below < lines.len and isDoc(code[below], kept[below]) and
        lines[below].indentWidth > indent:
      inc below
    let docs = below - d - 1  # Doc lines below at deeper indent.

    # Bare keyword of section is `movesSection`'s.
    if stripped in KEYWORDS_SECTION: continue
    let section = declaring[d]
    if section.len == 0 or valued.anyIt(it.line == d): continue
    let
      is_opening = text_ending == "=" or code[d].isOpeningBlock or ending.kind == KindToken.Open
      is_unread = bodied[d]  # Line inside body, where `nim doc` reads no doc (D1 b of #1020).
      named = if word in KEYWORDS_SECTION: stripped[word.len .. ^1] else: stripped
      shown = section & " " & named.identifierAt(0)

    # Move one-line doc inside value over lines, which `nim doc` reads not.
    #   It moves after `=` ending first line where it fits, else after close.
    #   `block` that opens no value of binding holds its own.
    #   Doc below doc trailing first line runs on from it, one doc as lexer joins it, so it stays.
    let
      at = marker(d)
      trailed = if at.isNone: "" else: kept[d][at.get .. ^1]
      is_trailed = trailed.startsWith("##") or (is_unread and trailed.isUnread)
      texts = toSeq(d + 1 ..< below).mapIt(lines[it].strip)

    # Trailing `##` doc inside body takes mark.
    #   Doc of several lines takes it on next line, one level in, where its lines stay one comment.
    #   Else it takes mark in place, but doc too wide moves there (below).
    #   Doc whose move would widen line stays for hand.
    if is_unread and trailed.startsWith("##") and docs > 0:
      let written = (@[trailed.strip] & texts).marked
      var move = MoveDoc(
        line: d,
        shape: Shape.SplitUnread,
        first: d,
        last: below - 1,
        lines: @[lines[d][0 ..< at.get].strip(leading = false)],
        origins: @[d],
        got: shown,
      )
      for k, text in written:
        move.lines.add inner & text
        move.origins.add d + k
      if move.lines[1 .. ^1].anyIt(it.isWide):  # Hand moves it; code line only narrows.
        move.lines = @[]
        move.origins = @[]
      result.add move
      continue
    if is_unread and trailed.startsWith("##") and not lines[d].isWide:
      result.add MoveDoc(
        line: d,
        shape: Shape.MarkUnread,
        first: d,
        last: d,
        lines: @[lines[d][0 ..< at.get] & [trailed.strip].marked[0]],
        origins: @[d],
        got: shown,
      )
      continue
    if is_opening:
      if docs != 1 or below >= lines.len or code[below].strip.len == 0 or
          lines[below].indentWidth <= indent:
        continue
      let
        doc = [lines[d + 1].strip].markedAt(is_unread)[0]
        is_balanced = code[d].count({'(', '[', '{'}) <= code[d].count({')', ']', '}'})
      if code[d].isOpeningBlock or is_trailed: continue
      if text_ending == "=" and is_balanced and marker(d).isNone and not joined(d, doc).isWide:
        result.add MoveDoc(
          line: d,
          shape: Shape.Inside,
          first: d,
          last: d + 1,
          lines: @[joined(d, doc)],
          origins: @[d],
          got: shown,
        )
        continue

      # Close of value: partner of bracket ending its first line, else its last line deeper.
      var close = below
      if ending.kind == KindToken.Open and partners[lasts[d]] > lasts[d]:
        close = tokens[partners[lasts[d]]].line
      else:
        for k in below ..< lines.len:
          if lines[k].strip.len == 0: continue
          if lines[k].indentWidth <= indent: break
          close = k
      var move = MoveDoc(line: d, shape: Shape.Close, first: d + 1, last: close, got: shown)
      for k in below .. close:
        move.lines.add lines[k]
        move.origins.add k
      if marker(close).isNone and not joined(close, doc).isWide:
        move.lines[^1] = joined(close, doc)
      else:
        move.lines.add inner & doc
        move.origins.add d + 1
      result.add move
      continue

    # Doc right below declaration's line: one line joins where it fits, else stands one level in.
    #   Doc of several lines or under `#` comment stands one level in too.
    #   Doc trailing line keeps lines below that continue it.
    #   Trailing doc too wide splits.
    #   Inside body, each takes `#` and two spaces, and `##` doc in place takes them where it
    #       stands.
    if at.isNone and docs == 1:
      let doc = texts.markedAt(is_unread)[0]
      if not (lines[d] & ' '.repeat(GAP_COMMENT) & doc).isWide:
        result.add MoveDoc(
          line: d,
          shape: Shape.Join,
          first: d,
          last: d + 1,
          lines: @[lines[d] & ' '.repeat(GAP_COMMENT) & doc],
          origins: @[d],
        )
      elif lines[d + 1].indentWidth != indent + STEP_INDENT or is_unread:
        result.add MoveDoc(
          line: d,
          shape: if lines[d + 1].indentWidth != indent + STEP_INDENT: Shape.Indent
            else: Shape.MarkUnread,
          first: d,
          last: d + 1,
          lines: @[lines[d], inner & doc],
          origins: @[d, d + 1],
          got: shown,
          indent: lines[d + 1].indentWidth,
        )
    elif docs >= 1 and not is_trailed:
      let is_placed = toSeq(d + 1 ..< below).allIt(lines[it].indentWidth == indent + STEP_INDENT)
      if is_placed and not is_unread: continue
      var move = MoveDoc(
        line: d,
        shape: if is_placed: Shape.MarkUnread else: Shape.Indent,
        first: d + 1,
        last: below - 1,
        got: shown,
        indent: lines[d + 1].indentWidth,
      )
      for k, doc in texts.markedAt(is_unread):
        move.lines.add inner & doc
        move.origins.add d + 1 + k
      result.add move
    elif is_trailed and docs == 0 and lines[d].isWide:
      let declared = lines[d][0 ..< at.get].strip(leading = false)
      if declared.isWide: continue
      result.add MoveDoc(
        line: d,
        shape: Shape.Split,
        first: d,
        last: d,
        lines: @[declared, inner & [lines[d][at.get .. ^1]].markedAt(is_unread)[0]],
        origins: @[d, d],
      )


func movesPlaced(source: string, found: seq[Placement]): seq[MoveDoc] =
  ## Find each doc of declaration that missing doc reads out of place, by its placement in `found`.
  ##   Doc above type, field, binding or enum member is one, which moves where missing doc writes
  ##       it.
  ##     But doc above value opening `block` is `movesBlock`'s.
  ##   Routine's doc on its signature line, after blank line, or off indent of its body is one too.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    kept = source.codeAndComments.split('\n')

  func isLineDoc(k: int): bool =
    ## Decide whether line `k` holds `##` doc alone.
    k >= 0 and k < lines.len and isDoc(code[k], kept[k])

  # Lines of doc each declaration holds in place, which no doc above takes again.
  var held: seq[int]
  for p in found:
    if p.doc.isNone: continue
    held.add p.doc.get.line
    var k = p.doc.get.line + 1
    while isLineDoc(k):
      held.add k
      inc k

  # Read doc of each declaration from its placement, above it or below routine's signature.
  for p in found:
    let indent = p.first.indentWidth
    if p.kind != KindName.Routine:
      # Doc above, under blank line or comment, that no declaration holds.
      if p.is_block or not p.is_above or p.doc.isSome: continue
      var top = p.line - 1
      while isLineDoc(top) and lines[top].indentWidth == indent: dec top
      if top >= 0 and code[top].strip.len > 0: continue
      if toSeq(top + 1 ..< p.line).anyIt(it in held): continue
      let
        docs = toSeq(top + 1 ..< p.line).mapIt(lines[it].strip).markedAt(p.is_unread)
        (at, shape) = p.target(if docs.len == 1: docs[0] else: '#'.repeat(LINE_MAX))
      var move = MoveDoc(line: p.line, shape: Shape.Above, first: top + 1, last: at, got: p.shown)
      for k in p.line .. at:
        move.lines.add lines[k]
        move.origins.add k
      if shape == ShapeWrite.Join:
        move.lines[^1] = lines[at].strip(leading = false) & ' '.repeat(GAP_COMMENT) & docs[0]
      else:
        for k, doc in docs:
          move.lines.add ' '.repeat(p.indent_body) & doc
          move.origins.add top + 1 + k
      result.add move
      continue

    # Routine's doc opens line after signature, at indent of body.
    #   That indent is of first code line below doc deeper than routine, else one level in.
    if p.doc.isNone or p.is_forward or p.is_stacked: continue
    let (doc, offset) = p.doc.get
    if p.is_trailing and doc != p.last: continue
    var after = doc + 1
    while isLineDoc(after): inc after
    let
      indent_body = lines.indentBody(code, kept, after, indent)
      inner = ' '.repeat(indent_body)
    if p.is_trailing:
      var move = MoveDoc(
        line: p.line,
        shape: Shape.Signature,
        first: doc,
        last: after - 1,
        lines: @[lines[doc][0 ..< offset].strip(leading = false)],
        origins: @[doc],
        got: p.shown,
      )
      move.lines.add inner & lines[doc][offset .. ^1].strip
      move.origins.add doc
      for k in doc + 1 ..< after:
        move.lines.add inner & lines[k].strip
        move.origins.add k
      result.add move
    elif doc > p.last + 1 or
        toSeq(doc ..< after).anyIt(lines[it].indentWidth != indent_body):
      var move = MoveDoc(
        line: p.line,
        shape: if doc > p.last + 1: Shape.Blank else: Shape.Body,
        first: p.last + 1,
        last: after - 1,
        got: p.shown,
        indent: lines[doc].indentWidth,
      )
      for k in doc ..< after:
        move.lines.add inner & lines[k].strip
        move.origins.add k
      result.add move


func movesBlock(source: string, valued: seq[ValueBlock]): seq[MoveDoc] =
  ## Find each doc of value opening `block` of `valued` out of its position.
  ##   Its position is own lines above its declaration after `#` and two spaces
  ##       (D1 b and D1 c of #1020).
  ##     Blank line stands above them.
  ##   Doc trailing `block:` or first in body moves there.
  ##   `##` above takes that mark, and so does plain `#` doc above at global reach, form #1070
  ##       wrote.
  ##   Comment above under other line takes blank line.
  ##   Doc inside with comment above too, and `block` below `=`, whose body needs dedent, wait for
  ##       hand.
  let lines = source.split('\n')
  for b in valued:
    if b.is_below:
      result.add MoveDoc(
        line: b.line,
        shape: Shape.BlockBelow,
        first: b.line,
        last: b.line,
        got: b.shown,
      )
      continue
    let
      margin = ' '.repeat(lines[b.line].indentWidth)
      first = if b.inside >= 0: b.line else: b.above
      docs = if b.inside >= 0: toSeq(b.inside .. b.ends) else: toSeq(b.above ..< b.line)
      texts = docs.mapIt(
        (if it == b.line: lines[it][b.offset.get .. ^1] else: lines[it]).strip
      )
      written = texts.marked
    var move = MoveDoc(line: b.line, first: first, last: b.line - 1, got: b.shown)
    if b.inside >= 0:
      move.shape = if b.offset.isSome: Shape.BlockAfter else: Shape.BlockInside
      move.last = b.ends
      if b.above < b.line:
        (move.shape, move.first) = (Shape.BlockTwice, b.above)
        result.add move
        continue
    elif b.above == b.line: continue
    elif b.is_hashed: move.shape = Shape.BlockHash
    elif written != texts: move.shape = Shape.BlockMark
    elif not b.is_clear: move.shape = Shape.BlockBlank
    else: continue

    # Blank line above where none stands, then doc after its mark, then declaration's line.
    if not b.is_clear:
      move.lines.add ""
      move.origins.add -1
    for k, text in written:
      move.lines.add margin & text
      move.origins.add docs[k]
    if b.inside >= 0:
      move.lines.add(
        if b.offset.isNone: lines[b.line]
        else: lines[b.line][0 ..< b.offset.get].strip(leading = false)
      )
      move.origins.add b.line
    result.add move


func movesSection(source: string, sections: seq[Section]): seq[MoveDoc] =
  ## Find each doc of section of `sections` out of its position.
  ##   Its position is on keyword line after `#` and two spaces (D1 b and D1 c of #1020).
  ##     Else it is on own lines above keyword, where that line is too long.
  ##   `##` there takes that mark.
  ##   So does plain `#` doc, form #1092 wrote, on keyword line at any reach and above it at
  ##       global reach.
  ##   Doc lexer joins over lines below keyword line moves above it.
  ##   One-line doc above or right below keyword joins keyword line where it fits.
  ##   Else doc below keyword moves above it.
  ##   Comment above keyword joins keyword line at global reach alone.
  ##     It does so since stage comment (VI.4) or doc of block holding local section stands
  ##         there too.
  ##   Doc moving above keyword right below doc opening body of call takes blank line above it.
  ##     So two docs stay apart.
  let lines = source.split('\n')
  for s in sections:
    let
      margin = ' '.repeat(lines[s.line].indentWidth)
      bare =
        if s.offset >= 0: lines[s.line][0..<s.offset].strip(leading = false)
        else: lines[s.line].strip(leading = false)

    func joined(text: string): string =
      ## Join doc line, marked already, to keyword line, two spaces before its marker.
      bare & ' '.repeat(GAP_COMMENT) & text

    var
      move = MoveDoc(line: s.line, first: s.line, last: s.line, got: s.keyword)
      parted: seq[string]  # Blank line above doc moving above keyword, right below call's doc.
    if s.is_called: parted.add ""
    if s.offset >= 0:
      # Doc on keyword line: `##`, or plain `#` of old form at any reach, takes mark.
      #   Outline lexer joins below moves above keyword.
      let text = lines[s.line][s.offset .. ^1].strip
      if text.startsWith("##") and s.joined > s.line:
        (move.shape, move.last) = (Shape.SectionOutline, s.joined)
        let outline = @[text] & toSeq(s.line + 1 .. s.joined).mapIt(lines[it].strip)
        (move.lines, move.origins) = (parted, parted.mapIt(-1))
        for k, written in outline.marked:
          move.lines.add margin & written
          move.origins.add s.line + k
        move.lines.add bare
        move.origins.add s.line
      elif text.startsWith("##"):
        (move.shape, move.lines, move.origins) =
          (Shape.SectionHash, @[[text].marked[0].joined], @[s.line])
      elif text.isUnread: continue
      else:
        (move.shape, move.lines, move.origins) =
          (Shape.SectionMark, @[[text].marked[0].joined], @[s.line])
    elif s.above < s.line:
      # Doc above keyword: one line joins keyword line where it fits at global reach.
      #   Else `##`, or plain `#` at global reach, takes mark there.
      let
        docs = toSeq(s.above..<s.line)
        texts = docs.mapIt(lines[it].strip)
        written = texts.marked
      if s.reach == Reach.Global and docs.len == 1 and not written[0].joined.isWide:
        (move.shape, move.first) = (Shape.SectionAbove, s.above)
        (move.lines, move.origins) = (@[written[0].joined], @[s.line])
      elif s.is_hashed or written != texts:
        move.shape = if s.is_hashed: Shape.SectionHashAbove else: Shape.SectionMarkAbove
        (move.first, move.last) = (s.above, s.line - 1)
        for k, text in written:
          move.lines.add margin & text
          move.origins.add docs[k]
      else: continue
    elif s.below >= 0:
      # Doc right below keyword: one line joins keyword line where it fits, else moves above it.
      let
        texts = toSeq(s.below..s.ends).mapIt(lines[it].strip)
        written = texts.marked
      (move.shape, move.last) = (Shape.SectionBelow, s.ends)
      if s.ends == s.below and not written[0].joined.isWide:
        (move.lines, move.origins) = (@[written[0].joined], @[s.line])
      else:
        (move.lines, move.origins) = (parted, parted.mapIt(-1))
        for k, text in written:
          move.lines.add margin & text
          move.origins.add s.below + k
        move.lines.add lines[s.line]
        move.origins.add s.line
    else: continue
    result.add move


func movesCall(source: string, declaring: seq[string]): seq[MoveDoc] =
  ## Find each `##` doc opening body of block that call opens (`linesCalling`).
  ##   E.g. call is `suite`, `test` or template taking body.
  ##   Each such doc holds each line lexer joins to it.
  ##   `nim doc` reads it as doc of no call (suite "Article VI.9").
  ##     So it takes `#` and two spaces where it stands, and stays doc of that call (D1 b of #1020).
  ##   Doc that is whole body keeps `##`, which Nim reads as statement.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    kept = source.codeAndComments.split('\n')
    calling = source.linesCalling(declaring)
  for c in 0 ..< lines.len - 1:
    let first = c + 1
    if not calling[c] or not isDoc(code[first], kept[first]) or
        lines[first].indentWidth <= lines[c].indentWidth:
      continue
    var last = first
    while last + 1 < lines.len and isDoc(code[last + 1], kept[last + 1]): inc last

    # Leave doc that is whole body, since plain comment would leave call without one.
    var next = last + 1
    while next < lines.len and code[next].strip.len == 0: inc next
    if next == lines.len or code[next].indentWidth <= lines[c].indentWidth: continue
    let written = toSeq(first .. last).mapIt(lines[it].strip).marked
    var move = MoveDoc(
      line: c,
      shape: Shape.CallHash,
      first: first,
      last: last,
      got: code[c].wordFirst,
    )
    for k in first .. last:
      move.lines.add ' '.repeat(lines[k].indentWidth) & written[k - first]
      move.origins.add k
    result.add move


func movesDoc(source: string): seq[MoveDoc] =
  ## Find each doc out of its position (VI.9; STYLE.md §5).
  ##   Find it by line it hangs from, and by its placement.
  ##   Find it also for value opening `block`, for section and for doc opening body of call.
  ##   Find them in order of first line each replaces.
  let
    found = source.placements
    declaring = source.sections
    valued = source.blocks(found, declaring)
  (
    source.movesLine(valued, declaring, source.linesBodied) & source.movesPlaced(found) &
    source.movesBlock(valued) & source.movesSection(source.sectionsDoc(found, declaring)) &
    source.movesCall(declaring)
  ).sortedByIt((it.first, it.line))


func checkDocs*(path, source: string): seq[Report] =
  ## Report doc out of its position (VI.9; STYLE.md §5).
  ##   Doc is of type, field, binding, enum member, routine or section.
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  for move in source.movesDoc:
    let message =
      case move.shape
      of Shape.Join:
        "One-line doc stands on its declaration's line where it fits; got it on next line."
      of Shape.Split:
        "Doc widening its line past `" & $LINE_MAX & "` takes next line; got it on " &
          "declaration's line."
      of Shape.SplitUnread:
        "Doc of several lines inside body takes next line, one level in, after `#` and two " &
          "spaces, since `#` line below trailing comment joins it not; got it trailing `" &
          move.got & "`."
      of Shape.Indent: "Doc on next line stands one level in; got indent `" & $move.indent & "`."
      of Shape.Above:
        "Doc stands after its declaration, never above it; got it above `" & move.got & "`."
      of Shape.Inside:
        "Doc of value over lines stands after `=` ending its first line; got it below `" &
          move.got & "`."
      of Shape.Close:
        "Doc of value over brackets stands after its close; got it below `" & move.got & "`."
      of Shape.BlockInside:
        "Doc of value opening `block` stands above its declaration, after `#` and two spaces; " &
          "got it inside block of `" & move.got & "`."
      of Shape.BlockAfter:
        "Doc of value opening `block` stands above its declaration, after `#` and two spaces; " &
          "got it after `block:` of `" & move.got & "`."
      of Shape.BlockHash:
        "Doc above value opening `block` takes `#` and two spaces, since `nim doc` reads none " &
          "there; got `##` above `" & move.got & "`."
      of Shape.BlockMark:
        "Doc above value opening `block` takes `#` and two spaces, since `nim doc` reads none " &
          "there; got plain `#` comment above `" & move.got & "`."
      of Shape.BlockBlank:
        "Doc above value opening `block` takes blank line above it; got no blank line above " &
          "doc of `" & move.got & "`."
      of Shape.BlockTwice:
        "Doc of value opening `block` stands above its declaration, as one doc; got comment " &
          "above `" & move.got & "` and other doc of it, which hand joins."
      of Shape.BlockBelow:
        "Value opening `block` keeps `block:` on its `=` line, so body takes one indent; got " &
          "`block` below `=` of `" & move.got & "`, whose body hand dedents."
      of Shape.Signature:
        "Doc of routine stands on line after its signature; got it on signature line of `" &
          move.got & "`."
      of Shape.Blank:
        "Doc of routine stands on line right after its signature; got blank line above it in `" &
          move.got & "`."
      of Shape.Body:
        "Doc of routine stands at indent of its body; got indent `" & $move.indent & "` in `" &
          move.got & "`."
      of Shape.MarkUnread:
        "Doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
          "of `" & move.got & "`."
      of Shape.CallHash:
        "Doc opening body of call takes `#` and two spaces, since `nim doc` reads it as doc of " &
            "no call; got `##` below `" & move.got & "`."
      of Shape.SectionHash:
        "Doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
            "there; got `##` on `" & move.got & "`."
      of Shape.SectionMark:
        "Doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
            "there; got plain `#` comment on `" & move.got & "`."
      of Shape.SectionOutline:
        "Doc of section over lines stands above its keyword, after `#` and two spaces; got it " &
            "on keyword line of `" & move.got & "`."
      of Shape.SectionAbove:
        "One-line doc of section stands on its keyword line where it fits, after `#` and two " &
            "spaces; got it above `" & move.got & "`."
      of Shape.SectionHashAbove:
        "Doc above keyword of section takes `#` and two spaces, since `nim doc` reads none " &
            "there; got `##` above `" & move.got & "`."
      of Shape.SectionMarkAbove:
        "Doc above keyword of section takes `#` and two spaces, since `nim doc` reads none " &
            "there; got plain `#` comment above `" & move.got & "`."
      of Shape.SectionBelow:
        "Doc of section stands on its keyword line, or above it where that line is too long; " &
            "got it below `" & move.got & "`."
    result.add initReport(
      path,
      move.line + 1,
      Rule.PositionDoc,
      message,
      help = "move the doc to the place that the message names",
    )


func fixDocs*(path, source: string): Fix =
  ## Move each doc check reports, last first, but those left for hand.
  ##   Move none whose lines one moved before holds.
  ##   Each new line traces to line it came from.
  var
    moves: seq[MoveDoc]
    lines = source.split('\n')
    origin = toSeq(1 .. lines.len)
  for move in source.movesDoc:
    if move.lines.len == 0: continue
    if moves.len > 0 and move.first <= moves[^1].last: continue
    moves.add move
  for move in moves.reversed:
    let traced = move.origins.mapIt(if it < 0: 0 else: origin[it])
    lines = lines[0 ..< move.first] & move.lines & lines[move.last + 1 .. ^1]
    origin = origin[0 ..< move.first] & traced & origin[move.last + 1 .. ^1]
  result.source = lines.join("\n")
  for move in moves: result.fixed.add initReport(path, move.line + 1, Rule.PositionDoc)
  if moves.len > 0: result.origin = origin


func typeWhole(text: string): string =
  ## Read type Nim gives whole number; empty where suffix gives it, or no 64 bits hold it.
  ##   Type is `int` inside range of `int32`, and `int64` past it.
  ##   Digits of base other than ten spell bits, so `0xFFFF_FFFF_FFFF_FFFF` is -1.
  ##   Suffix is letter that base does not take, as `5i8`; `f` is digit of base 16.
  let
    digits = text.strip(chars = {'-'}).replace("_", "").toLowerAscii
    radix =
      if digits.startsWith("0x"): 16'u64
      elif digits.startsWith("0o"): 8'u64
      elif digits.startsWith("0b"): 2'u64
      else: 10'u64
  var bits = 0'u64
  for c in digits[(if radix == 10: 0 else: 2)..^1]:
    let digit = uint64(if c in {'0'..'9'}: ord(c) - ord('0') else: ord(c) - ord('a') + 10)
    if digit >= radix or bits > (uint64.high - digit) div radix: return ""
    bits = bits * radix + digit
  let value = cast[int64](if text.startsWith("-"): 0'u64 - bits else: bits)
  if value in int64(int32.low)..int64(int32.high): "int" else: "int64"


func typeLiteral(tokens: openArray[Token]; a, b: int; source: string): string =
  ## Read type literal default of tokens `a` to `b` gives exactly; empty where none, or not one.
  if a != b: return
  let
    t = tokens[a]
    text = t.spelling(source)
  case t.kind
  of KindToken.Number:
    if '\'' in text: return
    let
      digits = text.strip(chars = {'-'})
      is_based = digits.len > 1 and digits[0] == '0' and digits[1] in {'x', 'X', 'o', 'O', 'b', 'B'}
    if is_based or not text.anyIt(it in {'.', 'e', 'E'}): text.typeWhole
    elif text.allIt(it in {'0'..'9', '_', '.', 'e', 'E', '+', '-'}): "float"
    else: ""  # Suffix gives type, as in `1.5f32`.
  of KindToken.Text:
    if a > 0 and tokens[a - 1].after == t.first and tokens[a - 1].kind == KindToken.Word: ""
    else: "string"
  of KindToken.Character: "char"
  of KindToken.Word:
    if text in ["true", "false"]: "bool" else: ""
  else: ""


func defaults(source: string): seq[Default] =
  ## Find each parameter whose literal default gives exactly type it states.
  let
    tokens = source.tokens
    partners = tokens.partners
  for o, t in tokens:
    let keyword = tokens.signature(partners, o, source)
    if keyword.isNone or partners[o] < o: continue
    if tokens[keyword.get].spelling(source) notin ROUTINES_DEFAULTED: continue

    # Split parameters at separators outside nested brackets.
    var k = o + 1
    while k < partners[o]:
      let first = k
      var (colon, equals) = (-1, -1)
      while k < partners[o] and tokens[k].kind notin {KindToken.Comma, KindToken.Semicolon}:
        let text = tokens[k].spelling(source)
        if text == ":" and colon < 0: colon = k
        elif text == "=" and equals < 0: equals = k
        if tokens[k].kind == KindToken.Open and partners[k] > k: k = partners[k]
        inc k
      let last = k - 1
      inc k
      if colon <= first or equals < colon + 2 or equals >= last: continue
      if (first .. last).toSeq.anyIt(tokens[it].kind == KindToken.Comment): continue
      let
        declared = source[tokens[colon + 1].first ..< tokens[equals - 1].after]
        value = source[tokens[equals + 1].first ..< tokens[last].after]
        literal = typeLiteral(tokens, equals + 1, last, source)
        callee = tokens[equals + 1].spelling(source)
        argument =
          if equals + 2 <= last and tokens[equals + 2].spelling(source) == "(" and
              partners[equals + 2] == last:
            source[tokens[equals + 3].first ..< tokens[last - 1].after]
          else: ""
        is_exact = (literal.len > 0 and declared == literal) or
          (callee == "default" and argument.len > 0 and declared == argument) or
          (callee == "none" and argument.len > 0 and declared == "Option[" & argument & "]")
      if not is_exact or value.len == 0: continue
      result.add Default(
        line: tokens[colon].line,
        start: tokens[first].first,
        first: tokens[colon - 1].after,
        after: tokens[equals].first,
        got: source[tokens[first].first ..< tokens[last].after],
      )


func checkDefaults*(path, source: string): seq[Report] =
  ## Report parameter stating type its literal default gives exactly (X.12).
  ##   Named by its suite and `fixes.nim` alone until static pass calls it (`fixes.nim`).
  for d in source.defaults:
    let (column, span) = source.placedIn(d.first, d.after)
    result.add initReport(
      path,
      d.line + 1,
      Rule.DefaultLiteral,
      "Parameter states its type only where default does not fix it; got `" & d.got & "`.",
      expected = some(d.got[0 ..< d.first - d.start] & " " & d.got[d.after - d.start .. ^1]),
      help = "drop the type of the parameter, since its default fixes it",
      column = column,
      span = span,
    )


func fixDefaults*(path, source: string): Fix =
  ## Drop type of each parameter check reports, last first, so earlier offsets hold.
  let found = source.defaults
  result.source = source
  for d in found.reversed:
    result.source = result.source[0 ..< d.first] & " " & result.source[d.after .. ^1]
  for d in found: result.fixed.add initReport(path, d.line + 1, Rule.DefaultLiteral)
