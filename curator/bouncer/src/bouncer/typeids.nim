## Read, write and make TypeID of specification 0.3.0: prefix of type, then UUID in base32.
##
##   |------------------------|---------------------|---------------------------------------------|
##   | Code                   | TypeID 0.3.0        | Section                                     |
##   |------------------------|---------------------|---------------------------------------------|
##   | `TypeId[T]`            | typeid              | Specification                               |
##   | `{.typeid.}`, `prefix` | type prefix         | Type Prefix                                 |
##   | `SEPARATOR`            | separator `_`       | Separator                                   |
##   | `uuid`                 | UUID suffix         | UUID Suffix                                 |
##   | `ALPHABET`             | base32 alphabet     | Base32 Encoding: table of value and symbol  |
##   | `Flaw`                 | each rule of text   | Type Prefix, Separator, UUID Suffix         |
##   |------------------------|---------------------|---------------------------------------------|
##
##   Type declares its prefix beside its name, as `type User* {.typeid: "user".} = object` does.
##     So `TypeId[User]` is keyed by type itself, as ruling of #1454D5 asks.
##     Name of type resolves as each name of Nim does, so two types of one name take module.
##       I.e. `TypeId[users.User]` and `TypeId[admins.User]` are two types.
##     Two modules whose types hold IDs of each other import each other with `{.cyclic.}`.
##     Identifier of one type where other is asked fails build, and prefix takes no byte.
##     Cost: prefix read from text at run time has no type; `flaw` names it, and caller picks type.
##   Each call takes declaring type (`initTypeId(User)`); `TypeId[User]` fails at caller (IV.1).
##     Cost: each of four calls keeps second overload that only refuses, with `User` as example.
##     Cost: pragma `typeid` and type `TypeId` differ only in case of first letter, which Nim reads.
##   Bare constructor `TypeId[User]()` gives nil ID, case `nil` of `valid.yml` (#1473D2).
##     Cost: careless call makes nil ID; Nim runs field default at build time, so none is new.
##   Each build error is one error of Nim, at line of caller, as ruling of #1454D6 asks.
##     It says what is wrong, then how to fix it.
##     Prefix that breaks section Type Prefix fails at its own text (`typeid` macro).
##     Type that declares no prefix fails at its name, once first routine reads its prefix.
##       Cost: compiler prints line of each instantiation above that error, and no library cuts it.
##     Type built into Nim has no declaration to mark, so error stands in bouncer (`refuseMissing`).
##     Error of prefix stands in body of type, as `typeof` of block (`typeid` macro).
##       Cost: odd form, since macro of pragma of type returns definition of type alone.
##   Two types that declare one prefix fail build at second, naming first (`typeid` macro, #1521D1).
##     Macro keeps each prefix with type that declared it, in table at build time.
##     Cost: it holds within one program alone; two programs that share prefix can write one file.
##     Cost: each instance of generic type shares its prefix, as `Box[int]` and `Box[string]` do.
##     Second read of one name at one place passes, since Nim reads body of generic again for
##         each instance.
##       Name counts too, since macro can give each type it declares one place, its call.
##       Cost: type that one template declares in two blocks keeps name and place, so both pass.
##     Cost: `compiles` keeps prefix that its probe declared, so later type of it fails build.
##   Rules of text read prefix as text (`toText`, `reading`), so suite drives them over any prefix.
##   Text is read once (`reading`), and first rule it breaks is named, in order of `Flaw`.
##     Characters of suffix are read before its length, as each case of `invalid.yml` names cause.
##   Suffix holds 128 bits of any version and variant, as section Compatibility with UUID allows.
##     Maker writes UUIDv7 alone (`initTypeId`), as that section asks.
##   Prefix of 1 or 2 letters passes, as specification allows; its advice of 3 or more binds caller.
##   Base32 shifts 5 bits at time through two halves of 64 bits (`halves` of `uuids.nim`).
##     Cost: 26 steps for each identifier, unmeasured; no caller makes identifiers on hot path.

{.experimental: "strictFuncs".}

import std/[macros, options, strutils, tables]
import ./uuids {.all.}


