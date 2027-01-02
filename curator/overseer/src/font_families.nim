## Enforce font faces presentation target ships (Article X.8), over sources declaring them.
##   X.8 names three families by role and forbids naming one viewer may lack.
##     Script no Noto font draws takes family of its own, which `FAMILIES_SCRIPT` lists.
##   Nothing held it before this: every target had drifted.
##     One drifted to Google Fonts, and three to system stacks.
##     Drift was found by reading rather than by check.
##   Rule that holds by reading is rule that holds until nobody reads.
##
##   Four rules, and what each rests on:
##     Host. Page linking font host makes viewer fetch font face, which is opposite of shipping it.
##       Substring of known hosts, which is robust: address cannot hide from itself.
##     First family. Every stack's *first* family must be one X.8 names.
##       Fallbacks after it are unreachable once font face ships.
##         So they cost nothing and stay free.
##       X.8's "names one viewer may lack" is violation only where primary is one viewer may lack.
##       Rule is crisp where allow-list of every acceptable fallback would be list nobody maintains.
##       Cost: family of script passes wherever it leads, since source never tells what its text is.
##         X.8 lets it lead text of that script alone, and reading holds that.
##     Heading. Selector whose *subject* is `h1`..`h6` must set serif family, one `var()` deep.
##       Heading in script no Noto font draws sets family of that script.
##       Stacks live in custom properties here, so resolver substitutes property's own value once.
##       Subject rather than whole selector, since `.plate h3 .tag` styles label inside heading
##           rather than heading.
##       Reading whole selector accused two real pages of setting headings in mono.
##         What they set was uppercase tag beside one.
##     Ligature. Source naming Commit Mono must enable `calt`.
##       Its ligatures are functional (`!=` reads `≠`), and live in that feature alone.
##
##   Weaker half, stated rather than implied: heading rule reads selector text and one level of
##       `var()`.
##     So heading styled through class alone, or property defined twice, is not seen.
##     It catches page that sets headings in sans outright, which is drift that happened.
##     It is not proof every heading renders serif.
##   Desktop atlas is exempt from ligature rule by X.8 itself.
##     Dear ImGui does no text shaping, so `calt` never runs there.
##     Exemption belongs in rule rather than in this file.
##     Nothing here reads desktop source, which declares no CSS.
##
##   Cost: source is scanned only where it declares `font-family` or `font` shorthand.
##     So registry of kinds is not consulted.
##     Page emitted from Nim is read exactly as `.html` is, which is what `design/page.nim` needed.
##   Cost: checker's own sources name these families as data and would report themselves.
##     So they are exempt -- same exemption `checkExportsDead` needs and for same reason.
##   Nim literals that `&` carries across line end are joined before declarations are read.
##     So stack whose first family opens next literal is read whole (#412).
##     Joined text lands on first line, and each line it consumed is left empty.
##       So every line keeps its number.
##     Cost: finding inside joined chain names line where chain opens.
##       That line may stand above line holding declaration.
##   Cost: declarations are read, expressions are not.
##     Stack built from variable rather than literal is skipped rather than reported through its
##         operators.
##     So it is unseen.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils]
import ./findings


type FamilyScript* = object  ## Define family that draws script no Noto font draws.
  name*: string  ## Name family, which each face of it opens with, as `Zbalermorna Crisa`.
  codepoints*: Slice[int]  ## Bound codepoints script stands at, which no Noto font of store maps.


