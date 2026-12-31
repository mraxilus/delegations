# Nim style

This file spells each decision of `AGENTS.md` in Nim. Each rule below names the decision
that it spells, as (VI.9).

## Language and toolchain

- Write Nim. Use TypeScript only where JavaScript is forced, in a browser or a Node host. Use C
  or C++ only where no Nim import expresses the library. Never write plain JavaScript or Python.
- TypeScript keeps only what its target alone can do, such as the DOM and WebGL. Each derived
  value stays in Nim, behind an export. `tsconfig.json` sets `strict`,
  `noUncheckedIndexedAccess` and `exactOptionalPropertyTypes`. Scripts take base JavaScript, Node
  built-ins in their `node:` form, `typescript`, `@types/node` and `@playwright/test`, and
  nothing else.
- The TypeScript of a project takes npm. `package.json` pins Node and npm exactly under
  `engines`, as `"node": "22.23.5"` and `"npm": "10.9.9"`. `.npmrc` sets `engine-strict=true` and
  `save-exact=true`. Commit `package-lock.json`, and never `node_modules/`.
- `npm audit` reads the advisories of GitHub for each package of that lock, and needs the network.
  With `--offline` it reads none, and still passes. `npm view <package>@<version> dist.attestations`
  prints the link of one release to its source, and nothing where it has none.
- The manifest is `<project>.nimble`. It holds `version`, `author`, `description`, `license`,
  `srcDir = "src"`, and the pin `requires "nim == 2.4.4"`. Where a dependency forces `devel`, pin
  the commit of the compiler, as `requires "nim == <forty hex characters>"`.
- The package manager is Atlas. Run `atlas init --deps=dependencies` once, and move
  `atlas.config` to the root. Then run `atlas use <package>` and `atlas pin`. Commit the nimble
  file, `atlas.config`, `atlas.lock` and `nim.cfg`, and never `dependencies/`.
- Atlas has no command that reads advisories, and GitHub reviews none for Nim or its packages. An
  advisory at `github.com/advisories` that reads `Unreviewed` does not meet the first condition. So
  each security fix of Nim, or of a package of Atlas, waits 7 days.

## Gate

- The build script is `tools/build.nim`. Run it as `nim r tools/build.nim <subcommand>`, as in
  `nim r tools/build.nim check`. A nimble task never holds its logic, since a task runs in the
  virtual machine of the compiler.
- The subcommand `test` runs testament over `tests/test_*.nim`, with the pinned compiler on `PATH`.
  Each stub is one compile, so a configuration fails by name.

## Names

- The case of each kind (V.1):
  - a type and a member of an enum: `PascalCase`;
  - a callable: `lowerCamelCase`;
  - a local, a parameter and a field: `snake_case`;
  - a global: `SCREAMING_SNAKE_CASE`.
- The verb of each recurring kind of routine (V.3):
  - `construct…`: a compile-time routine that builds and returns data;
  - `define…`: a macro that turns constructed data into code;
  - `emit…`: a compile-time routine that returns a syntax tree;
  - `init…`: a constructor of a value at runtime, and `new…` never appears;
  - `to<Target>`: a change of representation, with its subject first.
- A boolean opens with `is_`, `as_`, `should_`, `found_` or `has_`, since a local is in snake
  case (V.4). A mode passes as a named argument (`as_net = true`). A predicate is `is…`.
- The entry block of a program is `when isMainModule:`. It holds no binding, and calls
  `proc main` (V.10).

## Docs and comments

- A doc takes one position for each shape of declaration (VI.9):
  - a type, a field, a binding and a member of an enum: after the name, on its line. Where the
    line would not fit, the doc takes the next line, one level deeper;
  - a routine of one line: on the next line, at the indent of the body;
  - a longer routine: the first line of its body;
  - a value whose `block:` stands on its `=` line: on its own lines above the value;
  - a section: on its keyword line, two spaces after the keyword, or above the keyword where it
    does not fit there.
