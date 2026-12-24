## Replicate names check of `names.nim` header.
##   Suite holds words split, case and reach of each kind, and each finding named by its rule.
##   Text koch prints, article included, is held in `curator/audit/tests/suites/test_names.nim`.
##   Renames each case and abbreviation asks, and acronyms of name, are held here too.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[declared, entry, names, reports, rules]
import ./sources


const  #  Hold blocks whose names suite reads.
  BLOCKS = """
const TOP = 1
when defined(js):
  let JS_ONLY = 2
else:
  let NATIVE = 3
let
  SECTION = 4
  DEPENDENT = block:
    var inner = 5
    inner
  CALL = run(
    first = 1,
  )
  (LEFT, RIGHT) = (left_value, right_value)
static:
  let in_static = 6
proc run() =
  const local_constant = 7
  when true:
    let in_routine_when = 8
for each in [1]:
  let in_loop = 9
"""
    ## Bind under each kind of block; `when` and bare section open no scope.
  CASES = """
type
  BasisDigits = distinct string
  Shape = object
    side_length: int
  Space = enum
    Base, Anti
const ALGEBRA_DEFAULT = 1
func constructTable(count: int): seq[int] {.compileTime.} =
  let metric_exomorphism = 1
"""
    ## Name every kind in its own case (V.1, V.11), and routine of its verb's kind (V.3).
  CASES_BROKEN = """
type
  basis_digits = distinct string
  Shape = object
    Width: int
  Space = enum
    base, Anti_Side
const lowerGlobal = 1
proc Construct_table(Count: int) =
  let Local_value = 1
"""
    ## Name every kind in case of another kind.
  LETTERS = """
type T = int
const G = 9
let g = 9
proc f[A](m: int, N: int): int =
  let
    n = m
    M = n
  for i in 0 ..< N: discard
  M
"""
    ## Name each kind by one letter, either case.
  PLACEHOLDERS = """
type
  Chiral*[T] = object
  Pair[Key, V] = object
  Comparable = concept a, var B
proc scalar*[I: Basis | Grade](t: typedesc[I]): I = I.low
template borrow(T: typedesc) = discard
func sized[N: static int, Element](x: array[N, Element]) = discard
"""
    ## Declare placeholders in brackets and after `concept`, and parameters holding type.
  BOOLEANS = """
const IS_CONFORMAL = true
type Rule = object
  is_prose: bool
  gated: bool = false
proc setup() =
  var
    found_config = false
    done = false
  let
    ready: bool = check()
    inferred = check()
proc fetch(path: string, as_weight = false, quiet: bool): bool = true
func isMixed(m: int): bool = true
func mixed(m: int): bool = true
func advance(state: var int): bool = true
func contains(s: Set, x: int): bool = true
"""
    ## Declare boolean shown by type or literal, of each kind, and routines returning `bool`.
  NOTATION = """
const 𝟎* = 0
let 𝐦 = 1
var
  𝐧 = 2
  𝐍 = 3
type Plane = object
  𝐀: float
proc wedge(𝐮: int): int =
  let 𝐌 = 𝐮
  𝐌
"""
    ## Spell source's notation at module scope, mutable and not, and as field, parameter and local.
  HEADS = """
proc join(a, b: BasisSigned, operand: Basis, m: Multivector) =
  let (a_flags, b_flags) = (a.basis.toFlags, b.basis.toFlags)
  let (flags_a, flags_b) = (a.basis.toFlags, b.basis.toFlags)
  let
    b_string = $b
    string_b = $b
    a_count = uint(a)
    count_a = uint(a)
    grade_operand = Grade(operand)
    basis_flags = a.basis.toFlags
    flags_basis = toFlags(a.basis)
    digits = operand.toDigits
    flags_scalar_anti = Basis.scalarAnti.toFlags
    m_grade = m.grade.get
    flags_dual = dual[a].toFlags
    flags_masked = toFlags(a, mask)
    flags_sum = toFlags(a + b)
    b_flags_remaining = uint(b)
    m_signed = m.toDigits.toSigned
"""
    ## Declare bindings holding value in another representation, value first and last (V.2).
    ##   Beside them stand values that are no such change: property, lookup, second input and
    ##       compound.
  CHAINS = """
proc keep(c: Basis) =
  let c_dual_flags = c.dual.toFlags
proc behind(c: Basis) =
  let flags_c = c.dual.toFlags
proc prefix(c: Basis) =
  let flags_c = toFlags(dual(c))
proc split(c: Basis) =
  let flags_c = c
    .dual
    .toFlags
proc empty(a: BasisSigned) =
  let flags_a = a.basis().toFlags
proc property(m: Multivector) =
  let
    grade_m_int = m.grade.get.toInt
    int_m = m.grade.get.toInt
proc part(camera: Camera) =
  let point_camera = camera.rig.target.toMultivector
proc unread(c: Basis, camera: Camera) =
  let
    flags_c = c.dual[0].toFlags
    point_camera = camera.eye(0).toMultivector
"""
    ## Chain steps after root, with one name of chain at head and behind it (V.2).
    ##   Steps go by dot, prefix call, empty call and split line.
    ##   Index and call of second input read as no chain.
  SUFFIXES = """
type
  MultivectorOf*[B: static Bases] = object
    elements: array[4, float]
  Multivector* = MultivectorOf[BASES_ALL]
  Bivector* = BivectorOf[BASES_PLANE]
  BivectorOf*[B: static Bases] = object
  ProverOf* = proc (pin: string): Prover {.closure.}
  KvectorOf*[B: static Bases] = object
  VersorOf*[B: static Bases] = object
  Motor* = VersorOf[BASES_MOTOR]
  RotorOf* = object
  Rotor* = RotorOf
  FrameOf*[T] = object
  Frame* = object
  BasesOfGrade* = array[4, Bases]
"""
    ## Declare types closing with `Of` beside alias of their instance, and beside none (V.13).
    ##   Alias stands before type and after it.
    ##   Cases:
    ##     Proc type, and generic alone.
    ##     Alias of other name, and alias of no instance.
    ##     Bare name of other type.
    ##     `Of` inside name.
  MESSAGE_SUFFIX = "type closes with `Of` only where alias of its instance takes its bare name"
    ## Spell sentence of finding of type closing with `Of` (V.13).
  MESSAGE_ROUTINE = "routine closes with `Of` only where it spells generic type"
    ## Spell sentence of finding of routine closing with `Of` (V.3).
  HELP_ABBREVIATION = "; help: spell each word of the name in full"  ## Give help of abbreviation.
  HELP_VERB = "; help: name the action by an imperative verb, and the property by a bare noun"
    ## Give help of banned verb.
  HELP_KIND = "; help: name the routine by the verb of its kind"
    ## Give help of verb of generation.
  HELP_ROUTINE = "; help: drop `Of` from the name of the routine"  ## Give help of routine suffix.
  HELP_SUFFIX = "; help: drop `Of` from the name of the type, or give its bare name to the " &
    "alias of its instance"
    ## Give help of generic suffix.
  HELP_COLLECTION = "; help: name the collection by the plural of its member"
    ## Give help of collection name.
  HELP_CASE = "; help: rename it to the case of its kind"
    ## Give help of case, after name expected.
  HELP_LETTER = "; help: name the placeholder by one capital letter"  ## Give help of placeholder.
  HELP_BOOLEAN = "; help: open the name with `is_`, `as_`, `should_`, `found_` or `has_`"
    ## Give help of boolean.
  HELP_PREDICATE = "; help: name the predicate `is…` in camel case"  ## Give help of predicate.
  HELP_NOTATION = "; help: give the global the case of its kind, or make it immutable"
    ## Give help of mutable global in notation.
  HELP_HEAD = "; help: lead the name with the value that it holds"  ## Give help of representation.
  HELP_GLOBAL = "; help: give the global a word that no type takes"  ## Give help of global word.
  HELP_TABLE = "; help: name the table `lut_<value>_by_<key>`"  ## Give help of lookup table.


