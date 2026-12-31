# Nim Expression Guide

Use this guide beside the Coding Constitution where the output language is Nim. The
constitution owns the policy for design, naming, documentation, cost, layout and tests. This
guide owns only what is specific to Nim: the choice of construct, pragma discipline, the
idioms, and what each backend does with a value. Where the two overlap, the constitution
wins. `EXAMPLES.md` holds longer worked examples, which both documents point into.

## 1. Construct selection

Map the callable ladder of the constitution onto `func → proc → iterator → template → macro`,
and its binding ladder onto `const → let → var`. Escalate only on need.

- `when isMainModule:` is the entry block that V.10 names. `when` opens no scope, so the block
  holds no binding. Code that binds goes in `proc main`, and the block calls it, as
  `quit main()` or `main()`. Nim compares an identifier by its first letter exactly, and the
  rest without case or underscore. So `ALGEBRA` and `Algebra` are one name, and V.10 keeps them
  apart with a qualifier.
- `func` is the default for a deterministic transformation of a value.
- `proc` only for an effect beyond its parameters, or for randomness. A `func` may take a
  `var` parameter, because `strictFuncs` does not count a write to it as a side effect. A lock,
  a wait and a signal are effects all the same, since another thread sees each one. A `ref` or
  `ptr` parameter keeps a routine a `proc`, since another holder or thread can change its object
  during the call.
- Where both mutable and immutable access matter, define an overload pair of `func`s, because
  a `func` may take a `var` parameter. Raw access into storage becomes a `template` pair only
  where the project measured the cost of the call and recorded it:

  ```nim
  func `[]`*(m: var Multivector, b: Basis): var float = m.elements[b]
    ## Access element of multivector to read or write it.

  func `[]`*(m: Multivector, b: Basis): float = m.elements[b]
    ## Read element of multivector.
  ```

- `iterator` only where lazy enumeration is the concept you expose. Yield `lent` from a
  stored pool, so that the walk never copies.
- `template` only for a zero-cost substitution that a function cannot express, or where the
  measured cost of a call is too high. That covers operand reversal and a typedesc alias. It
  also covers an alias to an element inside a loop, where a `let` would copy (§7):

  ```nim
  template `+`*(m: Multivector, s: float): Multivector =
    ## Add multivector and scalar, i.e. 𝐦 + 𝐬.
    s + m

  template scalar*[I: Basis | Grade | GradeAnti](t: typedesc[I]): I = I.low
    ## Get scalar of type, i.e. its lowest member.
  ```

  ```nim body
    template m: untyped = MULTIVECTORS[i]
      ## Alias multivector `i`, never `let m = MULTIVECTORS[i]` in hot loop.
  ```

- Use a named `{.inline.}` func for an ordinary public façade, and not a template.
- `macro` only where AST emission is necessary, and only after the semantic model exists in
  ordinary compile-time funcs. Route the emission through a shared helper that takes the
  documentation as a parameter. An undocumented generated declaration is then impossible.
- Nest a helper used once inside the derivation that owns it. Do not promote it to module
  scope for a reuse that you only expect. The nested helper comes first in the body of the
  routine that owns it, after the doc and before the first stage. One blank line stands on
  each side of it, but a routine on one line, such as a `{.borrow.}` with no body, stacks. It
  takes no blank line after the head or doc of the routine around it, or after another routine
  on one line. One blank line still stands between the last of them and a stage or a longer
  routine.
- Hand a stored value out with no copy. Return `lent T` from an accessor into storage. A `lent`
  result saves the copy where the caller reads the call inline. Where a `let` of it copies
  depends on the backend (§7).

## 2. Pragma discipline

- `{.experimental: "strictFuncs".}`: this exact form, before the imports, in every module, a
  test suite included. Never as a pushed ordinary pragma.
- `{.experimental: "codeReordering".}`: the mechanism that lets Nim follow the reading order
  of Article I.1. Use it wherever that order puts a use before its definition.
- `{.compileTime.}`: applied the same way across a whole compile-time family. Never rely on
  incidental const evaluation where the staging is part of the contract.
- `{.inline.}`: for a deliberate thin wrapper and a tiny hot accessor. Inline a larger body
  only where a measurement shows the gain.
- `{.noinit.}`: only on a routine that writes every element of `result` on every path (VII.8).
  An emitted kernel and a loop over the whole domain qualify. Otherwise Nim zeroes `result`
  first, and a partial write under the pragma leaves memory undefined. On the JS backend an
  array `result` is always a new array of zeros, so the pragma changes nothing there.
