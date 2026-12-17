## Read, write and make TypeID of specification 0.3.0: prefix of type, then UUID in base32.
##
##   |-----------------|---------------------|---------------------------------------------|
##   | Code            | TypeID 0.3.0        | Section                                     |
##   |-----------------|---------------------|---------------------------------------------|
##   | `TypeId[P]`     | typeid              | Specification                               |
##   | `P`, `prefix`   | type prefix         | Type Prefix                                 |
##   | `SEPARATOR`     | separator `_`       | Separator                                   |
##   | `uuid`          | UUID suffix         | UUID Suffix                                 |
##   | `ALPHABET`      | base32 alphabet     | Base32 Encoding: table of value and symbol  |
##   | `Flaw`          | each rule of text   | Type Prefix, Separator, UUID Suffix         |
##   |-----------------|---------------------|---------------------------------------------|
##
##   Prefix is static parameter of type, as `TypeId["user"]` is.
##     So identifier of one type where other is asked fails build, and prefix takes no byte.
##     Prefix that breaks section Type Prefix fails build at first routine reading it (`prefix`).
##     Cost: prefix read from text at run time has no type; `flaw` names it, and caller picks type.
##   Text is read once (`reading`), and first rule it breaks is named, in order of `Flaw`.
##     Characters of suffix are read before its length, as each case of `invalid.yml` names cause.
##   Suffix holds 128 bits of any version and variant, as section Compatibility with UUID allows.
##     Maker writes UUIDv7 alone (`initTypeId`), as that section asks.
##   Prefix of 1 or 2 letters passes, as specification allows; its advice of 3 or more binds caller.
##   Base32 shifts 5 bits at time through two halves of 64 bits (`halves` of `uuids.nim`).
##     Cost: 26 steps for each identifier, unmeasured; no caller makes identifiers on hot path.

{.experimental: "strictFuncs".}

import std/[options, strutils]
import ./uuids {.all.}


type  #  Define typed identifier, each rule its text can break, and what reader reads.
  TypeId*[P: static string] = object  ## Define identifier of type whose prefix is `P`.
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

const  #  Spell text of TypeID (sections Type Prefix, Separator and Base32 Encoding).
  SEPARATOR = '_'  ## Separate prefix from suffix; stands only where prefix is not empty.
  ALPHABET = "0123456789abcdefghjkmnpqrstvwxyz"  ## Spell each 5 bits, value 0 first.
  LENGTH_SUFFIX = 26  ## Count characters of suffix: 130 bits, 5 to each.
  LENGTH_PREFIX_MAX = 63  ## Bound characters of prefix.
  CHARACTERS_PREFIX = {'a'..'z', SEPARATOR}  ## List characters prefix may hold.
  CHARACTER_FIRST_MAX = '7'  ## Bound first character of suffix, so its 130 bits hold 128.
  BITS_DIGIT = 5  ## Count bits each character of suffix holds.
  MASK_DIGIT = (1'u64 shl BITS_DIGIT) - 1  ## Keep 5 low bits of half.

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



#[ Prefix ]#

func flawPrefix(prefix: string): Option[Flaw] =
  ## Find first rule of section Type Prefix that prefix breaks; none for valid prefix.
  ##   Valid prefix matches `^([a-z]([a-z_]{0,61}[a-z])?)?$`, as section gives it.
  if prefix.len > LENGTH_PREFIX_MAX: some(Flaw.PrefixLength)
  elif not prefix.allCharsInSet(CHARACTERS_PREFIX): some(Flaw.PrefixCharacter)
  elif prefix.len > 0 and (prefix[0] == SEPARATOR or prefix[^1] == SEPARATOR):
    some(Flaw.PrefixEdge)
  else: none(Flaw)


func prefix*(t: typedesc[TypeId]): string =
  ## Read prefix of type; build fails where it breaks section Type Prefix.
  when t.P.flawPrefix.isSome:
    {.error: "Prefix breaks section Type Prefix of TypeID 0.3.0; got `" & t.P & "`.".}
  t.P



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

func flaw*(text: string): Option[Flaw] =
  ## Find first rule of TypeID that text breaks, in order of `Flaw`; none for TypeID.
  text.reading.flaw


func flaw*(text: string, t: typedesc[TypeId]): Option[Flaw] =
  ## Find first rule text breaks as TypeID of type `t`: rule of specification, then prefix.
  let reading = text.reading
  if reading.flaw.isSome: reading.flaw
  elif reading.prefix != t.prefix: some(Flaw.PrefixOther)
  else: none(Flaw)


func toTypeId*(text: string, t: typedesc[TypeId]): Option[t] =
  ## Read TypeID of type `t` from text; none where text breaks rule `flaw` names.
  let reading = text.reading
  if reading.uuid.isNone or reading.prefix != t.prefix: none(t)
  else: some(t(uuid: reading.uuid.get))


func `$`*[P: static string](id: TypeId[P]): string =
  ## Write TypeID as text: prefix, separator, then suffix; suffix alone where prefix is empty.
  let prefix = TypeId[P].prefix
  if prefix.len == 0: id.uuid.toSuffix
  else: prefix & SEPARATOR & id.uuid.toSuffix


proc initTypeId*(t: typedesc[TypeId]): t {.raises: [OSError].} =
  ## Make TypeID of type `t` over new UUIDv7, as section Compatibility with UUID asks.
  ##   Raises `OSError` where random source of system fails (`initUuidV7`).
  static: discard t.prefix  # Refuse prefix breaking section Type Prefix, at build time.
  t(uuid: initUuidV7())