func names(source: string): seq[string] =
  ## Read declared names of source, in order.
  source.declarations.mapIt(it.name)


func breaches(source: string): seq[(Rule, string)] =
  ## Read rule and message of each finding names check reports on source, with no exemption.
  checkNames("x.nim", source, []).mapIt (it.rule, it.brief)


func messages(source: string): seq[string] =
  ## Read message of each finding names check reports on source, with no exemption.
  checkNames("x.nim", source, []).mapIt(it.brief)


func breachesId(source: string): seq[(string, string)] =
  ## Read id of rule and message of each finding names check reports on source.
  ##   Read them as output prints them, with no exemption.
  checkNames("x.nim", source, []).mapIt (it.rule.id, it.brief)


func reachIn(source, name: string): Reach =
  ## Read reach of first declaration of name in source.
  source.declarations.filterIt(it.name == name)[0].reach



suite "Names":
  test "words split at underscore and case change":
    check "lut_grade_by_basis".words == @["lut", "grade", "by", "basis"]
    check "wedgeAnti".words == @["wedge", "Anti"]
    check "JSONData".words == @["JSON", "Data"]
    check "toJSON".words == @["to", "JSON"]
    check "rga4d".words == @["rga4d"]
    check "DIRECTORY_SDL3".words == @["DIRECTORY", "SDL3"]


  test "V.6 V.3 V.5 V.10 abbreviation, verb, lookup and global findings, and no acronym":
    let found = checkNames("x.nim", SOURCE, []).mapIt((it.rule, it.brief))
    check (Rule.Abbreviation, "name coins abbreviation; got `dir_hint`; expect `directory`" &
      HELP_ABBREVIATION) in
        found  # V.6
    check (Rule.Abbreviation, "name coins abbreviation; got `tmp_count`; expect `temporary`" &
      HELP_ABBREVIATION) in
        found  # V.6
    for (full, name) in [("buffer", "buf"), ("error", "err"), ("destination", "dest"),
                         ("arguments", "args")]:
      check (Rule.Abbreviation, "name coins abbreviation; got `" & name & "`; expect `" &
        full & "`" & HELP_ABBREVIATION) in found  # V.6
    check (Rule.VerbAction, "action is imperative verb and property is bare noun; got " &
      "`getGrade`" & HELP_VERB) in found  # V.3
    check (Rule.WordGlobal, "global never shares its word with type; got `ALGEBRA`" &
      HELP_GLOBAL) in
        found  # V.10, shares word with type `Algebra`
    check not found.anyIt("JSON" in it[1])  # V.9 needs glossary, so it is caller's
    check not found.anyIt("`lut`" in it[1])  # jargon
    check not found.anyIt("constructTable" in it[1])
    check (Rule.CaseName, "global is `SCREAMING_SNAKE_CASE`; got `tmp_count`; expect " &
      "`TEMPORARY_COUNT`" & HELP_CASE) in found  # V.1
    check found.len == 9  # V.1, V.3, V.6, V.10: each break once
    check "func toJSON() = discard\nfunc parseJson() = discard\n".breaches.len == 0  # V.9 caller's
    check "const LUT_GRADE = 1\n".breaches ==
        @[(Rule.TableLookup, "lookup table reads `lut_<value>_by_<key>`; got `LUT_GRADE`" &
          HELP_TABLE)]
    check "const LUT_GRADE_BY_BASIS = 1\n".breaches.len == 0  # V.5
    check "proc get*(x: int) = x\n".breaches.len == 0  # one word is noun
    check "proc f(ctx: int) = discard\n".breaches.len == 1  # V.6, exempt word aside
    check checkNames("x.nim", "proc f(ctx: int) = discard\n", ["ctx"]).len == 0  # glossary admits


  test "V.3 verb of generation fixes kind of routine, and kind never fixes verb":
    # Every keyword, compile time and return under every verb, so each kind meets each verb.
    const
      keywords = ["func", "proc", "macro", "template", "iterator", "converter", "method"]
      types_return = ["", "NimNode", "untyped", "seq[int]"]
      verbs = ["construct", "define", "emit", "build"]
    var count = 0
    for keyword in keywords:
      for is_compile_time in [false, true]:
        for type_return in types_return:
          for verb in verbs:
            let
              source = keyword & " " & verb & "Table(count: int)" &
                (if type_return.len > 0: ": " & type_return else: "") &
                (if is_compile_time: " {.compileTime.}" else: "") & " = discard\n"
              is_kind =
                case verb
                of "construct": keyword in ["func", "proc"] and is_compile_time and
                  type_return.len > 0
                of "define": keyword == "macro"
                of "emit": keyword in ["func", "proc"] and type_return == "NimNode"
                else: true
            check source.breaches.countIt(it[0] == Rule.VerbAction) == ord(not is_kind)
            inc count
    check count == keywords.len * 2 * types_return.len * verbs.len  # domain enumerated whole
    check "proc constructSeeds(scene: var Scene) = discard\n".breaches == @[(Rule.VerbAction,
      "`construct…` names compile-time routine returning data structure; got " &
      "`proc constructSeeds`" & HELP_KIND)]  # rga_visualiser
    check "template defineKind(name: untyped) = discard\n".breaches == @[(Rule.VerbAction,
      "`define…` names macro; got `template defineKind`" & HELP_KIND)]  # pga_benchmark
    check "macro emitCatalogue(): untyped = discard\n".breaches == @[(Rule.VerbAction,
      "`emit…` names compile-time routine returning syntax tree, never macro; got " &
      "`macro emitCatalogue`" & HELP_KIND)]  # pga_benchmark
    check "macro importSuites(): untyped = discard\n".breaches.len == 0  # kind fixes no verb
    check "func nodeSum(terms: seq[Term]): NimNode = discard\n".breaches.len == 0
    check "proc emit() = discard\n".breaches.len == 0  # one word, no verb of generation


  test "V.3 routine nested where compile time alone runs it is compile-time, pragma or none":
    # Found in PGA library at `3d9696e`: `pga/multivectors.nim` nests routines in
    #     `macro defineMultivectors`, with no pragma of own.
    #   Routines are `constructLutKvector` (39) and `constructVectorParity` (44).
    const
      routine = "func constructLut(): set[int] = discard\n"  #  Hold routine read under each opener.
      sources = [
        ("macro defineKinds(): untyped =\n  " & routine, true),
        ("static:\n  " & routine, true),
        ("func constructAll(): seq[int] {.compileTime.} =\n  " & routine, true),
        ("macro defineKinds(): untyped =\n  func collect(): int =\n    " & routine, true),
        ("proc run() =\n  " & routine, false),
        ("template declareAll() =\n  " & routine, false),
        ("macro defineKinds(): untyped = discard\n" & routine, false),
        (routine, false),
      ]
        ## Pair source with whether compile time alone runs `constructLut`.
        ##   Compile time alone runs it under macro, `static:`, `compileTime` routine and two deep.
        ##   It does not under `proc` or template, after macro closes, or alone.
    for (source, is_compile_time) in sources:
      check source.breaches.countIt("`func constructLut`" in it[1]) == ord(not is_compile_time)


  test "V.3 routine never closes with `Of`, but where its words after verb spell generic type":
    # Case held (#649): `gradeOf`, which V.3 names, and `headOf`, nested in `func` at
    #     `contributor/ronri/pga_benchmark/src/pga_benchmark/definitions.nim:184`.
    #   Case held too: `toMultivectorOf`, which V.3 keeps, since it spells `MultivectorOf` (V.13).
    #   Domain: every keyword under each first word, verb taking type and other word.
    #     Each takes none, one or two words between it and `Of`.
    const
      keywords = ["func", "proc", "macro", "template", "iterator", "converter", "method"]
      firsts = ["to", "init", "emit", "construct", "define", "grade", "find"]
      middles = ["", "Multivector", "MultivectorAnti"]
      verbs_type = ["to", "init", "emit", "construct", "define"]
    var count = 0
    for keyword in keywords:
      for first in firsts:
        for middle in middles:
          let
            name = first & middle & "Of"
            found = ("routine-suffix", MESSAGE_ROUTINE & "; got `" & name & "`" & HELP_ROUTINE)
            is_spelled = first in verbs_type and middle.len > 0
          check (keyword & " " & name & "() = discard\n").breachesId.count(found) ==
              ord(not is_spelled)  # V.3, V.13
          inc count
    check count == keywords.len * firsts.len * middles.len  # domain enumerated whole
    check "func gradeOf(m: Multivector): Grade = m.grade\n".breachesId ==
        @[("routine-suffix", MESSAGE_ROUTINE & "; got `gradeOf`" & HELP_ROUTINE)]  # V.3
    const nested = "func resolve(definition: Definition): string =\n" &
        "  func headOf(definition: Definition): string = definition.name\n" &
        "  definition.headOf\n"
    check nested.breachesId ==
      @[("routine-suffix", MESSAGE_ROUTINE & "; got `headOf`" & HELP_ROUTINE)]  # V.3
    check ("func toMultivectorOf*[B: static Bases](m: Multivector): MultivectorOf[B] =\n" &
        "  discard\n").breachesId.len == 0  # V.3, V.13
    check "func basesOfGrade(grade: Grade): Bases {.compileTime.} = discard\n".breachesId.len ==
        0  # `Of` inside name is no last word
    check "proc grade_of() = discard\n".breachesId.mapIt(it[0]) == @["routine-suffix", "name-case"]
    check "proc newMeshOf() = discard\n".breachesId.mapIt(it[0]) ==
        @["action-verb", "routine-suffix"]  # V.3, banned verb and `Of` each own rule
    check "proc `Of`() = discard\n".breachesId.len == 0  # operator is no name


  test "V.13 type closes with `Of` only where alias of its instance takes its bare name":
    # Case held (#649): `ProverOf* = proc (pin: string): Prover {.closure.}`, beside no alias.
    #   It stood at `curator/knoller/src/knoller/compilers.nim` until #653 named it `ProversPin`.
    #   Domain:
    #     Generic with alias of instance after and before it.
    #     Proc type, generic, alias of other name, alias of no instance and bare name of other type.
    #     `Of` inside name.
    check SUFFIXES.breachesId == ["ProverOf", "KvectorOf", "VersorOf", "RotorOf", "FrameOf"].mapIt(
      ("generic-suffix", MESSAGE_SUFFIX & "; got `" & it & "`" & HELP_SUFFIX),
    )  # V.13
    check "type ProverOf* = proc (pin: string): Prover {.closure.}\n".breachesId ==
        @[("generic-suffix", MESSAGE_SUFFIX & "; got `ProverOf`" & HELP_SUFFIX)]  # V.13
    check "type\n  Pair_of[T] = object\n".breachesId.mapIt(it[0]) ==
        @["generic-suffix", "name-case"]  # V.1, V.13, word read without case
    check "type Of = object\n".breachesId.len == 0  # one word closes nothing


  test "V.6 collection type takes plural of its member, never member and word for form":
    # Case held (#649): `MeshSet* = object`, holding every record kind one frame draws.
    #   It stood beside `Mesh* = object` at
    #       `contributor/ronri/pga_visualiser/src/rga_visualiser/mesh.nim:452`.
    #   V.6 names it `Meshes`.
    #   Domain: each word for form of V.6, after:
    #     Member file declares.
    #     Plural (`BasesSet` beside `Basis`).
    #     Member file declares none.
    #   Domain holds too:
    #     Word for form outside V.6.
    #     Plural.
    #     Plural file declares as collection type, by each opening of its value, or as other alias.
    const forms = ["Set", "Seq", "Array", "Table"]
    for form in forms:
      let source = "type\n  Mesh* = object\n  Basis = enum\n    E0, E1\n  Mesh" & form &
          "* = object\n  Bases" & form & " = object\n  Ribbon" & form & " = object\n"
      check source.breachesId == @[(
        "collection-name",
        "collection type takes plural of its member `Mesh`; got `Mesh" & form & "`" &
          HELP_COLLECTION,
      )]  # V.6; `Bases…` is plural, `Ribbon…` member file declares none
    check "type\n  Mesh = object\n  MeshList = seq[Mesh]\n  Meshes = seq[Mesh]\n".breachesId.len ==
        0  # V.6, `List` names no form of V.6
    check "type\n  Basis = enum\n    E0\n  BasisSet = set[Basis]\n".breachesId == @[(
      "collection-name", "collection type takes plural of its member `Basis`; got `BasisSet`" &
        HELP_COLLECTION
    )]  # V.6, `Bases`
    for opening in ["set[", "seq[", "array[4, ", "Table[string, ", "OrderedTable[string, ",
                    "HashSet[", "CountTable["]:
      check ("type\n  Basis = enum\n    E0\n  Bases = " & opening & "Basis]\n" &
          "  BasesSet = HashSet[Bases]\n").breachesId.len == 0  # V.6, member is collection
    check "type\n  Bases = Grades\n  BasesSet = HashSet[Bases]\n".breachesId == @[(
      "collection-name", "collection type takes plural of its member `Bases`; got `BasesSet`" &
        HELP_COLLECTION
    )]  # V.6, alias of other alias reads as no collection


  test "foreign binding keeps library's name, and its parameters are read":
    const foreign = "proc getError*(): cstring {.importc: \"SDL_GetError\".}\n" &
        "proc glGetString*(name: GLenum, buf: pointer) {.importc, dynlib: \"GL\".}\n" &
        "proc getShaderiv*(shader: Uint)\n  {.importc: \"glGetShaderiv\", header: H.}\n"
    let found = foreign.messages
    check not found.anyIt("getError" in it) and not found.anyIt("glGetString" in it)
    check not found.anyIt("getShaderiv" in it)  # pragma on its own line
    check found.anyIt("got `buf`" in it)  # parameter is ours
    check "getError" notin foreign.names and "buf" in foreign.names


  test "routine carrying any foreign mark among its pragmas keeps its name, and no other does":
    # Case held: marks stood three times, apart (#557).
    #   `MARKS_FOREIGN` of `curator/audit` names, and `FOREIGN_PRAGMAS` here, matched as substrings
    #       of signature.
    #   `{.importobjc.}` was read as ours, and parameter `dynlib_path` made routine foreign.
    #   Domain is each pragma of one list, among pragmas of routine.
    #     Domain holds each name beside them that holds one too.
    #     Nim compares pragma without case past its first letter, so `exportC` marks too.
    for mark in ["dynlib", "exportc", "exportcpp", "extern", "header", "importc", "importcpp",
                 "importjs", "importobjc", "exportC", "import_cpp"]:
      check ("proc getView*() {." & mark & ": \"view\".}\n").breaches.len == 0  # library's name
      check "getView" notin ("proc getView*() {.inline, " & mark & ".}\n").names
    check "proc getValue(dynlib_path: string) = discard\n".breaches.mapIt(it[0]) ==
        @[Rule.VerbAction]  # parameter named like mark marks nothing
    check "proc getHeader*(header: string) = discard\n".breaches.mapIt(it[0]) == @[Rule.VerbAction]


  test "word spelled like foreign mark outside pragma holds back no rename":
    # Case held: probe of reviewer, whose parameter `dynLib` kept `Load_it` for hand.
    # Domain: parameter, field and value spelled so, and parameter inside signature of three lines.
    for (source, name) in [
      ("proc Load_it(dynLib: string): string = dynLib\n", "Load_it"),
      ("proc Load_it(\n  dyn_lib: string\n): string = dyn_lib\n", "Load_it"),
      ("type Handle = object\n  dynLib: string\n", "dynLib"),
      ("proc f() =\n  let Shown = header(2)\n", "Shown"),
      ("{.pragma: api, inline.}\nproc Load_it(): cint {.api.} = 1\n", "Load_it"),
    ]:
      check source.renamesCase([]).filterIt(it.name == name).mapIt(it.refusal) == @[""]
    for source in [
      "proc Load_it(path: string): string {.importc,\n  header: H.}\n",
      "type Handle {.importc.} = object\n  dynLib: string\n",
      "type Handle = ref object of JsRoot\n  dynLib: cstring\n",
      "{.pragma: api, exportc.}\nproc Load_it(): cint {.api.} = 1\n",
      "{.pragma: api,\n  exportc: \"$1\".}\nproc Load_it(): cint {.inline, a_pi.} = 1\n",
    ]:
      check source.renamesCase([]).allIt(it.refusal.len > 0)  # mark still holds name


  test "reach is global under blocks opening no scope, and local under any other":
    for name in ["TOP", "JS_ONLY", "NATIVE", "SECTION", "DEPENDENT", "CALL", "LEFT", "RIGHT"]:
      check BLOCKS.reachIn(name) == Reach.Global  # V.1
    for name in ["inner", "in_static", "local_constant", "in_routine_when", "each", "in_loop"]:
      check BLOCKS.reachIn(name) == Reach.Local  # V.1
    check "first" notin BLOCKS.names  # argument continuing value is no binding
    check "right_value" notin BLOCKS.names  # value side is never name
    check BLOCKS.breaches.len == 0  # V.1


  test "V.10 binding of entry block takes no names finding, case unjudged":
    for name in ["verb", "path", "shown", "error"]:
      check ENTRY_BINDS.reachIn(name) == Reach.Entry  # V.10
    check ENTRY_BINDS.reachIn("inside") == Reach.Local  # V.10, routine is local
    check ENTRY_BINDS.reachIn("helper_local") == Reach.Local  # V.10, routine inside block
    check ENTRY_BINDS.reachIn("SHARED") == Reach.Global  # V.10, other branch of `when`
    check ENTRY_BINDS.breaches.len == 0  # V.10, entry block's own rule reports them
    check checkBlockEntry("x.nim", ENTRY_BINDS).len == 4  # V.10, one rule, one finding each
    check "when isMainModule:\n  let VERB = paramStr(1)\n".breaches.len == 0  # case unjudged
    check "when isMainModule:\n  let tmp = 1\n".breaches.mapIt(it[0]) == @[Rule.Abbreviation]


  test "V.1 V.11 case follows kind of name":
    check CASES.breaches.len == 0  # V.1, V.11
    let found = CASES_BROKEN.breaches
    check found.len == 8  # V.1, V.11
    for finding in [
      (Rule.CaseName, "type is `PascalCase`; got `basis_digits`; expect `BasisDigits`" & HELP_CASE),
      (Rule.CaseName, "field is `snake_case`; got `Width`; expect `width`" & HELP_CASE),
      (Rule.CaseMember, "member is `PascalCase`; got `base`; expect `Base`" & HELP_CASE),
      (Rule.CaseMember, "member is `PascalCase`; got `Anti_Side`; expect `AntiSide`" & HELP_CASE),
      (Rule.CaseName, "global is `SCREAMING_SNAKE_CASE`; got `lowerGlobal`; expect " &
        "`LOWER_GLOBAL`" & HELP_CASE),
      (Rule.CaseName, "routine is `lowerCamelCase`; got `Construct_table`; expect " &
        "`constructTable`" & HELP_CASE),
      (Rule.CaseName, "parameter is `snake_case`; got `Count`; expect `count`" & HELP_CASE),
      (Rule.CaseName, "local is `snake_case`; got `Local_value`; expect `local_value`" & HELP_CASE),
    ]:
      check finding in found
    check (Rule.CaseMember, "member is `PascalCase`; got `Str_Raw`; expect `StrRaw`" & HELP_CASE) in
      OPERATORS.breaches


  test "V.1 one letter fits by its own case, and capital local is finding":
    # Architect's ruling: plain ASCII is no notation, so `N` and `M` take local case.
    check LETTERS.breaches == @[
      (Rule.CaseName, "global is `SCREAMING_SNAKE_CASE`; got `g`; expect `G`" & HELP_CASE),
      (Rule.CaseName, "parameter is `snake_case`; got `N`; expect `n`" & HELP_CASE),
      (Rule.CaseName, "local is `snake_case`; got `M`; expect `m`" & HELP_CASE),
    ]  # V.1, V.6


  test "V.12 placeholder is one capital letter, and parameter of `typedesc[I]` is snake":
    # Architect's ruling (#443): `typedesc[I]` keeps rule of parameter (V.1), since `I` is its
    #     placeholder.
    check PLACEHOLDERS.breaches == @[
      (Rule.LetterPlaceholder, "placeholder is one capital letter; got `Key`" & HELP_LETTER),
      (Rule.LetterPlaceholder, "placeholder is one capital letter; got `a`" & HELP_LETTER),
      (Rule.LetterPlaceholder, "placeholder is one capital letter; got `Element`" & HELP_LETTER),
    ]  # V.1, V.12; `T: typedesc` passes, since ruling of #443 moved it to placeholder's letter
    check PLACEHOLDERS.declarations.filterIt(it.name == "t")[0].kind == KindName.Parameter


  test "V.12 generic parameter is one capital letter, and no rename touches it":
    # Ruling of #443: parameter of type `typedesc` alone stands for any type, as generic does.
    #   So it takes placeholder's letter and no other form.
    for name in ["T", "K"]:
      for source in [
        "template timeKind(" & name & ": typedesc, label: string) =\n  discard\n",
        "proc sample(count: int; " & name & ": typedesc): int = count\n",
        "func pick(" & name & ", U: type) = discard\n",
        "macro emit(" & name & ": typeDesc = int) = discard\n",
      ]:
        check source.breaches.len == 0  # V.12
        check renamesCase(source, []).len == 0  # V.12, no rename of case
        check renamesAbbreviation(source, []).len == 0  # V.6, no rename of abbreviation either
    for name in ["kind", "kind_basis", "t", "Kind", "kindBasis", "KIND"]:
      let
        source = "template timeKind(" & name & ": typedesc) = discard\n"
        stated = "parameter of type `typedesc` alone is one capital letter; got `" & name & "`" &
          HELP_LETTER
      check source.breaches == @[(Rule.LetterPlaceholder, stated)]  # V.12, snake as well
      check renamesCase(source, []).len == 0  # V.12, letter is choice, so hand renames it
    const pick = "func pick[I: Grade](T: typedesc[I]): I = I.low\n"
    check pick.breaches ==
      @[(Rule.CaseName, "parameter is `snake_case`; got `T`; expect `t`" & HELP_CASE)]  # V.1
    check renamesCase(pick, []).mapIt((it.name, it.renamed)) == @[("T", "t")]  # V.1
    check pick.replace("(T:", "(t:").breaches.len == 0  # V.1, `I` is placeholder (V.12)
    check Declared(kind: KindName.Parameter, is_generic: true).casing == Casing.Letter  # V.12
    check Declared(name: "kind", kind: KindName.Parameter, is_generic: true).isMiscased  # V.12
    check not Declared(name: "K", kind: KindName.Parameter, is_generic: true).isMiscased  # V.12


  test "V.4 boolean is proposition or mode, and predicate func is `is…`":
    let found = BOOLEANS.breaches
    for name in ["gated", "done", "ready", "quiet"]:
      check (Rule.NameBoolean, "boolean opens `is_`, `as_`, `should_`, `found_` or `has_`; got `" &
        name & "`" & HELP_BOOLEAN) in found  # V.4
    check (Rule.NameBoolean, "predicate `func` is `is…` in camel case; got `mixed`" &
      HELP_PREDICATE) in found
    check "func ready(run = proc (): var int = pick()): bool = run() > 0\n".breaches.anyIt(
      it[0] == Rule.NameBoolean
    )  # V.4: `var` of default is written by no caller
    check found.len == 5  # V.4: `proc`, `func` writing `var`, and `contains` are unread
    check "inferred" in BOOLEANS.names and not found.anyIt("inferred" in it[1])  # value unread
    check PREFIXES_BOOLEAN.allIt(("proc run() =\n  let " & it & "_set = true\n").breaches.len == 0)


  test "III.5 notation holds over case at any scope, but at module scope only for immutable global":
    # Variable takes source's notation (`𝐀`, `𝐮`, `𝐌` pass); mutable global never does.
    check NOTATION.breaches == @[
      (Rule.Notation, "notation holds over case only for immutable global; got `𝐧`" &
        HELP_NOTATION),
      (Rule.Notation, "notation holds over case only for immutable global; got `𝐍`" &
        HELP_NOTATION),
    ]  # III.5
    check "𝐦".isNotation and not "m".isNotation  # III.5
    check "𝐌".isCased(Casing.Screaming) and not "𝐌".isCased(Casing.Snake)  # III.5
    check "𝐮".isCased(Casing.Snake) and "𝟎".isCased(Casing.Screaming)  # III.5
    check "Δt".isCased(Casing.Pascal) and not "δt".isCased(Casing.Pascal)  # III.5


  test "casing follows kind and reach":
    check Declared(kind: KindName.Binding, reach: Reach.Global).casing == Casing.Screaming
    check Declared(kind: KindName.Binding, reach: Reach.Local).casing == Casing.Snake
    check Declared(kind: KindName.Member).casing == Casing.Pascal  # V.11
    check Declared(kind: KindName.Placeholder).casing == Casing.Letter  # V.12
    check "isMixed".isCased(Casing.Camel) and not "is_mixed".isCased(Casing.Camel)  # V.1
    check "E1".isCased(Casing.Pascal) and "x2".isCased(Casing.Snake)  # V.1, digits carry none
    check Declared(name: "Width", kind: KindName.Field).isMiscased  # V.1
    check not Declared(name: "VERB", kind: KindName.Binding, reach: Reach.Entry).isMiscased
    check not Declared(name: "𝐌", kind: KindName.Binding, reach: Reach.Local).isMiscased


  test "name that template substitutes declares nothing of that name":
    # `type name = object` inside `template declareKind(name: untyped)` declares parameter's
    #     argument at expansion (P05 of `pga_benchmark`).
    #   It never declares type `name`.
    const substituted =
        "template declareKind(name: untyped; count: static int) =\n" &
        "  type name = object\n" &
        "    elements: array[count, float]\n" &
        "  let name_value = count\n"
    check substituted.breaches.len == 0  # V.1
    check substituted.declarations.filterIt(it.name == "name").mapIt(it.kind) ==
        @[KindName.Parameter]  # template parameter alone, no type
    check "elements" in substituted.names and "name_value" in substituted.names


  test "V.6 abbreviation is spelled out word by word, case kept, exempt words aside":
    check "ctx".respelled([]) == "context"
    check "tmpDir".respelled([]) == "temporaryDirectory"
    check "Cfg".respelled([]) == "Configuration"
    check "CFG_PATH".respelled([]) == "CONFIGURATION_PATH"
    check "dir_hint".respelled([]) == "directory_hint"
    check "dirs".respelled([]) == "dirs"  # plural is other word, outside table
    check "ctx".respelled(["ctx"]) == "ctx"  # glossary admits it
    check "src_dir".respelled([]) == "src_directory"  # jargon of V.6 stays


  test "V.1 and V.11 case is spelled word by word, and spelling it again changes nothing":
    check "localValue".cased(Casing.Snake) == "local_value"  # V.1
    check "LOCAL_VALUE".cased(Casing.Snake) == "local_value"  # V.1
    check "N".cased(Casing.Snake) == "n"  # V.1
    check "Construct_table".cased(Casing.Camel) == "constructTable"  # V.1
    check "DO_THING".cased(Casing.Camel) == "doThing"  # V.1
    check "basis_digits".cased(Casing.Pascal) == "BasisDigits"  # V.1
    check "base".cased(Casing.Pascal) == "Base"  # V.11
    check "lastX".cased(Casing.Screaming) == "LAST_X"  # V.1
    check "parse_JSON".cased(Casing.Camel) == "parseJSON"  # V.9, acronym kept
    check "Key".cased(Casing.Letter) == "Key"  # V.12, initial is choice
    for name in ["localValue", "LOCAL_VALUE", "Construct_table", "basis_digits", "lastX", "E1",
                 "vec3Norm", "N", "anti_Side", "toJSON"]:
      for casing in [Casing.Pascal, Casing.Camel, Casing.Snake, Casing.Screaming]:
        let spelled = name.cased(casing)
        check spelled.isCased(casing)  # V.1
        check spelled.cased(casing) == spelled  # V.1, idempotent


  test "line of each finding is line of its declaration":
    check checkNames("x.nim", "const A = 1\nproc getX() = discard\n", []).mapIt(it.line) == @[2]
    check checkNames("x.nim", CASES_BROKEN, []).mapIt(it.line) == @[2, 4, 6, 6, 7, 8, 8, 9]


  test "acronyms are capital runs inside camel or Pascal names":
    check "toJSON".acronyms == @["JSON"]
    check "SDL3Window".acronyms == @["SDL3"]
    check "Chiral".acronyms.len == 0 and "isMixed".acronyms.len == 0
    check "DIRECTORY_SDL3".acronyms.len == 0  # screaming holds by reading
    check "pga_visualiser".acronyms.len == 0


  test "V.6 rename target is each declaration check reports, at its name's column":
    let
      source = "proc f(ctx: int, b: int) =\n  let tmp = ctx\n  echo tmp\n"
      renames = renamesAbbreviation(source, [])
    check renames == @[(1, 7, "ctx", "context"), (2, 6, "tmp", "temporary")]
    check checkNames("a.nim", source, JARGON).len == renames.len  # check reads same set


  test "V.2 name holding value in another representation leads with that value":
    check HEADS.messages == @[
      "name holding value in another representation leads with a name of its chain, `a` or " &
        "`basis`; got `flags_a`" & HELP_HEAD,
      "name holding value in another representation leads with a name of its chain, `b` or " &
        "`basis`; got `flags_b`" & HELP_HEAD,
      "name holding `b` in another representation leads with `b`; got `string_b`" & HELP_HEAD,
      "name holding `a` in another representation leads with `a`; got `count_a`" & HELP_HEAD,
      "name holding `operand` in another representation leads with `operand`; got " &
        "`grade_operand`" & HELP_HEAD,
      "name holding value in another representation leads with a name of its chain, `a` or " &
        "`basis`; got `flags_basis`" & HELP_HEAD,
      "name holding `scalarAnti` in another representation leads with `scalarAnti`; got " &
        "`flags_scalar_anti`" & HELP_HEAD,
    ]
    check HEADS.breaches.allIt(it[0] == Rule.HeadRepresentation)
    check HEADS.declarations.filterIt(it.namesLater.len > 0).mapIt(it.line) ==
      @[3, 3, 6, 8, 9, 11, 13]  # line of each binding


  test "V.2 change of representation is `$`, `to<Target>` or type conversion over one chain":
    check "a.basis.toFlags".namesConverted == @["a", "basis"]  # root, then field
    for name in TYPES_SYSTEM:
      checkpoint name  # `culong` and `Natural` convert as `uint` does (#1646)
      check (name & "(b)").namesConverted == @["b"]
    check "$b".namesConverted == @["b"]
    check "a.toFlags()".namesConverted == @["a"]
    check "Grade(x.toFlags)".namesConverted == @["x"]  # conversion over conversion
    check "Basis.scalarAnti.toFlags".namesConverted == @["scalarAnti"]  # type is no value
    check "m.grade.get".namesConverted.len == 0  # property
    check "dual[c].toFlags".namesConverted.len == 0  # lookup, which no name holds
    check "toFlags(a, mask)".namesConverted.len == 0  # second input
    check "toFlags(a + b)".namesConverted.len == 0  # compound
    check "2.toFloat".namesConverted.len == 0  # literal
    check "toFlags(dual(c))".namesConverted == @["c", "dual"]  # prefix call, as `c.dual`
    check "a.basis().toFlags".namesConverted == @["a", "basis"]  # empty call, as `a.basis`
    check "$(m.basis)".namesConverted == @["m", "basis"]
    check "m.grade.get.toInt".namesConverted == @["m", "grade", "get"]
    check "uint(a.basis.toFlags.countSetBits)".namesConverted == @["a", "basis", "countSetBits"]
    check "c.dual[0].toFlags".namesConverted.len == 0  # index
    check "camera.eye(0).toMultivector".namesConverted.len == 0  # call of second input


  test "V.2 name of chain leads, through dot, prefix call, empty call and split line":
    check CHAINS.messages == @[
      "name holding value in another representation leads with a name of its chain, `c` or " &
        "`dual`; got `flags_c`" & HELP_HEAD,
      "name holding value in another representation leads with a name of its chain, `c` or " &
        "`dual`; got `flags_c`" & HELP_HEAD,
      "name holding value in another representation leads with a name of its chain, `c` or " &
        "`dual`; got `flags_c`" & HELP_HEAD,
      "name holding value in another representation leads with a name of its chain, `a` or " &
        "`basis`; got `flags_a`" & HELP_HEAD,
      "name holding value in another representation leads with a name of its chain, `m`, " &
        "`grade` or `get`; got `int_m`" & HELP_HEAD,
      "name holding value in another representation leads with a name of its chain, `camera`, " &
        "`rig` or `target`; got `point_camera`" & HELP_HEAD,
    ]  # behind, prefix, split, empty, property, part; keep and grade first pass, unread silent
    check CHAINS.declarations.filterIt(it.namesLater.len > 0).mapIt(it.line) ==
      @[4, 6, 8, 12, 16, 18]


  test "tuple binding declares names before `=` alone, never global its value names":
    const binding = "let (source, destination) = (paths[i], DIR_FONTS / face)\n"
    check binding.declarations.mapIt(it.name) == @["source", "destination"]  # V.6
    check renamesAbbreviation(binding, []).len == 0  # V.6, `DIR_FONTS` is use, never declaration


  test "V.1 and V.11 rename target is each case finding, and refusal names what fix cannot prove":
    let renames = renamesCase(CASES_BROKEN, [])
    check renames.len == checkNames("x.nim", CASES_BROKEN, []).len  # V.1, V.11: same set
    check renames.mapIt((it.name, it.renamed, it.rule)) == @[
      ("basis_digits", "BasisDigits", Rule.CaseName),
      ("Width", "width", Rule.CaseName),
      ("base", "Base", Rule.CaseMember),
      ("Anti_Side", "AntiSide", Rule.CaseMember),
      ("lowerGlobal", "LOWER_GLOBAL", Rule.CaseName),
      ("Count", "count", Rule.CaseName),
      ("Construct_table", "constructTable", Rule.CaseName),
      ("Local_value", "local_value", Rule.CaseName),
    ]  # V.1, V.11
    check renames.filterIt(it.refusal.len > 0).mapIt(it.refusal) == @[
      "`$` of member reads its name", "`$` of member reads its name"]  # V.11
    check renames[5].line == 8 and renames[5].column == 21  # parameter's own token
    const local = "proc run() =\n  const WIDE = 2\n  let TMP_DIR = \"a\"\n" &
        "when isMainModule:\n  let VERB = paramStr(1)\n"
    check renamesCase(local, []).mapIt((it.renamed, it.is_local)) == @[
      ("wide", true), ("temporary_directory", true), ("verb", true)
    ]  # V.1, V.6; entry binding takes case of local, where fix moves it (V.10)
    const foreign = "type Def {.importc: \"b3Def\".} = object\n  enableSleep {.importc.}: bool\n" &
        "var counter {.exportc.}: cint\nproc pushAt(Body_id: cint) {.importc: \"b3Push\".}\n" &
        "type Side = enum\n  left = \"left\", Right\nproc Count(Count: int) = discard\n" &
        "proc do_x_y() = discard\nproc f[Key](k: Key) = discard\n"
    check renamesCase(foreign, []).mapIt((it.name, it.refusal)) == @[
      ("enableSleep", "foreign code reads name through `importc`"),
      ("counter", "foreign code reads name through `exportc`"),
      ("Body_id", ""),  # parameter crosses by place
      ("left", ""),  # member carries own string
      ("Count", "line declares `Count` twice"),
      ("Count", "line declares `Count` twice"),
      ("do_x_y", "`doXY` reads `XY` as acronym"),
    ]  # V.1, V.11; placeholder `Key` (V.12) has no rename
    check renamesCase("when isMainModule:\n  var COUNT {.global.} = 0\n", []).len == 0  # V.10
    const node = "type Node = ref object of JsRoot\n  Child_count: int\n"
    check renamesCase(node, []).mapIt((it.name, it.refusal)) ==
      @[("Child_count", "foreign code reads name through `JsRoot`")]  # root of JavaScript object


  test "case rename refused for its new name itself clashes, and one refused for its site does not":
    # Case of critic of fixes of #1137 (#1138):
    #   New name reading as acronym, or naming routine of entry block, was refused.
    #     Yet its finding expected that new name.
    # Domain: each refusal of new name itself, beside refusal of site that holds old one.
    const source = "proc do_x_y() = discard\nvar counter {.exportc.}: cint\n" &
      "when isMainModule:\n  let MAIN = 1\n  echo MAIN\n"
    check renamesCase(source, []).mapIt((it.name, it.refusal.len > 0, it.is_clash)) ==
      @[("do_x_y", true, true), ("counter", true, false), ("MAIN", true, true)]