- A keyword `const`, `let`, `var` or `type` alone on its line opens a section, which takes one
  doc for all its names (VI.1). A `type` section takes it at every reach, and a `const`, `let`
  or `var` section at global reach alone.
- Nim reads no doc of a section, of a value that opens `block:`, or of a declaration inside a
  routine, a block or `static:`. Nor does it read the doc that opens the block of a call, such
  as `suite`. The mark of a doc says whether Nim reads it (VI.9):
  - `##` marks a doc that Nim reads, as the doc of a routine, nested or not;
  - `#` and two spaces mark a doc that Nim does not read;
  - `#` and one space mark a plain comment.
- A TODO is a plain comment that opens with `TODO:`, with its journal as an outline below it
  (VIII.3):

  ```nim
  # TODO: Cache totals by revision, not once per report.
  #   Expected: report loop skips one sum per invoice (unmeasured).
  #   Cost: one more cache that each restore must invalidate (II.6).
  #   Evidence needed: report time before and after, on largest batch.
  ```

## Form

- This style names no formatter, so each rule of Article X holds, and reading holds it.
  `nimpretty` ships with Nim, but it drops one of the two spaces before a trailing doc, which
  X.9 asks for.
- Indent by two spaces, and use no tabs. Write a tab inside a plain string as `\t` (X.1).
- A first-tier banner is `#[ Title Case ]#`, and a second-tier banner is `#[[ Title Case ]]#`.
  Each one stands alone on its line, and is never indented (X.2). A block of declarations is a
  `type`, `const`, `let` or `var` section.
- A wrapped signature puts its return type and its pragmas on its closing line (X.3). An
  expression that does not fit breaks after a binary operator, since Nim refuses a line that
  opens with one. Each line after the first takes four spaces more than the line where the
  statement opens. An expression that opens its own line inside a bracket keeps each of its lines
  at the indent of that line.
- Any other value on its own line after `=`, as an `if` or a split call, takes one level. Where the
  head of a block breaks, each of its later lines takes four spaces, inside a call too. So the head
  stands apart from its body.
- A call with one argument on each line closes on a line of its own (X.3). Its last argument takes
  no comma, except where you want the split to stay.
- Bindings group under one `const`, `let` or `var` keyword (X.5). Imports of one directory share one
  bracket in alphabetical order (`import std/[bitops, options]`). A single module takes no bracket.
  Reach an internal with `import ./[ledger {.all.}]`, from a sibling or a test alone (I.6).
- A range and `^` stay tight, as exceptions to the spaces of X.9 (`0..<n`, `2^k`). A range keeps its
  spaces where a piece beside it binds tighter (`i + 1 ..< n`). An exponent that would glue to its
  operator takes parentheses (`a^(-b)`).
- Inside a bracket glued to its operand, each symbol operator stays tight (`range[0..MODULUS-1]`). A
  word operator, such as `div`, keeps its spaces there. A bracket that stands alone, as an array
  literal, keeps the spaces of X.9. So does the generic list that a routine or a type declares after
  its name (`func pick[I: Region | Channel]`).
- Pragmas are a list that the language does not order (X.10). The pragmas without an argument
  come first, then those with one.
- The block of one configuration is `when` (X.11).
- A parameter with a literal default states no type (`as_drafts = false`). `default(T)` and
  `none(T)` count as literals. A default from a named constant states its type, and a field always
  states its type.

## Idioms

- **Ladder:** the bindings run `const`, `let`, `var`, and the callables run `func`, `proc`,
  `iterator`, `template`, `macro`, from the weakest (IV.3).
- **Constructs:** `func` is the default. Use `proc` only for an effect past the parameters, for
  randomness, or for a `ref` or `ptr` parameter. A lock, a wait and a signal are such effects. Use
  `iterator` where lazy enumeration is the concept, and yield `lent` from storage. Return `lent T`
  from an accessor into storage too.
- **Templates and macros:** use `template` for a substitution at no cost that a function cannot
  express. Use it too where the measured cost of a call is too high, and nowhere else. Use `macro`
  only after the model exists in ordinary compile-time functions, through one helper that takes the
  doc as a parameter.
