## Replicate TypeID specification 0.3.0 of Jetify, and its files of cases, on `typeids.nim`.
##   Each suite is section of specification or file of cases, and each assertion cites it.
##   Cases of `valid.yml` and `invalid.yml`, and both tables of Examples, are transcribed.
##     So suite reads no network; `PROVENANCE.md` gives date and sha256 of each file read.
##   Typed reader and writer take prefix as static parameter, so each case names its type.
##     Prefix that breaks section Type Prefix fails build, so `compiles` holds that law.
##   `{.all.}` reaches `flawPrefix` and `toSuffix`, so suite holds prefix and suffix apart.
##   Base32 is held against reference that splits 130 bits written as text (`toSuffixReference`).
##     Reference reads table of section Base32 Encoding, never `ALPHABET` of module.
##   Regex of section Type Prefix is held against matcher that reads it group by group (`isMatch`).
##   Laws run over seeded samples (`SAMPLES`), and over every value where domain is small.
##   Suite `Compatibility with UUID` calls maker of now, which reads wall clock.
##     No verdict there depends on time (IX.12).

{.experimental: "strictFuncs".}

import std/[options, random, strutils, unittest]
import ../../src/bouncer/[typeids {.all.}, uuids]
import ./samples


const  #  Bound samples, and transcribe each case and table of specification.
  SAMPLES = 1000  ## Count random identifiers each law samples.
  SAMPLES_TEXT = 10_000  ## Count random texts of round trip; header of `valid.yml` asks thousands.
  SAMPLES_PREFIX = 1000  ## Count random prefixes of each length near bound of 63.
  SAMPLES_NOW = 100  ## Count TypeIDs maker of now makes.
  SEED = 30  ## Fix each generator, so each run draws same samples.
  LENGTH_TYPEID_MIN = 26  ## Bound text of TypeID from below: suffix alone (Length Constraints).
  LENGTH_TYPEID_MAX = 90  ## Bound text of TypeID from above: 63, 1, then 26 (Length Constraints).
  GROUPS_SUFFIX = 26  ## Count groups of 5 bits that 130 bits split into (Base32 Encoding).
  LETTERS_LOWERCASE = "abcdefghijklmnopqrstuvwxyz"  ## List letters of `[a-z]` (Type Prefix).
  CHARACTERS_SNAKE = LETTERS_LOWERCASE & "_"  ## List characters of `[a-z_]` (Type Prefix).
  CHARACTERS_EDGE = ['a', 'z', '_', '`', '{', 'A', '0', ' ']
    ## List characters at each edge of `[a-z_]`, and others prefix refuses.
  LUT_SYMBOL_BY_VALUE = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd', 'e', 'f',
    'g', 'h', 'j', 'k', 'm', 'n', 'p', 'q', 'r', 's', 't', 'v', 'w', 'x', 'y', 'z'
  ]
    ## Spell symbol of each value 0 to 31, as table of section Base32 Encoding lists it.
  SUFFIX_EXAMPLE = "01h5fskfsk4fpeqwnsyz5hj55t"  ## Hold suffix of first table of Examples.
  PREFIX_EXAMPLE_LONGEST = "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijk"
    ## Hold prefix of 63 characters, last row of first table of Examples.
  CASES_EXAMPLE_INVALID = [
    ("PREFIX_01h5fskfsk4fpeqwnsyz5hj55t", Flaw.PrefixCharacter),
    ("12345_01h5fskfsk4fpeqwnsyz5hj55t", Flaw.PrefixCharacter),
    ("_prefix_01h5fskfsk4fpeqwnsyz5hj55t", Flaw.PrefixEdge),
    ("prefix__01h5fskfsk4fpeqwnsyz5hj55t", Flaw.PrefixEdge),
    ("prefix_0123456789ABCDEFGHJKMNPQRS", Flaw.SuffixCharacter),
    ("prefix_8zzzzzzzzzzzzzzzzzzzzzzzzz", Flaw.SuffixOverflow)
  ]
    ## Pair each row of second table of Examples with flaw its reason names.
  CASES_VALID = [
    ("00000000000000000000000000", "", "00000000-0000-0000-0000-000000000000"),
    ("00000000000000000000000001", "", "00000000-0000-0000-0000-000000000001"),
    ("0000000000000000000000000a", "", "00000000-0000-0000-0000-00000000000a"),
    ("0000000000000000000000000g", "", "00000000-0000-0000-0000-000000000010"),
    ("00000000000000000000000010", "", "00000000-0000-0000-0000-000000000020"),
    ("7zzzzzzzzzzzzzzzzzzzzzzzzz", "", "ffffffff-ffff-ffff-ffff-ffffffffffff"),
    ("prefix_0123456789abcdefghjkmnpqrs", "prefix", "0110c853-1d09-52d8-d73e-1194e95b5f19"),
    ("prefix_01h455vb4pex5vsknk084sn02q", "prefix", "01890a5d-ac96-774b-bcce-b302099a8057"),
    ("pre_fix_00000000000000000000000000", "pre_fix", "00000000-0000-0000-0000-000000000000")
  ]
    ## List each case of `valid.yml` in its order, as typeid, prefix and UUID.
    ##   Cases nil, one, ten, sixteen, thirty-two and max-valid hold empty prefix.
    ##   Cases valid-alphabet and valid-uuidv7 hold `prefix`; prefix-underscore holds `pre_fix`.
  TEXT_PREFIX_64 = "abcdefghijklmnopqrstuvwxyz".repeat(2) & "abcdefghijkl_" & '0'.repeat(26)
    ## Spell case prefix-64-chars of `invalid.yml`: 64 letters, separator, then 26 zeros.
  CASES_INVALID = [
    ("prefix-uppercase", "PREFIX_00000000000000000000000000", Flaw.PrefixCharacter),
    ("prefix-numeric", "12345_00000000000000000000000000", Flaw.PrefixCharacter),
    ("prefix-period", "pre.fix_00000000000000000000000000", Flaw.PrefixCharacter),
    ("prefix-non-ascii", "préfix_00000000000000000000000000", Flaw.PrefixCharacter),
    ("prefix-spaces", "  prefix_00000000000000000000000000", Flaw.PrefixCharacter),
    ("prefix-64-chars", TEXT_PREFIX_64, Flaw.PrefixLength),
    ("separator-empty-prefix", "_00000000000000000000000000", Flaw.Separator),
    ("separator-empty", "_", Flaw.Separator),
    ("suffix-short", "prefix_1234567890123456789012345", Flaw.SuffixLength),
    ("suffix-long", "prefix_123456789012345678901234567", Flaw.SuffixLength),
    ("suffix-spaces", "prefix_1234567890123456789012345 ", Flaw.SuffixCharacter),
    ("suffix-uppercase", "prefix_0123456789ABCDEFGHJKMNPQRS", Flaw.SuffixCharacter),
    ("suffix-hyphens", "prefix_123456789-123456789-123456", Flaw.SuffixCharacter),
    ("suffix-wrong-alphabet", "prefix_ooooooiiiiiiuuuuuuulllllll", Flaw.SuffixCharacter),
    ("suffix-ambiguous-crockford", "prefix_i23456789ol23456789oi23456", Flaw.SuffixCharacter),
    ("suffix-hyphens-crockford", "prefix_123456789-0123456789-0123456", Flaw.SuffixCharacter),
    ("suffix-overflow", "prefix_8zzzzzzzzzzzzzzzzzzzzzzzzz", Flaw.SuffixOverflow),
    ("prefix-underscore-start", "_prefix_00000000000000000000000000", Flaw.PrefixEdge),
    ("prefix-underscore-end", "prefix__00000000000000000000000000", Flaw.PrefixEdge),
    ("empty", "", Flaw.SuffixLength),
    ("prefix-empty", "prefix_", Flaw.SuffixLength)
  ]
    ## Pair each case of `invalid.yml`, in its order, with flaw its description names.