const  #  Name families that X.8 admits, and marks that show family in page.
  SERIF* = "Noto Serif"  ## Name family X.8 gives headings and titles.
  SANS* = "Noto Sans"  ## Name family X.8 gives body and interface text.
  MONO* = "Commit Mono"  ## Name family X.8 gives code, data and figures.
  FAMILIES = [SERIF, SANS, MONO]
    ## List every family X.8 gives role, in role order.
    ##   Match is by prefix.
    ##     So target's own `@font-face` alias -- `Noto Sans UI`, `Noto Sans Math` -- is same family
    ##         named for its subset.
    ##     Such alias is not second family smuggled in.
  FAMILIES_SCRIPT* = [
    # Script for Lojban, whose letters stand in private area of Unicode (#2342D1).
    FamilyScript(name: "Zbalermorna", codepoints: 0xED80..0xEDBF),
  ]
    ## List family of each script no Noto font draws (Article X.8), matched by prefix as well.
    ##   So page can offer several fonts of one script under one row.
    ##   Suite holds each row to store: no Noto font there maps any of its codepoints.
    ##     Cost: Noto font that store lacks is unseen, so curator who adds row looks for one.
  HOSTS* = [
    "fonts.googleapis.com",
    "fonts.gstatic.com",
    "use.typekit.net",
    "fonts.bunny.net",
    "cdnjs.cloudflare.com/ajax/libs/font",
  ]
    ## List font hosts page must not link.
    ##   Build fetching font face and embedding it is not here.
    ##     That is build's own business, and viewer never reaches it (as with `assets`).
  LIGATURES* = ["font-variant-ligatures", "font-feature-settings"]
    ## List properties that can enable `calt`; either satisfies ligature rule.
  MARK = "font-family"  ## Name declaration naming family list outright.
  SHORTHAND = "font"
    ## Name declaration naming family list last, after size and line height.
    ##   Module `design/page.nim` writes every stack this way, and check reading `font-family`
    ##   alone passed it.
  SHAPES = [
    "normal", "italic", "oblique", "bold", "bolder", "lighter", "small-caps", "caption",
    "icon", "menu", "message-box", "small-caption", "status-bar",
  ]
    ## List shorthand tokens standing before family list.
    ##   Token carrying digit is size or weight, and is dropped by same rule.
  DEFERS* = ["inherit", "initial", "unset", "revert"]
    ## List values naming no family at all.
    ##   Each defers to what cascade already settled, which this check has read where it was set.
    ##   Reporting them would be reporting twice.
  CLOSERS_LITERAL = ["\"\"\" &", "\" &"]
    ## List each line end that closes Nim string literal and continues it with `&`.
    ##   Triple quote comes first, since it also ends in single one.
  OPENERS_LITERAL = ["&\"\"\"", "fmt\"\"\"", "\"\"\"", "&\"", "fmt\"", "\""]
    ## List each line start that opens literal continuing previous one.
    ##   Longer forms come first, since each shorter one is prefix of one before it.
  GENERICS = [
    "serif", "sans-serif", "monospace", "cursive", "fantasy", "system-ui",
    "ui-serif", "ui-sans-serif", "ui-monospace", "ui-rounded",
  ]
    ## List CSS keywords naming no family.
    ##   First-family rule rejects these too: keyword resolves to whatever viewer has.
    ##     That is precisely what X.8 forbids.


func isFamilyScript(name: string): bool = FAMILIES_SCRIPT.anyIt(name.startsWith(it.name))
  ## Decide whether family name is one of script no Noto font draws, by prefix.


func isFamily*(name: string): bool =
  ## Decide whether family name is one X.8 admits, by prefix so subset aliases pass.
  for family in FAMILIES:
    if name.startsWith(family): return true
  name.isFamilyScript


func familiesShorthand*(value: string): string =
  ## Read family list out of `font` shorthand, i.e. what stands after size and line height.
  ##   Tokens are dropped while each is shape word or carries digit; remainder is list.
  ##   Value naming no family leaves nothing, which reads as no stack rather than as bad one.
  ##   Shorthand without size is not one: CSS requires size.
  ##     So `font: cfloat` is object field in Nim source rather than declaration.
  ##     Reading it as stack reported field type as family (measured on `src/desktop/gui.nim`).
  if not value.anyIt(it.isDigit) and "var(" notin value: return ""
  var
    rest: seq[string]
    is_dropping = true
  for token in value.splitWhitespace:
    if is_dropping and (token.toLowerAscii in SHAPES or token.anyIt(it.isDigit)):
      continue
    is_dropping = false
    rest.add token
  rest.join(" ")