- **Helpers:** nest a helper used once inside the routine that owns it, and never promote it for a
  reuse that you only expect. A helper on one line stacks with no blank line, as an exception to
  X.11. Where both mutable and immutable access matter, define a pair of `func`s.
- **Order:** a use comes before its definition through `{.experimental: "codeReordering".}`
  (I.1).
- **Pragmas:** put `{.experimental: "strictFuncs".}` before the imports of every module, tests
  included. Put `{.compileTime.}` on each member of a compile-time family. Use `{.inline.}` for a
  thin wrapper or a tiny hot accessor. Use `{.noinit.}` only where each path writes each element of
  `result`. Put `{.pure.}` on a small enum that names an axis, and qualify its members
  (`Region.North`). Put `{.raises: [].}` on a routine whose doc claims no exceptions (VI.7).
- **Profiler:** right after the pragmas of each program entry, umbrella module and shared test
  suite, put `when compileOption("profiler"):` and, on the next line, `import std/nimprof`. A
  stub takes the import from the suite that it includes.
- **Visible pragmas:** never push an ordinary pragma, so that each routine shows its own. A
  `{.push.}` stands only over a block of foreign bindings, and `{.pop.}` closes it. A `{.used.}`
  takes a comment that names its consumer.
- **Compile time:** a build-time option is a `const` with `{.define: "<library>.<option>".}` and
  a default (II.5). Validate it in `static: doAssert`, as the worked example does. Build a lookup
  table as a `const` block, with a local `var` and an immutable result. Branch on configuration
  or type with `when`, and never take a runtime branch on what the build fixes.
- **Identifiers:** make the type of a UUID that identifies a value generic over the type of that
  value, as `TypeId[User]`. The compiler then refuses a UUID of another type (IV.2). A pragma on the
  type declares its prefix, as `{.typeid: "user".}`. Where no library of the project gives the type
  and the pragma, write them with the standard library (II.8). A maker makes each new identifier,
  since a bare constructor gives the nil one.
- **Absence and floats:** return `Option[T]` for absence, and never `-1` or `NaN` (IV.4). Where a
  foreign boundary cannot carry an `Option`, translate through one named constant. Put it at the
  return of the routine at that boundary, and never upstream of it. Define `=~` as
  `abs(a - b) <= TOLERANCE_ABS * max(1.0, max(abs(a), abs(b)))`, and poison `==` on floats (IV.5).
  Put an expensive check under `when compileOption("assertions"):`.
- **Messages:** a message states its claim first, then quotes each value in backticks, as the
  `static` check of the worked example does (IV.4). Write `{x=}` where the value alone would not say
  which binding it is. An interpolated string takes each value in braces, and never joins a value to
  it by `&`. A long one breaks over lines, as literals joined by `&`, only where its text does not
  fit on one line.
- **Storage:** use an array indexed by an enum for a closed domain, and a `range` type for a bounded
  index. Give a distinct type whose domain you walk an `items` iterator over its typedesc, so that
  `for a in Step:` reads as the domain. Use `seq`, `Table` and `string` only at compile time, or in
  a tool that runs once. At runtime, use `string` only for display. Give a field its default inline,
  and mark each field whose absence is a mistake `{.requiresInit.}`.
- **Shown words:** hold the words that a page or a window shows in
  `array[Message, array[Language, string]]`, over two closed enums (XIII.1). A missing cell or row
  stops the build, and a `static` block refuses an empty cell. A message that holds a value is a
  `func` with a `case` over the language, since `if` and `else` would show another language in
  silence.
- **Signatures:** put commas between parameters, and semicolons between groups only where one
  group holds several parameters of one type. A tuple type takes commas between its fields. Use
  `result` for an accumulation, a bare final expression for a simple value, and `return` only
  for an early exit, so never end with `return result`. Put `*` on each intentional export, and
  on nothing else.
