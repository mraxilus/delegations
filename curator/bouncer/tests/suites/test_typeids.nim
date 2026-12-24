## Replicate TypeID specification 0.3.0 of Jetify, and its files of cases, on `typeids.nim`.
##   Each suite is section of specification or file of cases, and each assertion cites it.
##   Cases of `valid.yml` and `invalid.yml`, and both tables of Examples, are transcribed.
##     So suite reads no network; `PROVENANCE.md` gives date and sha256 of each file read.
##   Typed reader and writer take type that declares prefix, so suite declares one for each prefix.
##     Prefix that breaks section Type Prefix fails build at its declaration, as `compiles` holds.
##   Each error of build is read as text from compiler, on sources written to new folder.
##     So test reads message caller meets, at its line, as `test_purity.nim` of knoller does.
##     Each build takes own cache, since cache Nim names after main module serves stale result.
##     Cost: each such build takes about 1 s, unmeasured.
##   `{.all.}` reaches `flawPrefix` and `toSuffix`, so suite holds prefix and suffix apart.
##   Base32 is held against reference that splits 130 bits written as text (`toSuffixReference`).
##     Reference reads table of section Base32 Encoding, never `ALPHABET` of module.
##   Regex of section Type Prefix is held against matcher that reads it group by group (`isMatch`).
##   Laws run over seeded samples (`SAMPLES`), and over every value where domain is small.
##   Suite `Compatibility with UUID` calls maker of now, which reads wall clock.
##     No verdict there depends on time (IX.12).

{.experimental: "strictFuncs".}

import std/[options, os, osproc, random, strutils, tempfiles, unittest]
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
  PATH_UMBRELLA = currentSourcePath.parentDir.parentDir.parentDir / "src" / "bouncer"
    ## Locate umbrella of library, as source of caller written to new folder imports it.

type  #  Define type for each prefix that cases of specification hold.
  Empty {.typeid: "".} = object
  Letter {.typeid: "a".} = object
  User {.typeid: "user".} = object
  Post {.typeid: "post".} = object
  Prefix {.typeid: "prefix".} = object
  PrefixUnderscore {.typeid: "pre_fix".} = object
  MyType {.typeid: "my_type".} = object
  MyTypeDoubled {.typeid: "my__type".} = object
  LettersJoined {.typeid: "a_b_c".} = object
  Longest {.typeid: PREFIX_EXAMPLE_LONGEST.} = object
  Folded {.typeid: "fol" & "ded".} = object

type  #  Define type whose mark holds prefix past macro `typeid`, as fault of build would plant it.
  Planted {.prefixDeclared: "Planted".} = object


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


template checkExample(T: typedesc, typeid: string) =
  ## Check row of first table of Examples: text reads as TypeID of `T`, and writes back.
  ##   Template, since `check` marks test that expands it, and row needs type of its prefix.
  check typeid.flaw.isNone  # Examples
  check $typeid.toTypeId(T).get == typeid  # Examples


template checkCasesValid(T: typedesc, count_checked: untyped) =
  ## Check each case of `valid.yml` of prefix of `T` both ways, as header of file asks.
  ##   Template, since `check` marks test that expands it, and case needs type of its prefix.
  for (typeid, prefix, text_uuid) in CASES_VALID:
    if prefix != T.prefix: continue
    let id = TypeId[T](uuid: text_uuid.toUuid.get)
    check typeid.toTypeId(T) == some(id)  # `valid.yml`: header, 1
    check $id == typeid  # `valid.yml`: header, 2
    inc count_checked


template isDeclarable(text: static string): bool =
  ## Tell whether type that declares prefix `text` builds.
  ##   Template, since `compiles` reads type section of block where it expands.
  ##   Prefix that builds stays declared for whole program, so no other type of suite takes it.
  compiles((block:
    type Declared {.typeid: text.} = object
    discard))


proc build(sources: openArray[(string, string)], command: string): string =
  ## Write each source into new folder, run compiler on last, and give last line it prints.
  ##   Folder is cut from each path, so line reads as caller meets it, as `bad.nim(3, 25) Error: …`.
  ##   Build takes cache of its own folder (header).
  let directory = createTempDir("bouncer_", "_build")
  defer: removeDir(directory)
  for (name, source) in sources: writeFile(directory / name, source)
  let (output, _) = execCmdEx(getCurrentCompilerExe().quoteShell & " " & command &
    " --hints:off --warnings:off --nimcache:" & (directory / "cache").quoteShell & " " &
    (directory / sources[^1][0]).quoteShell)
  output.strip.splitLines[^1].replace(directory & DirSep, "")