- A pragma that the compiler checks is the annotation that VI.7 names, such as
  `{.raises: [].}` for no exceptions.
- `{.borrow.}`: enumerate the minimal operations for each distinct type. Annotate a consumer
  that is not obvious at the use site
  (`` {.borrow, compileTime, used.}  # Used in `cayleys.nim`. ``). Define a repeated mechanical
  borrow family once, through a documented template:

  ```nim
  template borrowOperationsGrade(T: typedesc) =
    ## Declare borrowed addition and equality of grade type.
    func `+`*(g, h: T): T {.borrow.}
    func `==`*(g, h: T): bool {.borrow.}
  borrowOperationsGrade(Grade)
  borrowOperationsGrade(GradeAnti)
  ```

  A parameter of type `typedesc` alone stands for any type, as a generic does, so it is one
  capital letter (V.12). `t: typedesc[I]` stays a parameter, since `I` is the placeholder.

- `{.pure.}` on a small enum that carries a semantic axis. Always qualify the members
  (`Space.Base`).
- `{.define: "lib.option".}` on a build-configurable constant.
- `{.error: "...".}` for a poisoned operation, and for one that is planned and not written
  yet.
- `{.used.}` with a trailing comment that names the consumer, for a private symbol that
  another module uses and its own module never uses.
- No `{.push.}` of an ordinary pragma, so that the pragmas of a routine stay visible where it
  is defined. A push that `{.pop.}` closes over one block of foreign bindings (`header:`,
  `importc`) is allowed. No pragma scattered as superstition.

## 3. Compile-time and gated idioms

- Write a lookup table as a const block, with a local `var` to build it and an immutable
  result:

  ```nim
  #  Construct LUT for grade of basis element.
  const LUT_GRADE_BY_BASIS = block:
    var lut: array[Basis, Grade]
    for b in Basis: lut[b] = Grade(b.toFlags.countSetBits)
    lut
  ```

- Validate a static configuration in `static: doAssert`, with ``&"…; got `{X}`."``.
- Write `{x=}` in a message where the value alone would not say which binding it is
  (`{digits=}`).
- An interpolated string takes each value in braces, and never joins a value to it by `&`. A
  join of plain literals and values stays `&`, since interpolation costs more at runtime. A long
  interpolated string breaks over lines, as literals joined by `&`, only where its text does
  not fit on one line.
- A tool reports each finding through `crier`, in one of two forms. On a terminal, a
  lowercase summary follows the location and the rule. Then come the source line with a marker,
  the `actual` and `expect` values in two columns, and a `help:` line. In a pipe or a log, one
  line reads ``path:line:column: rule: actual="…" expect="…" message="…" help="…"``, with each
  value quoted and escaped. A check of the terminal picks the form, and a flag forces either one.
  Color shows only on a terminal, and `NO_COLOR` turns it off.
- A rewrite that a fix makes prints as one row, and not in the two forms above. So does a rewrite
  that a check of knoller names. On a terminal, knoller gives each row its file, its lines, its
  rule and their count. In a pipe, a row reads `path:line: rule to fix`, and `fixed` after a fix.
  A row of a whole file names no line.
- A tool keeps no process alive between its runs, as a server or a daemon that waits for its next
  call. A project whose work needs one by its nature names that need and its reason in its record.
- Put an expensive check under `when compileOption("assertions"):`. Put the profiler import in
  every entry module, library umbrella and test entry alike, right after the pragmas, on two
  lines:

  ```nim
  when compileOption("profiler"):
    import std/nimprof
  ```

  Then `--profiler:on` works with no edit. A stub that includes its shared suite (§6) takes the
  import from that suite, since the include makes one module of both.
- Use `when` for a configuration branch and a typedesc branch
  (`let g = when G is Grade: b.grade else: b.gradeAnti`). Never take a runtime branch on a
  distinction that is known statically.
- An instrument is gated on its reader, and not on a build flag. Write `if is_tallying:`
  around each clock read and each tally. The panel that displays the result sets
  `is_tallying`. Measure the path once with the gate closed, before you report any figure
  that it produces.

## 4. Types and data

- Wrap a primitive in a `distinct` type (`BasisDigits = distinct string`). Give it only the
  iterators and accessors that it needs.
- Key a UUID by the type of its value, as `TypeId[User]` of `curator/bouncer` does (IV.2). The
  type declares its prefix after its name (`type User* {.typeid: "user".} = object`).
  - `initTypeId(User)` makes a new identifier, and `TypeId[User](uuid: given)` keeps the bits of a
    UUID from another system. `initUuidV7()` makes a UUID that names no type.
  - `text.toTypeId(User)` reads an identifier as an `Option`. It is empty where the text breaks a
    rule of TypeID or names another type.
  - `TypeId[User]()` gives the nil identifier, and never a new one.
- Close a generic type with `Of` only where an alias takes its bare name (V.13). Nim refuses a
  generic type and an alias of one name as a redefinition. A default for the parameter does not
  make the bare name valid.
- Make expected absence a type that the caller must unwrap before use, and that fails at the
  unwrap when empty. `Option[T]` is such a type. A sentinel is not, so never return `-1`, `NaN`
  or an in-range value for absence. NaN qualifies only where the toolchain forces that unwrap
  and stops its propagation. Where a foreign boundary cannot carry an `Option`, translate
  through one named constant. Put that constant at the return of the boundary proc, and never
  upstream of it.
- Use an enum-indexed fixed array for a closed static domain (`array[Basis, float]`), and a
  `range` type for a bounded index. A fixed pool carries its live extent as a field
  (`bound`), and every walk is `for slot in 0..<pool.bound`.
- Give a distinct type whose domain you walk an `items` iterator over its typedesc, so that
  `for k in Order:` reads as the domain.
- Define `=~` as `abs(a - b) <= TOLERANCE_ABS * max(1.0, max(abs(a), abs(b)))`, and derive
  `TOLERANCE_ABS` from the count of places. Near zero, that form falls to its absolute floor,
  so a zero test takes the scale of what it tests (Article IV.5).
- Give an object field its default inline (`is_negated*: bool = false`).
- Use `seq`, `Table` and `string` as data structures only at compile time, or in a tool that
  a shell runs once. At runtime, use `string` only for display (`$`, messages).
- Write data that a person keeps as a module of typed constants, one constructor to each entry.
  Mark each field whose absence is a mistake `{.requiresInit.}`, so that the compiler names the
  entry that lacks it:

  ```nim
  type  #  Define entry person keeps for each claim.
    Claim* = object  ## Define one claim that evaluation checks.
      kind*: KindClaim
      path* {.requiresInit.}: string  ## Name program that claim runs, relative to its proposal.

  const CLAIMS* = [
    Claim(kind: KindClaim.Program, path: "width.nim"),
  ]
    ## List each claim person keeps.
  ```

- Hold the words that a page or a window shows in one table, by message and language (XIII.1). A
  missing cell or row stops the build, and a `static` block refuses an empty cell. A test refuses a
  cell that two languages share, but for a list of its own. A message that holds a value is a
  `func` with a `case` over the language. A new language then stops the build in each such routine,
  where `if` and `else` would show another language in silence:

  ```nim
  type  #  Define words of page by message and language.
    Language* {.pure.} = enum  ## Define languages that page shows, each by its tag of BCP 47.
      English = "en"
      Lojban = "jbo"

    Message* {.pure.} = enum  ## Define each message that holds no value.
      Close, Samples

    Words = array[Language, string]  ## Define words of one message in each language.

  const LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
    Message.Close: [Language.English: "Close", Language.Lojban: "ganlo"],
    Message.Samples: [Language.English: "Samples", Language.Lojban: "mupli"],
  ]
    ## List words of each message that holds no value.

  static:
    for message, words in LUT_WORDS_BY_MESSAGE:
      for language, text in words:
        doAssert text.len > 0, &"Message holds words; got none for `{message}` in `{language}`."


  func problemsShown*(language: Language, count: int): string =
    ## Say count of problems, each language with its own plural.
    case language
    of Language.English: (if count == 1: "1 problem" else: &"{count} problems")
    of Language.Lojban: &"{count} nabmi"
  ```

- Read and write a protobuf message only through the types that `import_proto3` generates from
  its schema. Check the tag, the length and the checksum of a kept file first. Catch
  `SerializationError` where the bytes come from outside. Give an `optional` field its default
  with `get`:

  ```nim
  import protobuf_serialization, protobuf_serialization/files/type_generator
  import_proto3 "scene.proto"
  ```

  ```nim body
    let scene = Protobuf.decode(bytes, Scene)
    for one in scene.objects: draw(one.label, one.radius.get(RADIUS_DEFAULT))
    writeFile(path, Protobuf.encode(scene))
  ```

- Read a committed text format file through a file that `protoc` writes under `build/`. Check
  the exit code of `protoc`, so a refused text format file stops the compile, and no older file
  is read. Never let `staticExec` carry the binary itself, because it loses bytes of it. Under
  `nim check`, Nim runs no command and gives empty output, so guard the read with `nimcheck`,
  which `nim check` defines:

  ```nim
  const ENCODING = gorgeEx("protoc --encode=Scene scene.proto < tour.txtpb > ../build/tour.binpb")
    ## Encode text format file of tour into build, as compile runs.
  static:
    doAssert ENCODING.exitCode == 0,
      "Text format file refused; got `" & ENCODING.output & "`."
  const TOUR = when defined(nimcheck): "" else: staticRead("../build/tour.binpb")
    ## Read bytes of tour; empty under `nim check`, which runs no command.
  ```

## 5. Signatures, imports, calls

- A doc comment is `##`, so an empty doc is `## TODO: Document.` (VI.1). A doc takes one
  position for each shape of declaration (VI.9). A type, a field, a binding and an enum member
  take it after them on the same line, where the joined line fits. Otherwise the doc takes the
  next line, indented one level. Names that one line declares share one doc, which describes
  each.
- Where Nim reads no doc, the doc takes `#` and two spaces instead, as `#  Doc.` (below). A
  plain comment keeps `#` and one space. The outline of such a doc counts from its text (VI.2),
  so a continuation reads `#  Doc,` and then `#      of two lines.`.
- A one-line routine takes its doc on the next line, indented to the body. A longer routine
  takes it as the first line of the body.
- A `const`, `let` or `var` whose value opens `block` keeps `block:` on its `=` line, so its
  body takes one indent. This holds at top level and inside a routine. Nim then reads no doc of
  the declaration, wherever the doc stands. So its doc takes `#` and two spaces, on its own lines
  above the declaration, and a long doc wraps there as an outline (VI.2). In a section, its doc
  is optional, and stands above the name. A doc that waits for text is `#  TODO: Document.`.

  A blank line stands above the doc. None stands where the doc opens the file, or where the line
  above opens the body that holds it, as `if` does. The keyword of a section opens a body too:

  ```nim
  const STEPS_MAX* = 3  ## Bound steps of walk.

  #  Construct LUT for grade of basis element.
  #    Count set bits of each basis, once at compile time.
  const LUT_GRADE_BY_BASIS = block:
    var lut: array[Basis, Grade]
    for b in Basis: lut[b] = Grade(b.toFlags.countSetBits)
    lut
  ```

- A `const`, `let`, `var` or `type` keyword alone on its line opens a section (VI.1). A `type`
  section takes a doc at every reach, and a `const`, `let` or `var` section at global reach
  alone. The block of a call, such as `suite`, opens a scope, so a binding there is a local. A
  binding of the entry block can reach the whole module, but V.10 puts it in a routine, so its
  section takes no doc either.

  At any reach, the doc of a section stands on its keyword line, two spaces after the keyword.
  It takes `#` and two spaces, since Nim reads no doc of a section on its keyword line, right
  below it or above it. A doc that does not fit there, or an outline of several lines, stands on
  its own lines above the keyword. A doc that waits for text is `#  TODO: Document.`, on the
  keyword line:

  ```nim
  const  #  Bound each walk, and grade each basis.
    STEPS_MAX* = 3

    #  Construct LUT for grade of basis element.
    LUT_GRADE_BY_BASIS = block:
      var lut: array[Basis, Grade]
      for b in Basis: lut[b] = Grade(b.toFlags.countSetBits)
      lut
  ```

  A name inside the section needs no doc. A doc that it holds opens with a verb (VI.1), and takes
  the position of its shape. In the grammar of Nim, a field or a member stands inside its type, in
  the form `type X = object` too. So neither needs a doc anywhere.

  Inside a routine, a block that opens a scope or the entry block, a comment above the keyword
  stays as it stands. A doc after `#` and two spaces there is the doc of the section. A comment
  with `#` and one space is not, since a stage comment can stand there (VI.4). Nor is the doc
  that opens the block of a call, so a blank line parts it from a doc of the section below it.

- Inside a routine, a block that opens a scope, a macro or `static:`, Nim reads no doc of a
  declaration. So each doc there takes `#` and two spaces, in the position of its shape. So does
  the doc that opens the block of a call, such as `suite`, where it stands.

  The doc of a routine keeps `##`, nested or not. So does the doc of a declaration in the entry
  block, since Nim reads it there. So does such a doc in the body of a template, where the
  template expands at top level. The doc of a section, or of a value that opens `block`, takes
  the mark at every reach (VI.9):

  ```nim
  func turnsWalk*(steps: int): int =
    ## Count turns of walk, one at each second step.
    const steps_turn = 2  #  Count steps that one turn takes.
    steps div steps_turn
  ```

  A call can expand its block at top level. Then Nim reads the doc of a name there, and adds the
  doc that opens the block to the doc of the module. Each such doc still takes the mark, since
  the block of a call opens a scope. Where a later Nim reads a doc that takes the mark, that doc
  takes `##` again.

- Group related bindings under one `const`, `let` or `var` section (X.5).
- Write bracket imports, grouped and consolidated, each group alphabetised:
  `import std/[bitops, options]`, one blank line, then `import ./[algebra {.all.}, helpers]`.
  A single module takes no bracket (`import std/math`). Use `{.all.}` only for deliberate
  access to internals, from a sibling or a test. A private symbol that a sibling reaches that
  way, and that its own module never uses, carries `{.used.}`, and a comment that names the
  sibling:

  ```nim
  func `and`(a, b: BasisFlags): BasisFlags {.borrow, compileTime, used.}  # Used in `cayleys.nim`.
  ```

- Put commas between parameters while every type appears once (`m: Multivector, b: Basis`).
  Escalate to semicolons between groups only where one group holds several parameters of one
  type (`a, b: X; c: Y`). The rule holds on one line and across several. A tuple type takes
  commas between its fields (`tuple[basis: BasisSigned, is_degenerate: bool]`). A formatter
  that promotes every comma to a semicolon is wrong here, so configure it or ignore it.
- A signature that does not fit on its line wraps its parameters onto one line of their own.
  Where that line does not fit either, put one parameter, or one group of a shared type, on
  each line. No separator follows the last, unless the hand wants the split to stay (below). Put
  the return type and the pragmas on the closing line:

  ```nim
  func filterFactors(
    cayley: var Cayley1D, factors: seq[Basis], as_exclusions = false
  ) {.compileTime.} =
    ## Filter Cayley table to products of factors, or to all others as exclusions.


  func constructProductsTransitional(
    complement, dual: Cayley1D; wedges: Spatial[Cayley2D]; chirality: Chirality; space: Space
  ): array[Order, Cayley2D] {.compileTime.} =
    ## Construct Cayley table of transitional products, one for each order.
  ```

- A call or a signature written one item to a line, with a separator after its last item, stays
  so even where it fits. That separator is the one mark of the split that the hand wants, so
  knoller never adds it. A call without it joins its line where it fits, as a signature without it
  does. Where it does not fit, it keeps the line breaks of the hand while each line fits.
  Otherwise it puts one argument on each line, with no comma after the last. A generator call and
  a constructor name their arguments, and a positional call stays positional:

  ```nim
  CAYLEY_EXPAND_BULK_RIGHT* = constructProductInterior(
    CAYLEYS_DUAL.base.right,
    CAYLEYS_WEDGE.base,
    Chirality.Right
  )
  ```

- An expression that does not fit breaks after a binary operator, because Nim refuses a line
  that opens with one. Each line of the expression past its statement line takes four spaces
  more than that line, and all of them take that one indent. A chain that opens on the line
  after `=` takes the four spaces too, its first line included. Any other value on its own line
  after `=` keeps one level, as an `if` expression or a split call does. A call and a signature
  keep their layout of one level, as above.

  An expression can open its own line after an opening bracket or the comma of a list. Then
  every line of it takes the indent of that line. A bare value that opens its statement line
  keeps the four spaces, since no bracket or comma sets it apart from the body:

  ```nim body
    let depth = offset_x * bounds.forward.x + offset_y * bounds.forward.y +
        offset_z * bounds.forward.z
    result.add BasisSigned(
      basis: product.basis,
      is_negated: (
        m_from.is_negated xor
        n_from.is_negated xor
        term.is_negated
      )
    )
  ```

  ```nim
  const  #  Name glyphs of math font, and step of twist.
    RANGES_NOTO_SANS_MATH =
        "20-7e a0 a7 33a 33f " &
        "346 34d 391-3a1 2016 " &
        "2018-2019 201c-201d "
    STEP_TWIST =
      if DIMENSIONS == 3: STEP_SPATIAL
      else: STEP_PLANAR
  ```

  The four spaces keep the head of a block apart from its body. Where the line right above a body
  would stand at the indent of the body, every continuation line of the head takes them. They
  stand past the first line of the head. That holds inside a call too, whose layout of one level
  would put the line on the body. A head that closes on its own `):` or `) =` already stands
  apart:

  ```nim
  if check(a_long_name, first_condition or second_condition or
      (second_condition and first_condition)):
    echo a_long_name
  ```

- A parameter with a default states its type only where the default does not fix it
  (`as_exclusions = false`, `count: int = SAMPLES`). Only a literal fixes it, `default(T)` and
  `none(T)` among them. A field states its type always. An empty-collection default is
  written one way in a project.
- Use the implicit `result` for a structured accumulation. Use a bare final expression for a
  simple computed value. Use an explicit `return` only for an early exit. Never end with
  `return result`.
- Bind a `case` or `if` expression that produces a value to a `let`, or to a `const` where
  the value is known at compile time.
- Use UFCS where the first argument is plainly the subject: a query, an accessor, or a
  `to<Target>` conversion, chained where it reads (`b.toDigits.toFlags`). A conversion of a
  compound argument stays a prefix call (`toMultivector(a + b)`), so that no parentheses hide
  it. Use a prefix call for `define…` and `emit…`, for a type conversion (`Grade(x)`, never
  `x.Grade`), and wherever no argument plainly dominates. Use backticks for an operator
  definition.
- A dotted call that is a whole statement takes the command form where its one argument is a
  call or a parenthesised expression. So write `result.add BasisSigned(basis: b)` and
  `x.f (a, b)`, with no double bracket. Inside an expression the call form stays, since the
  command form can read otherwise there.
- A first-tier banner is `#[ Title Case ]#`, and a second-tier banner is `#[[ Title Case ]]#`.
  Each one stands alone on its line, and is never indented.
- `nim r koch fix` is the formatter. It applies each fix that a check names, and nothing else,
  so your reading holds every other rule of layout. It leaves the lines between `#!fix off`
  and `#!fix on` as written (X.1). `--dry-run` prints each change, and writes none.
- Put `*` on every intentional export, and on nothing else. The umbrella module re-exports
  the coherent surface (`import ./pga/[...]`, then `export ...`).
- Membership in a hot path is two comparisons (`index >= 0 and index < N`). Do not write
  `index in 0..<N`, which allocates on the JS backend (§7).

## 6. Test harness

- Put a testament matrix header on the stub for each configuration. Each stub does `include`
  of one shared suite. Leave `-r` out of `cmd`, because testament runs the binary itself,
  and `-r` then runs every test twice. Leave out `batchable` and `joinable`, because koch
  runs `testament pattern`, which reads neither:

  ```nim
  discard """
  action: run
  cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
  matrix: "-d:pga.dimensions=3 -d:pga.is_conformal=false"
  """
  include "suites.nim"
  ```

- A test file is `tests/test_<name>.nim` (V.9), and koch runs testament over those files. A
  project with one configuration and many suite modules keeps them as
  `tests/suites/test_<module>.nim`, one for each module. One stub imports each of them, so the
  compiler reads the standard library once and not once for each suite. That stub leaves out
  `-d:nimUnittestAbortOnError:on`, so that every failure shows in one run.
  `curator/overseer/tests/test_suites.nim` is the worked example.
- koch runs four test files at once, whichever project they belong to. Each one gets a temporary
  folder of its own, but two files that write to one path of their project can break each other. A
  project waits for its longest file, and no longer for the sum of all. So a stub that runs for
  minutes gains where its suites stand in several, and each one more costs a compile.

- Use `std/unittest` suites and `check`, with `randomize(0)`, and a preallocated sample pool
  that `lent` iterators serve:

  ```nim
  iterator multivectorsRandom(count: int = SAMPLES):
      (lent Multivector, lent Multivector, lent Multivector) = ...
    ## Yield triples of multivectors from seeded pool, without copy.
  ```

- A placeholder test calls `skip()`, and never `discard`, so that the run prints `[SKIPPED]`.
  `skip()` does not stop the body. A test that cannot run under a configuration therefore
  puts its body in the other branch of `when`:

  ```nim
  test "Equation 2.87-89":
    when IS_CONFORMAL: skip()  # TODO: Enable when conformal dot product fixed.
    else:
      for 𝐦, _, _ in multivectorsRandom():
        check |∙𝐦 =~ sqrt(𝐦 ∙ 𝐦)  # 2.87
  ```

  The reason of a skip trails it, as above. It may also stand on the comment line right above
  the skip, at its indent, or in an `echo` there.

- A citation comment is `#`, two spaces after the assertion: `check 𝐮 ∧ 𝐯 =~ -(𝐯 ∧ 𝐮)  # 2.4`
  (IX.1).
- Compare floats through `=~`, with the build-configurable tolerance. `==` on those types is
  poisoned, and must not compile.

## 7. Targets

What a binding costs depends on the backend. The constitution (Article VII) asks you to read
the lowered output. A `let` of a scalar is free on both backends. What to look for:

- **C and C++ backends.** A `let` of an object copies the struct. `lent` and `var` are
  pointers. An `array[N, T]` of objects is contiguous. The emitted C sits in the nimcache
  directory, so grep there for the name of the proc.
- **Parameters on C and C++ backends.** An object or tuple parameter over 24 bytes is a pointer,
  with or without `var`, unless `{.bycopy.}` marks it. A final object of 24 bytes or less is a copy,
  and an inheritable object is always a pointer. That holds by `ccgIntroducedPtr` in
  `compiler/ccgutils.nim` of Nim 2.4.2, and probes of `nim c` and `nim cpp` confirm it, 2026-12-12.
  So take a `var` parameter only for a write, or to pass a large `{.bycopy.}` type by pointer.
- **Fills on C and C++ backends (VII.8).** gcc turns a loop of constant stores into `memset`,
  and the default fill of `result` is a `memset` too. Above a size that depends on `-march`,
  gcc emits that `memset` as `rep stos`, which costs more than straight stores. Generate such a
  function from its semantic source where one exists (II.4). Otherwise unroll the loop with a
  macro that emits one copy of the body for each value, or keep the fill and record its cost.
  `{.unroll.}` is parsed and then ignored.
- **Timing one function (VII.9).** Call an `{.inline.}` function through a `{.volatile.}`
  variable of its procedure type. The C compiler then emits its body out of line, and cannot
  inline it into the caller.
- **A call that Nim runs again.** Nim runs a call again in the statements below, and each run can
  give another value. So bind the call to a `let` first, as `let i = next()`, then
  `records[i] = Record(count: 7)`. A call to `rand` gives another value too.
  - A pure call only costs its time again, unless the body of a loop changes what it reads. Where a
    call returns a `var` place, bind its address, as `let place = addr slot()`. A `let` of the
    place itself copies it.
  - In C and C++ from Nim 2.4.0 on, `records[next()] = Record(count: 7)` runs `next` twice (#1879).
    That holds where the type has a destructor, which a string or a `seq` field gives it. It frees
    one element and writes another, so a later read reaches freed memory.
  - In C and C++, `shapes[next()].kind = Kind.C` runs `next` twice, where `kind` is a discriminator
    (#1885). The check reads one element, and the write changes another.
  - On each backend, `for item in lists[next()].mitems` runs `next` again at each access. So do
    `mpairs`, `fields`, a closure iterator, and an iterator that takes `var` or `openArray`.
  - On the JS backend, `for (name, value) in [("a", next()), ("b", next())]` makes the whole list
    again in each round (#1880). That holds where a tuple opens with a literal or a name. In C, it
    holds where the loop takes the index too, as `for i, row in [("a", next())]`.
  - On the JS backend, `inc`, `dec`, `+=` and `-=` on an integer run a call in the place twice
    (#1876). So do `swap` and `move`, and the assignment of a whole object, tuple, array or set
    (#1877). After that assignment, two elements can share one object.
  - On the JS backend, each argument that a routine takes as `var openArray` runs its calls twice
    (#1886). `lists[next()].sort` and `lists[next()][^1]` are such calls.
  - On the JS backend, a `case` over a number runs its selector again for each test (#1875).
  - No check finds such a call, and this list holds only what probes found. A template of the
    standard library can repeat its argument too, as `with`, `withValue` and `applyIt` do.
- **A result that an error leaves unset.** In C with ORC or ARC, it happens where one `if` or `case`
  gives the whole result, and its condition raises. In C++, that needs `--exceptions:goto` too. The
  routine then returns a value that nobody set, and the caller frees it (#2035). So bind a condition
  that starts a program or reads a file first, as `let is_built = build()`.
- **A file that a person keeps.** `close` and `writeFile` drop the last answer of the system. So a
  full disk can lose a file of up to 4,095 bytes, or the end of a larger one. No error says so
  (#2027). Such a file is whole only once that answer came. Read it in one of three ways:
  - Save through `glazier/saves` of `contributor/common/glazier`, which needs no flag. The old file
    then stands until the new one is whole.
  - Build with `-d:nimPreviewCheckedFlush`, and call `flushFile` before `close`.
  - Call `fclose` of C and read what it returns, in a module that cannot choose the flags of the
    program around it. `saves.nim` of glazier does so.
  - Never take `-d:nimPreviewCheckedClose` for it, since it asks the file after it is freed (#2039).
- **JS backend.** Each copy of an object, a `seq`, a string, an array or a tuple is deep
  (`nimCopy`). Each rule below holds for `nim js -d:release` on Nim 2.4.0, 2.4.2 and 2.4.4, by
  a probe of each shape.
  - A local `let` or `var` of such a type can alias its source, and copy nothing. It does so
    where the compiler proves the source unchanged until the last use (`computeCursors`). The
    item of a `for` over such values does the same.
  - The compiler copies at the binding where the source can change before that use. A write
    through the variable that the source reads from is such a change. So is a call that takes
    that variable as a `ref` or a `var`, as `view.touched` after `let model = view.model`.
  - The compiler reads names, and not the data that they point to. So a change through another
    name for the same data reaches the alias: a global, a call that takes nothing, or a second
    `ref`. A copy never shows that change. A second `ref` that the compiler can trace to the
    first name, as `let b = a` or `idRef(a)`, makes the binding copy instead. One from another
    parameter, or from a call that does not take the first name, stays an alias. Where another
    name can reach the source, bind the value through a routine that returns it, since that
    return copies.
  - A `let`, or the item of a `for`, from a `let` or `var` global always copies. A `let` from a
    `var` result copies too. A `let` from a `lent` result copies where its source can change, is
    a global, or reaches the routine as a `ref`. It aliases a local, a parameter or a dereferenced
    `ref` that does not change. Where a copy costs, read such a result inline. A `template` alias
    and an index never copy.
  - A `let`, or the item of a `for`, from a `const` never copies, since a `const` cannot change.
  - A closure copies each value of such a type that it captures, a parameter or a local, each
    time it is made. Capture the scalar fields that it reads, or an index.
  - On Nim 2.4.0 and 2.4.2, a `let` in a closure aliases a captured object that the closure then
    changes. So the `let` shows that change, where value semantics keep the old value. 2.4.4 and
    the C backend copy. On 2.4.0 or 2.4.2, bind such a value through a routine that returns it.
  - A by-value parameter copies nothing at the call. A by-value return copies inside the
    callee, a constructor included.
  - A routine that returns `lent` of an array, an object, a tuple, a set, a `seq` or a string copies
    nothing. It still builds a default value at each call, and throws it away (#1998). So in a hot
    path, read the whole through a `template`, or one element through a routine that returns it. An
    element that is an object copies at that return.
  - A copy inside a loop runs once for each pass. So a scan of the emitted file counts the
    places of copies, and not their runs.
  - `index in a..<b` builds a slice object, and `seq.add` and string concatenation allocate.
  - An array indexed by `bool` reads `undefined`, since the backend emits the boolean itself as the
    index (#1823). Arithmetic and comparison on that element give no error, so a number goes on as
    `NaN`. A write through such an index reaches no loop, and a loop over the items reads the first
    one wrong. This ran on Nim 2.4.0 and 2.4.4, and not on 2.4.2.
  - So index such an array by an enum of two members, or read an `array[2, T]` by `ord`. Write
    `Side(ord(flag))` or `if flag: Yes else: No` for the enum. Never write `Side(flag)`, since that
    conversion keeps the boolean too (#1830). No check finds either fault, since native code can
    hold both.
  - A call to a `{.discardable.}` routine that ends a `for` body runs after the `continue` that
    should skip it. One that ends a `block` runs after such a `break` (#1878). Write `discard`
    before it, since no check finds it. This ran on Nim 2.4.0 and 2.4.4, and not on 2.4.2.

  Read one call site of each new binding shape in the emitted file. A test holds each copy that
  the code avoids. It scans the emitted script for `nimCopy` of the large type, or it counts the
  calls of `nimCopy` while it drives the page.
- A boundary (`{.importc.}`, `{.importjs.}`, `{.exportc.}`) is where the rule of each target
  is documented, once, beside the declaration that crosses it.

Do not imitate the defects of a snapshot. Leave no debug `echo` in a committed test, no
trailing whitespace, no misspelling, and no missing `{.compileTime.}` inside a family that is
otherwise staged.