- **Calls:** use the dotted call where the first argument is plainly the subject
  (`amount.toCents.toText`). Use a prefix call for `define…`, `emit…` and a type conversion, as
  `Cents(x)` and never `x.Cents`. A dotted call that is a whole statement drops its outer
  brackets where its one argument is a call, as `result.add Step(n)`. So does one whose argument
  is an expression in brackets.
- **Targets:** on the C backend, a `let` of an object copies it, and `lent` and `var` are
  pointers. On the JavaScript backend, each copy is deep, and `index in a..<b` allocates. So
  write `index >= 0 and index < n` in a hot path. Read the emitted code for each new shape of
  binding. Each rule below holds for `nim js -d:release` on Nim 2.4.0, 2.4.2 and 2.4.4, by a
  probe of each shape.
  - On the JavaScript backend, a local `let` or `var` can alias its source and copy nothing, and
    so can a `for` item. Each does so where the compiler proves the source unchanged until the
    last use of the binding. Where the source can change before that use, the binding copies. A
    write through the variable that the source reads from is such a change. So is a call that
    takes that variable as a `ref` or a `var`.
  - On the JavaScript backend, a `let` or a `for` item from a `let` or `var` global always copies.
    A `let` from a `var` result copies too. A `let` from a `lent` result copies where its source
    can change, is a global, or reaches the routine as a `ref`. It aliases a local, a parameter or
    a dereferenced `ref` that does not change. Where a copy costs, read such a result inline. A
    `template` alias and an index never copy.
  - On the JavaScript backend, a `let` or a `for` item from a `const` never copies, since a `const`
    cannot change.
  - On the JavaScript backend, a by-value parameter copies nothing at the call, and a by-value
    return copies inside the callee. `seq.add` and a join of strings allocate. A test holds each
    copy that the code avoids. It scans the emitted script for `nimCopy` of the large type, or it
    counts the calls of `nimCopy` while the page runs.
  - On the JavaScript backend, an array indexed by `bool` reads `undefined`, since the backend
    emits the boolean itself as the index. Arithmetic and comparison on that element give no
    error, so a number goes on as `NaN`. A write through such an index reaches no loop, and a loop
    over the items reads the first one wrong. So index such an array by an enum of two members, or
    read an `array[2, T]` by `ord`. Write `Side(ord(flag))` or `if flag: Yes else: No` for the
    enum. Never write `Side(flag)`, since that conversion keeps the boolean too.
  - On the JavaScript backend, a call to a `{.discardable.}` routine that ends a `for` body runs
    after the `continue` that should skip it. One that ends a `block` runs after such a `break`.
    Write `discard` before it.
  - On the JavaScript backend, a closure copies each object, `seq`, string, array or tuple that it
    captures, each time it is made. So capture the scalar fields that it reads, or an index.
  - On the JavaScript backend of Nim 2.4.0 and 2.4.2, a `let` in a closure aliases a captured
    object that the closure then changes. So the `let` shows that change, where value semantics
    keep the old value. 2.4.4 and the C backend copy. On 2.4.0 or 2.4.2, bind such a value
    through a routine that returns it.
  - The compiler reads names, and not the data that they point to. So a change through another
    name for the same data reaches a binding that copied nothing. That name can be a global, a
    call that takes nothing, or a second `ref`. A second `ref` that the compiler can trace to the
    first name, as `let b = a` or `idRef(a)`, makes the binding copy instead. One from another
    parameter, or from a call that does not take the first name, does not. Where another name can
    reach the source, bind the value through a routine that returns it, since that return copies.