suite "Specification":
  test "TypeID writes prefix, separator, then suffix":
    for uuid in drawUuids(SAMPLES, SEED):
      check $TypeId[User](uuid: uuid) == "user_" & uuid.toSuffixReference  # Specification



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
      text_shortest = $TypeId[Empty](uuid: Uuid())
      text_longest = $TypeId[Longest](uuid: Uuid())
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
    checkExample(Empty, "01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample(User, "user_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample(MyType, "my_type_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample(LettersJoined, "a_b_c_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample(MyTypeDoubled, "my__type_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample(Letter, "a_01h5fskfsk4fpeqwnsyz5hj55t")
    checkExample(Longest, PREFIX_EXAMPLE_LONGEST & "_01h5fskfsk4fpeqwnsyz5hj55t")


  test "Examples: each TypeID of second table reads as flaw its reason names":
    for (typeid, flaw_reason) in CASES_EXAMPLE_INVALID:
      check typeid.flaw == some(flaw_reason)  # Examples: second table


  test "prefix that breaks section fails build at its declaration":
    check isDeclarable("account")  # Type Prefix
    check Empty.prefix == ""  # Type Prefix: prefix may be empty
    check Folded.prefix == "folded"  # Type Prefix: text Nim folds to literal
    check not isDeclarable("User")  # Type Prefix: no uppercase letters
    check not isDeclarable("us3r")  # Type Prefix: no digits
    check not isDeclarable("_user")  # Type Prefix: start with `[a-z]`
    check not isDeclarable("user_")  # Type Prefix: end with `[a-z]`
    check isDeclarable('z'.repeat(63))  # Type Prefix: at most 63
    check not isDeclarable(PREFIX_EXAMPLE_LONGEST & "l")  # Type Prefix: at most 63



suite "Separator":
  test "separator stands only where prefix is not empty":
    for uuid in drawUuids(SAMPLES, SEED):
      let text = $TypeId[Empty](uuid: uuid)
      check '_' notin text  # Separator: omitted
      check ('_' & text).flaw == some(Flaw.Separator)  # Separator: omitted
      check $TypeId[User](uuid: uuid) == "user_" & text  # Separator



suite "UUID Suffix":
  test "Base32 Encoding: suffix of each identifier is suffix reference writes":
    for uuid in drawUuids(SAMPLES, SEED):
      let suffix = uuid.toSuffixReference
      check uuid.toSuffix == suffix  # Base32 Encoding
      check $TypeId[Empty](uuid: uuid) == suffix  # Base32 Encoding
      check suffix.toTypeId(Empty) == some(TypeId[Empty](uuid: uuid))  # Base32 Encoding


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
        check suffix.toTypeId(Empty).get.uuid.toSuffixReference == suffix  # Base32 Encoding


  test "Base32 Encoding: maximum suffix holds 128 bits of one":
    let typeid_max = "7zzzzzzzzzzzzzzzzzzzzzzzzz".toTypeId(Empty)
    check typeid_max.isSome  # Base32 Encoding: maximum
    check typeid_max.get.uuid.toBinary == '1'.repeat(128)  # Base32 Encoding: maximum



suite "Compatibility with UUID":
  test "each new TypeID decodes to UUIDv7":
    for _ in 1..SAMPLES_NOW:
      let
        text = $initTypeId(User)
        bits = text.toTypeId(User).get.uuid.toBinary
      check bits[48..51] == "0111"  # Compatibility with UUID: version 7
      check bits[64..65] == "10"  # Compatibility with UUID: variant


  test "UUID of any version and variant reads and writes back":
    for uuid in drawUuids(SAMPLES, SEED):
      let id = TypeId[User](uuid: uuid)
      check toTypeId($id, User) == some(id)  # Compatibility with UUID: other variants



suite "valid.yml":
  test "each case reads to its prefix and UUID, and writes back, through its type":
    var count_checked = 0
    checkCasesValid(Empty, count_checked)
    checkCasesValid(Prefix, count_checked)
    checkCasesValid(PrefixUnderscore, count_checked)
    check count_checked == CASES_VALID.len  # `valid.yml`: each case


  test "each case reads with no flaw, whatever type caller asks":
    for (typeid, _, _) in CASES_VALID: check typeid.flaw.isNone  # `valid.yml`: header, 1


  test "random TypeID reads and writes back same text":
    var generator = initRand(SEED)
    for _ in 1..SAMPLES_TEXT:
      var text = "user_" & generator.sample(LUT_SYMBOL_BY_VALUE.toOpenArray(0, 7))
      for _ in 2..GROUPS_SUFFIX: text.add generator.sample(LUT_SYMBOL_BY_VALUE)
      check $text.toTypeId(User).get == text  # `valid.yml`: header



suite "invalid.yml":
  test "each case reads as flaw its description names, and as no TypeID":
    for (name, typeid, flaw_description) in CASES_INVALID:
      checkpoint "invalid.yml: " & name
      check typeid.flaw == some(flaw_description)  # `invalid.yml`
      check typeid.toTypeId(Prefix).isNone  # `invalid.yml`
      check typeid.toTypeId(Empty).isNone  # `invalid.yml`



suite "Internal: Typed Identifier":
  test "valid text of other type reads as flaw `PrefixOther`, and as no TypeID":
    let text = $TypeId[User](uuid: Uuid())
    check text.flaw(User).isNone  # Type Prefix: type of ID
    check text.flaw(Post) == some(Flaw.PrefixOther)  # Type Prefix: type of ID
    check text.toTypeId(Post).isNone  # Type Prefix: type of ID
    check text.toTypeId(Empty).isNone  # Type Prefix: type of ID
    check SUFFIX_EXAMPLE.flaw(User) == some(Flaw.PrefixOther)  # Type Prefix: type of ID


  test "bare constructor gives nil ID, and only maker gives new one":
    check $TypeId[User]() == "user_" & '0'.repeat(LENGTH_SUFFIX)  # `valid.yml`: nil
    check TypeId[User]() == default(TypeId[User])  # `valid.yml`: nil
    check initTypeId(User) != TypeId[User]()  # Compatibility with UUID


  test "identifier of one type where other is asked fails build":
    var id = TypeId[User]()
    check compiles((id = TypeId[User]()))  # Type Prefix: type of ID
    check not compiles((id = TypeId[Post]()))  # Type Prefix: type of ID
    check compiles(id == TypeId[User]())  # Type Prefix: type of ID
    check not compiles(id == TypeId[Post]())  # Type Prefix: type of ID


  test "second type that declares prefix of other fails build; first type keeps it":
    check not isDeclarable("user")  # Type Prefix: prefix of `User`
    check not isDeclarable("")  # Type Prefix: prefix of `Empty`
    check User.prefix == "user"  # Type Prefix: prefix of `User`


  test "prefix that breaks its section past macro fails build where any routine reads it":
    check not compiles(Planted.prefix)  # Type Prefix: trap of Open questions
    check not compiles($TypeId[Planted]())  # Type Prefix: trap of Open questions
    check not compiles(SUFFIX_EXAMPLE.toTypeId(Planted))  # Type Prefix: trap of Open questions
    check not compiles(SUFFIX_EXAMPLE.flaw(Planted))  # Type Prefix: trap of Open questions
    check not compiles(initTypeId(Planted))  # Type Prefix: trap of Open questions


  test "each character that prefix refuses shows as itself, by its code, or as outside ASCII":
    for c in char.low..char.high:
      if c in {'a'..'z', '_'}: continue
      let shown =
        case c
        of ' '..'~': "holds `" & c & "`,"
        of '\x80'..'\xFF': "holds a character that is not ASCII,"
        else: "holds the control character `\\x" & ord(c).toHex(2) & "`,"
      check ("us" & c & "er").explain(Flaw.PrefixCharacter).contains(shown)  # Type Prefix


  test "type that declares no prefix builds; routine reading its prefix fails build":
    type Bare = object
    check compiles(TypeId[Bare](uuid: Uuid()))  # Type Prefix: type with no prefix
    check not compiles($TypeId[Bare](uuid: Uuid()))  # Type Prefix: type with no prefix
    check not compiles(SUFFIX_EXAMPLE.toTypeId(Bare))  # Type Prefix: type with no prefix
    check not compiles(initTypeId(Bare))  # Type Prefix: type with no prefix


  test "type built into Nim fails build, saying it can declare no prefix, and what to pass":
    let header = "import \"" & PATH_UMBRELLA & "\"\n\n"
    for (call, name) in [
      ("$initTypeId(int)", "int"),
      ("\"x\".toTypeId(string)", "string"),
      ("\"x\".flaw(char)", "char"),
      ("float.prefix", "float"),
      ("$initTypeId(seq[int])", "seq[int]")
    ]:
      let line = build([("bad.nim", header & "echo " & call & "\n")], command = "check")
      check line.endsWith(  # Type Prefix: type built into Nim
        " Error: type `" & name & "` is built into Nim, so it declares no TypeID prefix and " &
          "can declare none. Pass a type that declares one, as `User` of " &
          "`type User {.typeid: \"user\".} = object`."
      )


  test "type of IDs in place of type that declares prefix fails build at caller, naming call":
    check compiles(User.prefix)  # Type Prefix: call form
    check compiles(SUFFIX_EXAMPLE.flaw(User))  # Type Prefix: call form
    check compiles(SUFFIX_EXAMPLE.toTypeId(User))  # Type Prefix: call form
    check compiles(initTypeId(User))  # Type Prefix: call form
    let header = "import \"" & PATH_UMBRELLA & "\"\n\ntype User {.typeid: \"user\".} = object\n\n"
    for (call, column, written) in [
      ("TypeId[User].prefix", 20, "User.prefix"),
      ("\"x\".flaw(TypeId[User])", 11, "text.flaw(User)"),
      ("\"x\".toTypeId(TypeId[User])", 11, "text.toTypeId(User)"),
      ("initTypeId(TypeId[User])", 7, "initTypeId(User)")
    ]:
      let line = build([("bad.nim", header & "echo $" & call & "\n")], command = "check")
      check line.startsWith(  # Type Prefix: call form
        "bad.nim(5, " & $column & ") Error: Pass the type that declares the prefix, as `" &
          written & "`, and not `TypeId[User]`, the type of its IDs."
      )


  test "first rule text breaks is named, in order of `Flaw`":
    check ("_" & 'U'.repeat(26)).flaw == some(Flaw.Separator)  # Separator
    check ('A'.repeat(64) & "_" & '0'.repeat(26)).flaw == some(Flaw.PrefixLength)  # Type Prefix
    check ("_Prefix_" & '0'.repeat(26)).flaw == some(Flaw.PrefixCharacter)  # Type Prefix
    check ("prefix__" & 'U'.repeat(26)).flaw == some(Flaw.PrefixEdge)  # Type Prefix
    check ("PREFIX_" & '8'.repeat(26)).flaw == some(Flaw.PrefixCharacter)  # Type Prefix
    check ("prefix_" & 'U'.repeat(30)).flaw == some(Flaw.SuffixCharacter)  # UUID Suffix
    check ("prefix_" & '8'.repeat(25)).flaw == some(Flaw.SuffixLength)  # UUID Suffix
    check ("post_8" & 'z'.repeat(25)).flaw(User) == some(Flaw.SuffixOverflow)  # UUID Suffix


  test "two types of one name in two modules each read own prefix, by name of module":
    let
      import_umbrella = "import \"" & PATH_UMBRELLA & "\""
      line = build(
        [
          ("users.nim", import_umbrella & "\n\ntype User* {.typeid: \"user\".} = object\n"),
          ("admins.nim", import_umbrella & "\n\ntype User* {.typeid: \"admin\".} = object\n"),
          ("main.nim", import_umbrella & ", ./users, ./admins\n\n" &
            "var id = TypeId[users.User]()\n" &
            "echo $id, \" \", $TypeId[admins.User](), \" \", " &
            "compiles((id = TypeId[admins.User]()))\n")
        ],
        command = "c -r"
      )
    check line == "user_" & '0'.repeat(26) & " admin_" & '0'.repeat(26) & " false"  # Type Prefix


  test "two types of one name and one prefix in two modules fail build at second":
    let source = "import \"" & PATH_UMBRELLA & "\"\n\ntype User* {.typeid: \"user\".} = object\n"
    check build(
      [("users.nim", source), ("admins.nim", source), ("main.nim", "import ./users, ./admins\n")],
      command = "c"
    ) == "admins.nim(3, 22) Error: TypeID prefix `user` belongs to type `User` at " &
      "`users.nim(3, 6)` already, so a reader cannot tell the IDs of the two types apart. " &
      "Declare another prefix for type `User`."  # Type Prefix


  test "generic routine that declares type builds for each instance, and reads one prefix":
    let line = build(
      [("main.nim", "import \"" & PATH_UMBRELLA & "\"\n\n" &
        "proc show[T](x: T) =\n  type Local {.typeid: \"local\".} = object\n" &
        "  echo Local.prefix\n\nshow(1)\nshow(\"text\")\n")],
      command = "c -r"
    )
    check line == "local"  # Type Prefix: second read of one place


  test "types of two modules that import each other hold IDs of each other":
    let
      import_umbrella = "import \"" & PATH_UMBRELLA & "\""
      line = build(
        [
          ("users.nim", import_umbrella & ", ./posts {.cyclic.}\n\n" &
            "type User* {.typeid: \"user\".} = object\n  pinned*: TypeId[Post]\n"),
          ("posts.nim", import_umbrella & ", ./users {.cyclic.}\n\n" &
            "type Post* {.typeid: \"post\".} = object\n  author*: TypeId[User]\n"),
          ("main.nim", import_umbrella & ", ./users, ./posts\n\n" &
            "let (post, user) = (Post(), User())\necho $post.author, \" \", $user.pinned\n")
        ],
        command = "c -r"
      )
    check line == "user_" & '0'.repeat(26) & " post_" & '0'.repeat(26)  # Type Prefix


  test "two types that one macro declares with one prefix fail build, whatever makes their names":
    for (make, place) in [("genSym(nskType, ", "bad.nim(8, 11)"), ("ident(", "bad.nim(6, 12)")]:
      let source = "import std/macros\nimport \"" & PATH_UMBRELLA & "\"\n\n" &
        "macro two(): untyped =\n" &
        "  let (a, b) = (" & make & "\"A\"), " & make & "\"B\"))\n" &
        "  result = quote do:\n    type\n" &
        "      `a` {.typeid: \"same\".} = object\n" &
        "      `b` {.typeid: \"same\".} = object\n" &
        "two()\n"
      check build([("bad.nim", source)], command = "c") ==
        "bad.nim(9, 21) Error: TypeID prefix `same` belongs to type `A` at `" & place &
          "` already, so a reader cannot tell the IDs of the two types apart. Declare another " &
          "prefix for type `B`."  # Type Prefix


  test "type that template declares is named as written in each error, at its line":
    let header = "import \"" & PATH_UMBRELLA & "\"\n\n"
    for (source, line) in [
      (
        "template two() =\n  type\n    A {.typeid: \"same\".} = object\n" &
          "    B {.typeid: \"same\".} = object\ntwo()\n",
        "bad.nim(6, 17) Error: TypeID prefix `same` belongs to type `A` at `bad.nim(5, 7)` " &
          "already, so a reader cannot tell the IDs of the two types apart. Declare another " &
          "prefix for type `B`."
      ),
      (
        "template make() =\n  type Comment = object\n  echo $initTypeId(Comment)\nmake()\n",
        "bad.nim(4, 8) Error: type `Comment` declares no TypeID prefix, so no routine can write " &
          "or read its IDs. Declare one after its name, as: `Comment {.typeid: \"comment\".}`"
      ),
      (
        "type Box[T] = object\ntemplate make() =\n  type Comment = object\n" &
          "  echo $initTypeId(Box[Comment])\nmake()\n",
        "bad.nim(3, 6) Error: type `Box[Comment]` declares no TypeID prefix, so no routine can " &
          "write or read its IDs. Declare one after its name, as: `Box[T] {.typeid: \"box\".}`"
      )
    ]:
      check build([("bad.nim", header & source)], command = "check") == line  # Type Prefix
    let line_planted = build(
      [("bad.nim", "import \"" & PATH_UMBRELLA / "typeids\" {.all.}\n\n" &
        "template make() =\n  type Comment {.prefixDeclared: \"Bad\".} = object\n" &
        "  echo Comment.prefix\nmake()\n")],
      command = "check"
    )
    check line_planted.contains(" of type `Comment` breaks section Type Prefix")  # Type Prefix


  test "each error of build says what is wrong, then how to fix it, at line of caller":
    let header = "import \"" & PATH_UMBRELLA & "\"\n\n"
    for (source, line) in [
      (
        "type Account {.typeid: \"UserAccount\".} = object\n",
        "bad.nim(3, 24) Error: TypeID prefix `UserAccount` is not valid: it holds `U`, but a " &
          "prefix holds only the lowercase letters a to z and `_`. Write " &
          "`{.typeid: \"user_account\".}` instead."
      ),
      (
        "type Account {.typeid: \"HTTPServer2Account\".} = object\n",
        "bad.nim(3, 24) Error: TypeID prefix `HTTPServer2Account` is not valid: it holds `H`, " &
          "but a prefix holds only the lowercase letters a to z and `_`. Write " &
          "`{.typeid: \"http_server_account\".}` instead."
      ),
      (
        "type Account {.typeid: \"\u00DCber\".} = object\n",
        "bad.nim(3, 24) Error: TypeID prefix `\u00DCber` is not valid: it holds a character " &
          "that is not ASCII, but a prefix holds only the lowercase letters a to z and `_`. " &
          "Write each letter that is not ASCII in the letters a to z."
      ),
      (
        "type Account {.typeid: \"_user\".} = object\n",
        "bad.nim(3, 24) Error: TypeID prefix `_user` is not valid: it starts with `_`, but a " &
          "prefix cannot start or end with `_`. Write `{.typeid: \"user\".}` instead."
      ),
      (
        "type Account {.typeid: \"" & 'a'.repeat(64) & "\".} = object\n",
        "bad.nim(3, 24) Error: TypeID prefix `" & 'a'.repeat(64) & "` is not valid: it has `64` " &
          "characters, but a prefix has at most 63. Write a prefix of 63 characters or fewer."
      ),
      (
        "type Account {.typeid: \"us\\ter\".} = object\n",
        "bad.nim(3, 24) Error: TypeID prefix `us\ter` is not valid: it holds the control " &
          "character `\\x09`, but a prefix holds only the lowercase letters a to z and `_`. " &
          "Write `{.typeid: \"us_er\".}` instead."
      ),
      (
        "type Account {.typeid: \"user_\".} = object\n",
        "bad.nim(3, 24) Error: TypeID prefix `user_` is not valid: it ends with `_`, but a " &
          "prefix cannot start or end with `_`. Write `{.typeid: \"user\".}` instead."
      ),
      (
        "let text = \"user\"\ntype Account {.typeid: text.} = object\n",
        "bad.nim(4, 24) Error: TypeID prefix must be a string literal or a constant, as " &
          "`{.typeid: \"user\".}`."
      ),
      (
        "type User {.typeid: \"user\".} = object\ntype Admin* {.typeid: \"user\".} = object\n",
        "bad.nim(4, 23) Error: TypeID prefix `user` belongs to type `User` at `bad.nim(3, 6)` " &
          "already, so a reader cannot tell the IDs of the two types apart. Declare another " &
          "prefix for type `Admin`."
      ),
      (
        "type User {.typeid: \"user\".} = object\ntype `Admin` {.typeid: \"user\".} = object\n",
        "bad.nim(4, 24) Error: TypeID prefix `user` belongs to type `User` at `bad.nim(3, 6)` " &
          "already, so a reader cannot tell the IDs of the two types apart. Declare another " &
          "prefix for type `Admin`."
      ),
      (
        "type Comment* = object\n\necho $initTypeId(Comment)\n",
        "bad.nim(3, 13) Error: type `Comment` declares no TypeID prefix, so no routine can write " &
          "or read its IDs. Declare one after its name, as: `Comment* {.typeid: \"comment\".}`"
      ),
      (
        "type UserAccount = object\n\necho $initTypeId(UserAccount)\n",
        "bad.nim(3, 6) Error: type `UserAccount` declares no TypeID prefix, so no routine can " &
          "write or read its IDs. Declare one after its name, as: " &
          "`UserAccount {.typeid: \"user_account\".}`"
      ),
      (
        "type Pair*[K, V] = object\n\necho $initTypeId(Pair[int, string])\n",
        "bad.nim(3, 10) Error: type `Pair[int, string]` declares no TypeID prefix, so no " &
          "routine can write or read its IDs. Declare one after its name, as: " &
          "`Pair*[K; V] {.typeid: \"pair\".}`"
      )
    ]:
      check build([("bad.nim", header & source)], command = "check") == line  # Type Prefix