type  #  Define typed identifier, each rule its text can break, and what reader reads.
  TypeId*[T] = object  ## Define identifier of type `T`, whose prefix `T` declares.
    uuid*: Uuid

  Flaw* {.pure.} = enum  ## Define each rule of TypeID that text can break, in order reader reads.
    Separator  ## Mark separator where prefix is empty (section Separator).
    PrefixLength  ## Mark prefix of over 63 characters (section Type Prefix).
    PrefixCharacter  ## Mark character of prefix outside `[a-z_]`.
    PrefixEdge  ## Mark prefix opening or closing with `_`.
    SuffixCharacter  ## Mark character of suffix outside alphabet (section Base32 Encoding).
    SuffixLength  ## Mark suffix of other than 26 characters (section UUID Suffix).
    SuffixOverflow  ## Mark first character of suffix above `7`, so over 128 bits.
    PrefixOther  ## Mark valid prefix of other type than one asked.

  Reading = object  ## Define what reader reads from text: prefix, then identifier or first flaw.
    prefix: string
    uuid: Option[Uuid]
    flaw: Option[Flaw]

  Declaration = object  ## Define type that declared prefix: its name, then its place in source.
    name: string
    place: string

const  #  Spell text of TypeID (sections Type Prefix, Separator and Base32 Encoding).
  SEPARATOR = '_'  ## Separate prefix from suffix; stands only where prefix is not empty.
  ALPHABET = "0123456789abcdefghjkmnpqrstvwxyz"  ## Spell each 5 bits, value 0 first.
  LENGTH_SUFFIX = 26  ## Count characters of suffix: 130 bits, 5 to each.
  LENGTH_PREFIX_MAX = 63  ## Bound characters of prefix.
  CHARACTERS_PREFIX = {'a'..'z', SEPARATOR}  ## List characters prefix may hold.
  CHARACTERS_OUTSIDE_ASCII = {'\x80'..'\xFF'}  ## List bytes of UTF-8 that no prefix spells.
  CHARACTER_FIRST_MAX = '7'  ## Bound first character of suffix, so its 130 bits hold 128.
  BITS_DIGIT = 5  ## Count bits each character of suffix holds.
  MASK_DIGIT = (1'u64 shl BITS_DIGIT) - 1  ## Keep 5 low bits of half.
  MARK_TEMPLATE = "`gensym"  ## Open mark that Nim adds to name of template; digits close it.

  #  Construct set of characters of alphabet, which suffix holds alone.
  CHARACTERS_SUFFIX = block:
    var characters: set[char]
    for c in ALPHABET: characters.incl c
    characters

  #  Construct LUT of 5 bits each character of alphabet holds; none for other character.
  LUT_DIGIT_BY_CHARACTER = block:
    var lut: array[char, Option[uint64]]
    for i, c in ALPHABET: lut[c] = some(uint64(i))
    lut

var LUT_DECLARATION_BY_PREFIX {.compileTime.}: Table[string, Declaration]
  ## Hold type that declared each prefix in this build; mutable, since each `typeid` adds one.



#[ Prefix ]#

template prefixDeclared(text: static string) {.pragma.}
  ## Mark type with prefix that passed section Type Prefix; `typeid` macro alone writes it.


func flawPrefix(prefix: string): Option[Flaw] =
  ## Find first rule of section Type Prefix that prefix breaks; none for valid prefix.
  ##   Valid prefix matches `^([a-z]([a-z_]{0,61}[a-z])?)?$`, as section gives it.
  if prefix.len > LENGTH_PREFIX_MAX: some(Flaw.PrefixLength)
  elif not prefix.allCharsInSet(CHARACTERS_PREFIX): some(Flaw.PrefixCharacter)
  elif prefix.len > 0 and (prefix[0] == SEPARATOR or prefix[^1] == SEPARATOR):
    some(Flaw.PrefixEdge)
  else: none(Flaw)


func toPrefix(name: string): string =
  ## Spell name as prefix in snake case, as #1454D9 rules: lowercase, `_` where word ends.
  ##   Capital after small letter opens word, so `UserAccount` reads `user_account`.
  ##   Capital before small letter opens word after capital too, so `HTTPServer` reads
  ##       `http_server`.
  ##   Each other character closes word, so `user-account` reads `user_account` too.
  ##   No `_` follows `_`, and none opens or closes prefix.
  ##   Empty where name holds character outside ASCII, since no prefix spells it.
  for i, c in name:
    if c in CHARACTERS_OUTSIDE_ASCII: return ""
    if c in {'a'..'z'}:
      result.add c
      continue
    if c notin {'A'..'Z'}:
      if result.len > 0 and result[^1] != SEPARATOR: result.add SEPARATOR
      continue

    # Open word at capital that follows small letter, or that ends acronym before small letter.
    let
      is_after_small = i > 0 and name[i-1] in {'a'..'z'}
      is_acronym_end =
        i > 0 and name[i-1] in {'A'..'Z'} and i + 1 < name.len and name[i+1] in {'a'..'z'}
    if (is_after_small or is_acronym_end) and result.len > 0 and result[^1] != SEPARATOR:
      result.add SEPARATOR
    result.add c.toLowerAscii
  result.removeSuffix(SEPARATOR)


func explain(prefix: string, flaw: Flaw): string =
  ## Tell what in prefix breaks rule `flaw` names, then how to fix it, as error of build says.
  ##   Fix names valid prefix where `toPrefix` gives one.
  let
    mended = prefix.toPrefix
    fix =
      if mended.len > 0 and mended.flawPrefix.isNone:
        " Write `{.typeid: \"" & mended & "\".}` instead."
      elif flaw == Flaw.PrefixLength:
        " Write a prefix of " & $LENGTH_PREFIX_MAX & " characters or fewer."
      elif prefix.contains(CHARACTERS_OUTSIDE_ASCII):
        " Write each letter that is not ASCII in the letters a to z."
      else: ""
  case flaw
  of Flaw.PrefixLength:
    "it has `" & $prefix.len & "` characters, but a prefix has at most " & $LENGTH_PREFIX_MAX &
      "." & fix
  of Flaw.PrefixEdge:
    "it " & (if prefix[0] == SEPARATOR: "starts" else: "ends") &
      " with `_`, but a prefix cannot start or end with `_`." & fix
  else:
    let
      c = prefix[prefix.find({char.low..char.high} - CHARACTERS_PREFIX)]
      shown =
        if c in {' '..'~'}: "`" & c & "`"
        elif c in CHARACTERS_OUTSIDE_ASCII: "a character that is not ASCII"
        else: "the control character `\\x" & ord(c).toHex(2) & "`"
    "it holds " & shown & ", but a prefix holds only the lowercase letters a to z and `_`." & fix


func toNameWritten(name: string): string =
  ## Cut each mark that template adds to name (`gensym`), as `Box[C]` of `Box[C`gensym0]`.
  ##   Mark is backtick, `gensym` and digits, so rest of name stays, as bracket after mark does.
  var i = 0
  while i < name.len:
    if name.continuesWith(MARK_TEMPLATE, i):
      i += MARK_TEMPLATE.len
      while i < name.len and name[i] in Digits: inc i
    else:
      result.add name[i]
      inc i


func toDeclaration(definition: NimNode): Declaration =
  ## Read name of type and its place in source, as `User` and `users.nim(3, 6)`.
  ##   Name stands under pragma and export marker where they stand.
  ##   Place is place of name, column counted from 1, as error of Nim counts it.
  ##     Name that template or macro makes takes place of `=` or call, so pragma gives place there.
  ##   Name is name as written, without backticks or mark that template adds (`gensym`).
  var name = definition[0]
  let pragma = if name.kind == nnkPragmaExpr: some(name[1]) else: none(NimNode)
  if name.kind == nnkPragmaExpr: name = name[0]
  if name.kind == nnkPostfix: name = name[1]
  var text_name = ""
  if name.kind == nnkAccQuoted:
    for part in name: text_name.add $part
  else: text_name = $name
  let
    is_made = name.kind == nnkSym or text_name.toNameWritten != text_name
    info = if is_made and pragma.isSome: pragma.get.lineInfoObj else: name.lineInfoObj
  Declaration(
    name: text_name.toNameWritten,
    place: info.filename & "(" & $info.line & ", " & $(info.column + 1) & ")"
  )


proc emitRefusal(message: string, at: NimNode): NimNode =
  ## Build error pragma of Nim that stands at line and column of node `at`.
  ##   Proc, since `copyLineInfo` writes node, which `strictFuncs` refuses in func.
  result = nnkPragma.newTree(newColonExpr(ident"error", newLit(message)))
  result.copyLineInfo(at)
  result[0].copyLineInfo(at)


macro typeid*(text: string, definition: untyped): untyped =
  ## Declare prefix of type, as `type User* {.typeid: "user".} = object` does.
  ##   Build fails at text where it breaks section Type Prefix, and error tells how to fix it.
  ##   Text is literal, constant of string, or expression Nim folds to literal; other fails build.
  ##   Prefix that other type declared fails build too, and error names that type and its place.
  let
    is_literal = text.kind in {nnkStrLit..nnkTripleStrLit}
    is_constant = text.kind == nnkSym and text.symKind == nskConst
    value =
      if is_literal: text.strVal
      elif is_constant: text.getImpl[2].strVal
      else: ""
  result = definition

  # Refuse text that is no literal or constant, text that breaks its section, then prefix of other.
  let reason =
    if not (is_literal or is_constant):
      "TypeID prefix must be a string literal or a constant, as `{.typeid: \"user\".}`."
    elif value.flawPrefix.isSome:
      "TypeID prefix `" & value & "` is not valid: " & value.explain(value.flawPrefix.get)
    elif value in LUT_DECLARATION_BY_PREFIX and
        LUT_DECLARATION_BY_PREFIX[value] != definition.toDeclaration:
      let first = LUT_DECLARATION_BY_PREFIX[value]
      "TypeID prefix `" & value & "` belongs to type `" & first.name & "` at `" & first.place &
        "` already, so a reader cannot tell the IDs of the two types apart. Declare " &
        "another prefix for type `" & definition.toDeclaration.name & "`."
    else: ""
  if reason.len > 0:
    let refused = nnkStmtListExpr.newTree(emitRefusal(reason, at = text), newLit(0))
    result[2] = newCall(ident"typeof", nnkBlockExpr.newTree(newEmptyNode(), refused))
    return

  # Keep type that declared prefix, then mark type with prefix that passed.
  LUT_DECLARATION_BY_PREFIX[value] = definition.toDeclaration
  let mark = newColonExpr(bindSym"prefixDeclared", newLit(value))
  if result[0].kind == nnkPragmaExpr: result[0][1].add mark
  else: result[0] = nnkPragmaExpr.newTree(result[0], nnkPragma.newTree(mark))


macro refuseMissing(T: typedesc): untyped =
  ## Fail build at name of type that declares no prefix, and tell how to declare one.
  ##   Type built into Nim has no declaration to mark, so error names type to pass instead.
  ##     Cost: that error stands in bouncer, below line of each instantiation, caller's first.
  ##   Generic type takes mark after its parameters, as `Box[T] {.typeid: "box".}`.
  let
    instance = T.getTypeInst[1]
    name = instance.repr.toNameWritten
    head = if instance.kind == nnkBracketExpr: instance[0] else: instance
  if head.kind != nnkSym or head.getImpl.kind != nnkTypeDef:
    return emitRefusal(
      "type `" & name & "` is built into Nim, so it declares no TypeID prefix and can declare " &
        "none. Pass a type that declares one, as `User` of `type User {.typeid: \"user\".} = " &
        "object`.",
      T
    )

  # Point at name of declared type, and tell how to mark it.
  let
    declaration = head.getImpl
    head_name = head.repr.toNameWritten
    marker = if head.isExported: "*" else: ""
  emitRefusal(
    "type `" & name & "` declares no TypeID prefix, so no routine can write or read its IDs. " &
      "Declare one after its name, as: `" & head_name & marker & declaration[1].repr &
      " {.typeid: \"" & head_name.toPrefix & "\".}`",
    declaration[0]
  )


func prefix*[T](t: typedesc[T]): string =
  ## Read prefix that type `T` declares, as `User.prefix`; build fails where it declares none.
  ##   Build fails too where prefix breaks section Type Prefix, so each routine that reads it fails.
  ##     Macro `typeid` checked text already, so this guards only fault of build itself.
  ##     Trap: some builds wrote name of type as prefix, cause unknown (PROVENANCE.md, Open
  ##         questions).
  when not T.hasCustomPragma(prefixDeclared): refuseMissing(T)
  else:
    const prefix_declared = T.getCustomPragmaVal(prefixDeclared).text
    static:
      doAssert prefix_declared.flawPrefix.isNone,
        "TypeID prefix `" & prefix_declared & "` of type `" & ($T).toNameWritten & "` breaks " &
          "section Type Prefix, though macro `typeid` checked it. Build again with clean cache, " &
          "and report it on #1454."
    prefix_declared


func prefix*[T](t: typedesc[TypeId[T]]): string {.error:
  "Pass the type that declares the prefix, as `User.prefix`, and not `TypeId[User]`, the " &
    "type of its IDs."
.}
  ## Refuse type of IDs in place of type that declares prefix.



#[ Suffix ]#

func toSuffix(uuid: Uuid): string =
  ## Write 128 bits as 26 characters, two zero bits first, 5 bits each (section Base32 Encoding).
  var (high, low) = uuid.halves
  result = newString(LENGTH_SUFFIX)
  for i in countdown(LENGTH_SUFFIX - 1, 0):
    result[i] = ALPHABET[int(low and MASK_DIGIT)]
    low = low shr BITS_DIGIT or high shl (BITS_HALF - BITS_DIGIT)
    high = high shr BITS_DIGIT


func reading(text: string): Reading =
  ## Read prefix, then identifier or first flaw, parting text at its last `_` (section Separator).
  let
    separator = text.rfind(SEPARATOR)
    suffix = text[separator+1..^1]
  result.prefix = text[0..<max(separator, 0)]

  # Refuse separator of empty prefix, then hold prefix to its section.
  result.flaw =
    if separator == 0: some(Flaw.Separator)
    else: result.prefix.flawPrefix
  if result.flaw.isSome: return

  # Hold suffix to alphabet, then to 26 characters, then to 128 bits.
  result.flaw =
    if not suffix.allCharsInSet(CHARACTERS_SUFFIX): some(Flaw.SuffixCharacter)
    elif suffix.len != LENGTH_SUFFIX: some(Flaw.SuffixLength)
    elif suffix[0] > CHARACTER_FIRST_MAX: some(Flaw.SuffixOverflow)
    else: none(Flaw)
  if result.flaw.isSome: return

  # Shift 5 bits of each character into two halves; two zero bits of padding fall out of high.
  var high, low: uint64
  for c in suffix:
    high = high shl BITS_DIGIT or low shr (BITS_HALF - BITS_DIGIT)
    low = low shl BITS_DIGIT or LUT_DIGIT_BY_CHARACTER[c].get
  result.uuid = some(toUuid(high, low))



#[ Text ]#

func toText(uuid: Uuid, prefix: string): string =
  ## Write TypeID as text: prefix, separator, then suffix; suffix alone where prefix is empty.
  if prefix.len == 0: uuid.toSuffix
  else: prefix & SEPARATOR & uuid.toSuffix


func flaw*(text: string): Option[Flaw] =
  ## Find first rule of TypeID that text breaks, in order of `Flaw`; none for TypeID.
  text.reading.flaw


func flaw*[T](text: string, t: typedesc[T]): Option[Flaw] =
  ## Find first rule text breaks as TypeID of type `T`: rule of specification, then prefix.
  let reading = text.reading
  if reading.flaw.isSome: reading.flaw
  elif reading.prefix != T.prefix: some(Flaw.PrefixOther)
  else: none(Flaw)


func flaw*[T](text: string, t: typedesc[TypeId[T]]): Option[Flaw] {.error:
  "Pass the type that declares the prefix, as `text.flaw(User)`, and not `TypeId[User]`, the " &
    "type of its IDs."
.}
  ## Refuse type of IDs in place of type that declares prefix.


func toTypeId*[T](text: string, t: typedesc[T]): Option[TypeId[T]] =
  ## Read TypeID of type `T` from text, as `text.toTypeId(User)`; none where text breaks rule.
  ##   Rule is one that `flaw` names.
  let reading = text.reading
  if reading.uuid.isNone or reading.prefix != T.prefix: none(TypeId[T])
  else: some(TypeId[T](uuid: reading.uuid.get))


func toTypeId*[T](text: string, t: typedesc[TypeId[T]]): Option[TypeId[T]] {.error:
  "Pass the type that declares the prefix, as `text.toTypeId(User)`, and not `TypeId[User]`, " &
    "the type of its IDs."
.}
  ## Refuse type of IDs in place of type that declares prefix.


func `$`*[T](id: TypeId[T]): string =
  ## Write TypeID as text: prefix of its type, separator, then suffix (section Separator).
  ##   Prefix resolves at build time, and build fails where it breaks its section (`prefix`).
  const text_prefix = T.prefix
  id.uuid.toText(text_prefix)


proc initTypeId*[T](t: typedesc[T]): TypeId[T] {.raises: [OSError].} =
  ## Make TypeID of type `T` over new UUIDv7, as `initTypeId(User)` does.
  ##   Section Compatibility with UUID asks for UUIDv7.
  ##   Raises `OSError` where random source of system fails (`initUuidV7`).
  static: discard T.prefix  # Refuse type that declares no prefix, at build time.
  TypeId[T](uuid: initUuidV7())


proc initTypeId*[T](t: typedesc[TypeId[T]]): TypeId[T] {.error:
  "Pass the type that declares the prefix, as `initTypeId(User)`, and not `TypeId[User]`, the " &
    "type of its IDs."
.}
  ## Refuse type of IDs in place of type that declares prefix.