- **A call that Nim runs again:** Nim runs a call again in the statements below, and each run can
  give another value. So bind the call to a `let` first, as `let i = next()`, then
  `records[i] = Record(count: 7)`. A call to `rand` gives another value too.
  - A pure call only costs its time again, unless the body of a loop changes what it reads. Where a
    call returns a `var` place, bind its address, as `let place = addr slot()`. A `let` of the
    place itself copies it.
  - In C and C++ from Nim 2.4.0 on, `records[next()] = Record(count: 7)` runs `next` twice. That
    holds where the type has a destructor, which a string or a `seq` field gives it. It frees one
    element and writes another, so a later read reaches freed memory.
  - In C and C++, `shapes[next()].kind = Kind.C` runs `next` twice, where `kind` is a discriminator.
    The check reads one element, and the write changes another.
  - On each backend, `for item in lists[next()].mitems` runs `next` again at each access. So do
    `mpairs`, `fields`, a closure iterator, and an iterator that takes `var` or `openArray`.
  - On the JavaScript backend, `for (name, value) in [("a", next()), ("b", next())]` makes the
    whole list again in each round. That holds where a tuple opens with a literal or a name. In C,
    it holds where the loop takes the index too, as `for i, row in [("a", next())]`.
  - On the JavaScript backend, `inc`, `dec`, `+=` and `-=` on an integer run a call in the place
    twice. So do `swap` and `move`, and the assignment of a whole object, tuple, array or set.
    After that assignment, two elements can share one object.
  - On the JavaScript backend, each argument that a routine takes as `var openArray` runs its calls
    twice. `lists[next()].sort` and `lists[next()][^1]` are such calls.
  - On the JavaScript backend, a `case` over a number runs its selector again for each test.
  - A template of the standard library can repeat its argument too, as `with`, `withValue` and
    `applyIt` do.
- **Parameters:** on the C backend, an object or tuple parameter over 24 bytes is a pointer, with or
  without `var`, unless `{.bycopy.}` marks it. A final object of 24 bytes or less is a copy, and an
  inheritable object is always a pointer. That holds by `ccgIntroducedPtr` of Nim 2.4.2, and probes
  confirm it. So take `var` only for a write, or to pass a large `{.bycopy.}` type by
  pointer.
- **Hot functions (VII.8, VII.9):** gcc turns a loop of constant stores into a bulk fill, and the
  default fill of `result` is one too. Where the count is fixed at build time and the emitted code
  shows that fill, generate the function from its semantic source. Where none exists, unroll the
  loop with a macro, or keep the fill and record its cost. Nim parses `{.unroll.}` and ignores it.
  To time one function alone, call it through a `{.volatile.}` variable of its procedure type.
- **Data:** read and write a Protocol Buffers message only through the types that `import_proto3`
  generates from its schema. Import both `protobuf_serialization` and
  `protobuf_serialization/files/type_generator` for it. Give an `optional` field its default with
  `get`, and catch `SerializationError` where the bytes come from outside.
- **Text format files:** have `protoc --encode` write the binary of a `.txtpb` file under `build/`
  at compile time, through `gorgeEx`. Check its exit code in `static: doAssert`, then read the file
  with `staticRead`. Never carry the binary through `staticExec`, which loses bytes. `nim check`
  runs no command, so write the read as `when defined(nimcheck): "" else: staticRead(path)`.
- **Writing text format files:** write binary through the types, and turn it into text with
  `protoc --decode`. Declare `protobuf-compiler` in the subcommand `system`. Never use
  `buf convert`, which drops a misspelt field and gives no error.
- **JSON:** no `JsonNode` leaves the module that speaks to the service that forces JSON.

## Tests

- A test file is `tests/test_<name>.nim`. Use `std/unittest` with `check`. The citation of an
  assertion trails it, two spaces after it, as `# 2.4` (IX.1).
- A stub of a matrix carries a testament header, as the stubs of the worked example do (IX.7).
  Leave `-r` out of `cmd`, because testament runs the binary itself. Leave out `batchable` and
  `joinable`, which `testament pattern` does not read.
- A placeholder test calls `skip()` and never `discard`, and its reason trails it (IX.9).
- A suite that samples seeds `std/random` with `randomize(0)` (IX.3).
- A test that cannot run under one configuration calls `skip()` there, with its reason, and puts
  its body in the other branch of `when` (IX.9).

## Worked example

The example below follows each rule of form of `AGENTS.md` and of this file. With Nim 2.4.4 on
`PATH`, this command passes both stubs:

```sh
testament pattern 'tests/test_*.nim'
```

Copy its shape, and not its domain.

`src/ring.nim`:

```nim
## Advance steps around ring of `MODULUS` steps, i.e. integers modulo `MODULUS`.
##
##   |-----------|----------|------------------------------------|
##   | Code      | Notation | Meaning                            |
##   |-----------|----------|------------------------------------|
##   | Step      | s        | position on ring, 0 .. MODULUS − 1 |
##   | x ⊕ y     | x ⊕ y    | advance x by y, modulo MODULUS     |
##   | s.inverse | −s       | step returning s to 𝟎              |
##   | 𝟎         | 0        | identity step                      |
##   |-----------|----------|------------------------------------|
##
##   Ring size is build-time define, so each size is its own build.
##     Cost: test matrix compiles once per size.
##   Plain `+` on steps is poisoned, so each sum reads `⊕` or `advance`.
##     Cost: one glyph to learn; in return no sum ignores modulus.
##   Cost model unread: no hot path; each operation is one addition and one modulo (unmeasured).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strformat

const MODULUS* {.define: "ring.modulus".} = 4  ## Count steps of ring; validated below.

# Validate ring size within library scope.
#   Code allows `1 .. high(int) div 2 + 1`; past it, sum of two positions overflows.
#   Ring of one step makes each law trivial, and suites walk every triple, so cost is cubic.
#   To lift either limit, change this check; past 16, sample triples in suites.
static:
  doAssert MODULUS in 2..16, &"Modulus should be in range 2..16; got `{MODULUS}`."


type Step* = distinct range[0..MODULUS-1]  ## Define position on ring of `MODULUS` steps.

const 𝟎* = Step(0)  ## Name identity step.

func `==`*(a, b: Step): bool {.borrow.}
  ## Compare steps by position.

func position*(s: Step): int {.inline.} = int(s)
  ## Read position of step.



#[ Ring ]#

func `⊕`*(x, y: Step): Step =
  ## Advance step `x` by step `y`, i.e. (x + y) mod MODULUS.
  Step((x.position + y.position) mod MODULUS)

func advance*(x, y: Step): Step {.inline.} = x ⊕ y
  ## Advance step by step; reach for name in prose, symbol in equations.


func inverse*(s: Step): Step =
  ## Read step that advances `s` back to `𝟎`, i.e. (MODULUS − s) mod MODULUS.
  Step((MODULUS - s.position) mod MODULUS)

func `+`*(x, y: Step): Step {.error: "Use `⊕` or `advance`; plain `+` ignores modulus.".}
  ## Poison plain sum of steps.
```

`tests/suites.nim`:

```nim
## Replicate ring laws of `ring.nim` header table under one ring size; each stub picks size.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/unittest
import ../src/ring


iterator items(t: typedesc[Step]): Step =
  ## Yield every step of ring, i.e. `MODULUS` steps, so `for a in Step:` reads as domain.
  for n in 0..<MODULUS: yield Step(n)



suite "Ring":
  test "advance is commutative and associative":
    for a in Step:
      for b in Step:  # `MODULUS`² pairs
        check a ⊕ b == b ⊕ a  # commutative
        check a.advance(b) == a ⊕ b  # alias forwards
        for c in Step:  # `MODULUS`³ triples
          check (a ⊕ b) ⊕ c == a ⊕ (b ⊕ c)  # associative


  test "identity and inverse":
    for a in Step:
      check a ⊕ 𝟎 == a  # identity
      check a ⊕ a.inverse == 𝟎  # inverse returns to identity
      check a.inverse.inverse == a  # involution


  test "poisons fail to compile":
    check not compiles(Step(0) + Step(1))  # plain sum poisoned
```

`tests/test_modulus_4.nim`, and its twins for rings of 2, 5 and 16 steps, since tests try each
end of a range:

```nim
discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:ring.modulus=4"
"""
## Run shared suite on ring of four steps.

{.experimental: "strictFuncs".}

include "suites.nim"
```