func literalsJoined(content: string): string =
  ## Join Nim string literals that `&` continues across line end into first line.
  ##   Each consumed line is left empty, so line numbers hold.
  var
    lines = content.splitLines
    i = 0
  while i < lines.len:
    var j = i + 1
    while j < lines.len:
      let tail = lines[i].strip(leading = false)
      var closer = ""
      for candidate in CLOSERS_LITERAL:
        if tail.endsWith(candidate):
          closer = candidate
          break
      if closer.len == 0: break
      let head = lines[j].strip(trailing = false)
      var opener = ""
      for candidate in OPENERS_LITERAL:
        if head.startsWith(candidate):
          opener = candidate
          break
      if opener.len == 0: break
      lines[i] = tail[0 ..< tail.len - closer.len] & head[opener.len .. ^1]
      lines[j] = ""
      inc j
    i = j
  lines.join("\n")


func familyFirst*(stack: string): string =
  ## Read first family of stack, unquoted and stripped; empty when stack names none.
  ##   Stack is comma-separated, and first entry is what viewer gets when font face ships.
  ##     So it is only entry this rule reads.
  let head = stack.split(',')[0].strip
  head.strip(chars = {'"', '\'', ' ', '\t'})


func declarations*(content: string, property: string): seq[(int, string)] =
  ## Read every `property: value` in source, as one-based line and value.
  ##   Value ends at `;` or line end, so declaration spanning lines is read to line end.
  ##     That is enough for first family, and never splits family name.
  let lines: seq[string] = content.splitLines
  for i, line in lines:
    var rest = line
    while true:
      let at = rest.find(property & ":")
      if at < 0: break
      var value = rest[at + property.len + 1 .. ^1]
      let stop = value.find(';')
      if stop >= 0: value = value[0 ..< stop]
      result.add (i + 1, value.strip)
      rest = rest[at + property.len + 1 .. ^1]


func valuesProperty*(content: string): seq[(string, string)] =
  ## Read every custom property `--name: value` as name and value, for one-deep resolution.
  ##   Every property on line, not first alone.
  ##     `:root { --sans: ...; --serif: ...; }` is one line carrying two.
  ##     Reading only first left second unresolved.
  ##       Second then read as family nobody names, and was reported as one.
  let lines: seq[string] = content.splitLines
  for line in lines:
    var rest = line
    while true:
      let at = rest.find("--")
      if at < 0: break
      let colon = rest.find(':', at)
      if colon < 0: break
      let name = rest[at ..< colon].strip
      var value = rest[colon + 1 .. ^1]
      let stop = value.find(';')
      if stop >= 0: value = value[0 ..< stop]
      if name.len > 2 and ' ' notin name: result.add (name, value.strip)
      rest = rest[colon + 1 .. ^1]


func resolved*(value: string, properties: openArray[(string, string)]): string =
  ## Replace `var(--name)` with that property's own value, one level deep.
  ##   One level, never recursive: stacks here are written literally in property.
  ##     Resolver that chased chains would need cycle guard for depth nothing uses.
  let at = value.find("var(")
  if at < 0: return value
  let close = value.find(')', at)
  if close < 0: return value
  let name = value[at + 4 ..< close].strip
  for (property, held) in properties:
    if property == name: return held
  value


func isHeadingSubject(compound: string): bool =
  ## Decide whether one compound selector's element is heading.
  ##   Compound is `h3`, `h3.tag`, `.tag` or `span`.
  ##   Element is what stands before first class, identifier, attribute or pseudo.
  ##   Empty element means compound names class alone.
  var stop = compound.len
  for i, c in compound:
    if c in {'.', '#', '[', ':'}:
      stop = i
      break
  let element = compound[0 ..< stop].strip
  if element.len != 2 or element[0] != 'h': return false
  element[1] in {'1' .. '6'}