func isMatch(prefix: string): bool =
  ## Decide whether prefix matches `^([a-z]([a-z_]{0,61}[a-z])?)?$` of Type Prefix, group by group.
  if prefix.len == 0: return true  # Outer group absent.
  if prefix[0] notin {'a'..'z'}: return false  # Outer group opens with `[a-z]`.
  let inner = prefix[1..^1]
  if inner.len == 0: return true  # Inner group absent.
  inner.len - 1 <= 61 and inner[0..^2].allCharsInSet({'a'..'z', '_'}) and inner[^1] in {'a'..'z'}


func toSuffixReference(uuid: Uuid): string =
  ## Write suffix as section Base32 Encoding words it: two zero bits, then 26 groups of 5 by table.
  let bits = "00" & uuid.toBinary
  for group in 0..<GROUPS_SUFFIX:
    result.add LUT_SYMBOL_BY_VALUE[parseBinInt(bits[5*group..<5*group+5])]


func enumerateTexts(characters: openArray[char], length_max: Natural): seq[string] =
  ## List every text of `length_max` characters or fewer over characters, shortest first.
  var texts = @[""]
  result = texts
  for _ in 1..length_max:
    var longer: seq[string]
    for text in texts:
      for c in characters: longer.add text & c
    result.add longer
    texts = longer


proc drawPrefix(generator: var Rand, length: Natural): string =
  ## Draw prefix of length section Type Prefix allows: letter at each end, `[a-z_]` between.
  for i in 0..<length:
    let is_edge = i == 0 or i == length - 1
    result.add generator.sample(if is_edge: LETTERS_LOWERCASE else: CHARACTERS_SNAKE)


template checkExample(prefix: static string, typeid: string) =
  ## Check row of first table of Examples: text reads as TypeID of `prefix`, and writes back.
  ##   Template, since `check` marks test that expands it, and type of row needs static prefix.
  check typeid.flaw.isNone  # Examples
  check $typeid.toTypeId(TypeId[prefix]).get == typeid  # Examples


template checkCasesValid(prefix_type: static string, count_checked: untyped) =
  ## Check each case of `valid.yml` of prefix `prefix_type` both ways, as header of file asks.
  ##   Template, since `check` marks test that expands it, and type of case needs static prefix.
  for (typeid, prefix, text_uuid) in CASES_VALID:
    if prefix != prefix_type: continue
    let id = TypeId[prefix_type](uuid: text_uuid.toUuid.get)
    check typeid.toTypeId(TypeId[prefix_type]) == some(id)  # `valid.yml`: header, 1
    check $id == typeid  # `valid.yml`: header, 2
    inc count_checked



suite "Specification":
  test "TypeID writes prefix, separator, then suffix":
    for uuid in drawUuids(SAMPLES, SEED):
      check $TypeId["user"](uuid: uuid) == "user_" & uuid.toSuffixReference  # Specification



suite "Length Constraints":
  test "TypeID of each valid prefix length holds 26 to 90 characters":
    var generator = initRand(SEED)
    for length in 0..PREFIX_EXAMPLE_LONGEST.len:
      let
        prefix = generator.drawPrefix(length)
        text = (if length == 0: SUFFIX_EXAMPLE else: prefix & '_' & SUFFIX_EXAMPLE)
      check text.flaw.isNone  # Type Prefix
      check text.len in LENGTH_TYPEID_MIN..LENGTH_TYPEID_MAX  # Length Constraints


  test "shortest and longest TypeID hold 26 and 90 characters":
    let
      text_shortest = $TypeId[""](uuid: Uuid())
      text_longest = $TypeId[PREFIX_EXAMPLE_LONGEST](uuid: Uuid())
    check text_shortest.len == LENGTH_TYPEID_MIN  # Length Constraints: minimum
    check text_longest.len == LENGTH_TYPEID_MAX  # Length Constraints: maximum