func isHeading*(selector: string): bool =
  ## Decide whether selector styles heading itself, rather than something inside one.
  ##   Subject of selector is its last compound: `.plate h3 .tag` styles `.tag`, and heading
  ##       is only its ancestor.
  ##   Reading whole selector instead reported label inside heading as heading taking wrong family.
  ##     It did so twice, on real pages, which is what found this.
  ##   Combinator before subject is dropped: `article > h2` styles `h2`.
  # Selector text runs up to declaration's own brace, so brace is cut before compounds are read.
  #   Left in, it is last token, and reads as subject that is no element at all.
  let text = selector.split('{')[0]
  for part in text.split(','):
    var compounds: seq[string]
    for token in part.splitWhitespace:
      if token notin [">", "+", "~"]: compounds.add token
    if compounds.len == 0: continue
    var subject = compounds[^1]
    while subject.len > 0 and subject[0] in {'>', '+', '~'}: subject = subject[1 .. ^1]
    if subject.isHeadingSubject: return true
  false


func checkFontFamilies*(path, content: string): seq[Finding] =
  ## Report every way source departs from font faces X.8 names.
  ##   Source declaring neither form declares no font faces and is not page.
  ##     Whole check is skipped rather than reporting absence, since most files are not pages.
  ##   Both forms are asked for: page writing every stack as shorthand carries no `font-family` at
  ##       all.
  ##     Guard reading that alone skipped whole page.
  if MARK & ":" notin content and SHORTHAND & ":" notin content: return
  let content = (if path.endsWith(".nim"): content.literalsJoined else: content)

  let lines: seq[string] = content.splitLines
  for i, line in lines:
    for host in HOSTS:
      if host in line:
        result.add finding(
          path,
          i + 1,
          Check.HostFont,
          "Page links font host rather than shipping font face (Article X.8); got `" & host & "`.",
        )

  # Only stacks declaration names are read.
  #   Property is reached through `var()` from one of those, so it is checked where it is used.
  #   Property scanned on its own would take `--ease: cubic-bezier(0.2, ...)` for stack, which it
  #       did.
  let properties = content.valuesProperty
  var stacks: seq[(int, string)]
  for (line, value) in content.declarations(MARK): stacks.add (line, value)
  for (line, value) in content.declarations(SHORTHAND):
    let families = value.familiesShorthand
    if families.len > 0: stacks.add (line, families)

  for (line, value) in stacks:
    let
      stack = value.resolved(properties)
      first = stack.familyFirst
    if first.len == 0 or first.toLowerAscii in DEFERS: continue
    # Stack built from variable leaves operators in what reads as family. Check reads
    #   declarations, never expressions, and says so rather than reporting `&` as family.
    if first.anyIt(it in {'&', '$', '(', ')', '{', '}'}): continue
    if first in GENERICS or not first.isFamily:
      result.add finding(
        path,
        line,
        Check.StackFont,
        "Stack leads with family X.8 does not name, so viewer may lack it; got `" & first & "`.",
      )

  # Headings take serif, which is what X.8's role split says and what page drifts from first.
  #   Every other stack reads same whichever family it names.
  for (line, value) in stacks:
    if line == 0: continue
    let
      before = lines[line - 1]
      selector = before[0 ..< before.find(SHORTHAND)]
    if not selector.isHeading: continue
    let first = value.resolved(properties).familyFirst
    if first.isFamilyScript: continue  # Noto Serif cannot draw heading in that script.
    if first.len > 0 and first.toLowerAscii notin DEFERS and not first.startsWith(SERIF):
      result.add finding(
        path,
        line,
        Check.FamilyHeading,
        "Heading takes family other than `" & SERIF & "` (Article X.8); got `" & first & "`.",
      )

  # Commit Mono's ligatures are functional and live in `calt` alone.
  #   So naming font face without enabling feature ships font face half used.
  var has_mono = false
  for (_, value) in stacks:
    if MONO in value.resolved(properties): has_mono = true
  if has_mono:
    var is_enabled = false
    for property in LIGATURES:
      if property in content: is_enabled = true
    if not is_enabled:
      result.add finding(
        path,
        0,
        Check.LigaturesFont,
        "Source sets `" & MONO & "` without enabling its ligatures (Article X.8); got `" &
          LIGATURES[0] & "` absent.",
      )