suite "Type Prefix":
  test "regex: prefix passes where regex matches, over each text of 4 characters or fewer":
    for prefix in enumerateTexts(CHARACTERS_EDGE, 4):
      check prefix.flawPrefix.isNone == prefix.isMatch  # Type Prefix: regex


  test "regex: prefix passes where regex matches, at each length from 61 to 65":
    var
      generator = initRand(SEED)
      counts: array[bool, int]
    for length in 61..65:
      for _ in 1..SAMPLES_PREFIX:
        var prefix = ""
        for _ in 1..length: prefix.add generator.sample(CHARACTERS_SNAKE)
        check prefix.flawPrefix.isNone == prefix.isMatch  # Type Prefix: regex
        inc counts[prefix.isMatch]
    check counts[true] >= SAMPLES_PREFIX  # Type Prefix: at most 63 characters
    check counts[false] >= SAMPLES_PREFIX  # Type Prefix: at most 63 characters


  test "Examples: each TypeID of first table reads and writes back":
    checkExample("", "01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample("user", "user_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample("my_type", "my_type_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample("a_b_c", "a_b_c_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample("my__type", "my__type_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample("a", "a_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample(PREFIX_EXAMPLE_LONGEST, PREFIX_EXAMPLE_LONGEST & "_01h5fskfsk4fpeqwnsyz5hj55t")


  test "Examples: each TypeID of second table reads as flaw its reason names":
    for (typeid, flaw_reason) in CASES_EXAMPLE_INVALID:
      check typeid.flaw == some(flaw_reason)  # Examples: second table


  test "prefix that breaks section fails build at each routine that reads it":
    check compiles(TypeId["user"].prefix)  # Type Prefix
    check not compiles(TypeId["User"].prefix)  # Type Prefix: no uppercase letters
    check not compiles(TypeId["us3r"].prefix)  # Type Prefix: no digits
    check not compiles(TypeId["_user"].prefix)  # Type Prefix: start with `[a-z]`
    check not compiles(TypeId["user_"].prefix)  # Type Prefix: end with `[a-z]`
    check not compiles(TypeId[PREFIX_EXAMPLE_LONGEST&"l"].prefix)  # Type Prefix: at most 63
    check not compiles($TypeId["_user"]())  # Type Prefix
    check not compiles(SUFFIX_EXAMPLE.toTypeId(TypeId["_user"]))  # Type Prefix
    check not compiles(initTypeId(TypeId["_user"]))  # Type Prefix



suite "Separator":
  test "separator stands only where prefix is not empty":
    for uuid in drawUuids(SAMPLES, SEED):
      let text = $TypeId[""](uuid: uuid)
      check '_' notin text  # Separator: omitted
      check ('_' & text).flaw == some(Flaw.Separator)  # Separator: omitted
      check $TypeId["user"](uuid: uuid) == "user_" & text  # Separator



suite "UUID Suffix":
  test "Base32 Encoding: suffix of each identifier is suffix reference writes":
    for uuid in drawUuids(SAMPLES, SEED):
      let suffix = uuid.toSuffixReference
      check uuid.toSuffix == suffix  # Base32 Encoding
      check $TypeId[""](uuid: uuid) == suffix  # Base32 Encoding
      check suffix.toTypeId(TypeId[""]) == some(TypeId[""](uuid: uuid))  # Base32 Encoding


  test "Base32 Encoding: each symbol of table, and no other character, reads at each place":
    for position in 0..<GROUPS_SUFFIX:
      for c in char.low..char.high:
        var suffix = '0'.repeat(GROUPS_SUFFIX)
        suffix[position] = c
        let flaw_section =
          if c == '_': some(if position == 0: Flaw.Separator else: Flaw.PrefixCharacter)
          elif c notin LUT_SYMBOL_BY_VALUE: some(Flaw.SuffixCharacter)
          elif position == 0 and LUT_SYMBOL_BY_VALUE.find(c) > 7: some(Flaw.SuffixOverflow)
          else: none(Flaw)
        check suffix.flaw == flaw_section  # Separator; Base32 Encoding: alphabet, first character
        if flaw_section.isSome: continue
        check suffix.toTypeId(TypeId[""]).get.uuid.toSuffixReference == suffix  # Base32 Encoding


  test "Base32 Encoding: maximum suffix holds 128 bits of one":
    let typeid_max = "7zzzzzzzzzzzzzzzzzzzzzzzzz".toTypeId(TypeId[""])
    check typeid_max.isSome  # Base32 Encoding: maximum
    check typeid_max.get.uuid.toBinary == '1'.repeat(128)  # Base32 Encoding: maximum



suite "Compatibility with UUID":
  test "each new TypeID decodes to UUIDv7":
    for _ in 1..SAMPLES_NOW:
      let
        text = $initTypeId(TypeId["user"])
        bits = text.toTypeId(TypeId["user"]).get.uuid.toBinary
      check bits[48..51] == "0111"  # Compatibility with UUID: version 7
      check bits[64..65] == "10"  # Compatibility with UUID: variant


  test "UUID of any version and variant reads and writes back":
    for uuid in drawUuids(SAMPLES, SEED):
      let id = TypeId["user"](uuid: uuid)
      check toTypeId($id, TypeId["user"]) == some(id)  # Compatibility with UUID: other variants



suite "valid.yml":
  test "each case reads to its prefix and UUID, and writes back, through its type":
    var count_checked = 0
    checkCasesValid("", count_checked)
    checkCasesValid("prefix", count_checked)
    checkCasesValid("pre_fix", count_checked)
    check count_checked == CASES_VALID.len  # `valid.yml`: each case


  test "each case reads with no flaw, whatever type caller asks":
    for (typeid, _, _) in CASES_VALID: check typeid.flaw.isNone  # `valid.yml`: header, 1


  test "random TypeID reads and writes back same text":
    var generator = initRand(SEED)
    for _ in 1..SAMPLES_TEXT:
      var text = "user_" & generator.sample(LUT_SYMBOL_BY_VALUE.toOpenArray(0, 7))
      for _ in 2..GROUPS_SUFFIX: text.add generator.sample(LUT_SYMBOL_BY_VALUE)
      check $text.toTypeId(TypeId["user"]).get == text  # `valid.yml`: header



suite "invalid.yml":
  test "each case reads as flaw its description names, and as no TypeID":
    for (name, typeid, flaw_description) in CASES_INVALID:
      checkpoint "invalid.yml: " & name
      check typeid.flaw == some(flaw_description)  # `invalid.yml`
      check typeid.toTypeId(TypeId["prefix"]).isNone  # `invalid.yml`
      check typeid.toTypeId(TypeId[""]).isNone  # `invalid.yml`



suite "Internal: Typed Identifier":
  test "valid text of other type reads as flaw `PrefixOther`, and as no TypeID":
    let text = $TypeId["user"](uuid: Uuid())
    check text.flaw(TypeId["user"]).isNone  # Type Prefix: type of ID
    check text.flaw(TypeId["post"]) == some(Flaw.PrefixOther)  # Type Prefix: type of ID
    check text.toTypeId(TypeId["post"]).isNone  # Type Prefix: type of ID
    check text.toTypeId(TypeId[""]).isNone  # Type Prefix: type of ID
    check SUFFIX_EXAMPLE.flaw(TypeId["user"]) == some(Flaw.PrefixOther)  # Type Prefix: type of ID


  test "identifier of one type where other is asked fails build":
    var id = TypeId["user"]()
    check compiles((id = TypeId["user"]()))  # Type Prefix: type of ID
    check not compiles((id = TypeId["post"]()))  # Type Prefix: type of ID
    check compiles(id == TypeId["user"]())  # Type Prefix: type of ID
    check not compiles(id == TypeId["post"]())  # Type Prefix: type of ID


  test "type of prefix that breaks section builds; routine reading its prefix fails build":
    check compiles(TypeId["_user"](uuid: Uuid()))  # Type Prefix
    check not compiles($TypeId["_user"](uuid: Uuid()))  # Type Prefix


  test "first rule text breaks is named, in order of `Flaw`":
    check ("PREFIX_" & '8'.repeat(26)).flaw == some(Flaw.PrefixCharacter)  # Type Prefix
    check ("prefix_" & 'U'.repeat(30)).flaw == some(Flaw.SuffixCharacter)  # UUID Suffix
    check ("prefix_" & '8'.repeat(25)).flaw == some(Flaw.SuffixLength)  # UUID Suffix
