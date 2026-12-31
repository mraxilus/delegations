# TypeScript style

This file spells each decision of `AGENTS.md` in TypeScript. Each rule below names the decision
that it spells, as (VI.9).

## Language and toolchain

- Write TypeScript, for a target that forces JavaScript: a browser or a Node host. Never write
  plain JavaScript.
- Node runs each `.ts` file of a program, since it strips the types. So `erasableSyntaxOnly`
  refuses each construct that Node cannot strip, as `enum`. A page loads the JavaScript that
  `tsc` emits under `build/`, where `rewriteRelativeImportExtensions` turns each import of a
  `.ts` file into one of its `.js` file.
- The manifest is `package.json`, as the worked example shows. It holds `name`, `version`,
  `description`, `private`, `license`, `"type": "module"`, the pins of Node and npm under `engines`,
  and `devDependencies`. A licence that the list of the Software Package Data Exchange (SPDX)
  does not hold takes the prefix `LicenseRef-`.
- `.npmrc` sets `engine-strict=true`, so `npm ci` refuses each other version of Node or npm. It
  also sets `save-exact=true`, so `npm install` writes no range.
- The package manager is npm. Run `npm install --save-dev <package>` for a tool, and
  `package-lock.json` pins every package. Commit `package.json`, `package-lock.json` and `.npmrc`,
  and never `node_modules/`. `.gitignore` holds `node_modules/` and `build/`.
- `npm audit` reads the advisories of GitHub for each package of the lock, and needs the network.
  With `--offline` it reads none, and still prints `found 0 vulnerabilities` and exits 0.
- `npm view <package>@<version> dist.attestations` prints the attestation of one release, which
  links it to its source. It prints nothing where the release has none. `npm audit signatures`
  verifies each attestation, and gives a count that names no package. A verified registry signature
  alone gives no such link.
- The packages are `typescript` and `@types/node`, and `@playwright/test` where a check drives a
  page. Each other package waits for the Architect, as a codec of Protocol Buffers does. A Node
  built-in takes its `node:` form, as `node:fs`.
- `tsconfig.json` sets `strict`, `noUncheckedIndexedAccess` and `exactOptionalPropertyTypes`, so
  indexing and absence behave as IV.4 asks. It also sets each other check of the worked example.

## Gate

- The build script is `tools/build.ts`. Run it as `node tools/build.ts <subcommand>`. A script of
  `package.json` never holds its logic.
- The build script first compares `process.versions.node` with the pin under `engines`, so no other
  Node runs the gate in silence.
- The build script runs each tool on `process.execPath`, as `node_modules/typescript/bin/tsc`, so
  each tool comes from the lock. `npm ci --offline` restores `node_modules/` from the cache of npm,
  with no network.
- The subcommand `test` runs `tsc`, then `node --throw-deprecation --test` over each stub
  `tests/test_*.ts`. `tsc` takes the place of a compiler, so a type error fails `test` before any
  test runs. Node runs each stub in its own process, so a configuration fails by name.
- `--throw-deprecation` makes each deprecation fail the run. Node has no flag that does the same
  for each other warning, so such a warning prints and passes.

## Names

- The case of each kind (V.1):
  - a type and a member of a closed domain (a string literal of its union): `PascalCase`;
  - a callable: `lowerCamelCase`;
  - a local, a parameter and a field: `snake_case`;
  - a global: `SCREAMING_SNAKE_CASE`.
- The community of TypeScript spells a local and a field as a callable. This file follows V.1
  instead, so that the case tells a callable from a value. A name that JavaScript, the platform
  or a library defines, or calls by its spelling, keeps that spelling, as `valueOf` does.
- A getter is a routine, so it takes the case of a callable, as `inverse` does.
- A member that its class alone reads opens with `#`, which the run enforces. That mark is not a
  case, so V.1 holds. `tsc` holds no case, so reading holds each one.
- The verb of each recurring kind of routine (V.3):
  - `construct…`: a routine that builds and returns data at load;
  - `define…`: a routine that turns constructed data into functions or classes;
  - `emit…`: a routine that returns source text;
  - `from<Source>`: a static method that builds a value from another representation, and
    `new…` never appears;
  - `to<Target>`: a change of representation, with its subject first.
- A boolean opens with `is_`, `as_`, `should_`, `found_` or `has_`, since a local is in snake
  case (V.4). A mode is a field of an object of options, which each call names
  (`{ as_net: true }`). A predicate is `is…`, since it is a callable.
- JavaScript reads each Unicode letter of a name as written, so a variable that an equation names
  takes its glyph, as `𝐱` (III.5). TypeScript overloads no operator, so each operator of the
  notation is its named method, and the header table maps each glyph to it (III.1, III.2).
- The entry block of a program is `if (import.meta.main) {`, at the end of the module that
  defines `main`. It holds no binding, and calls `main()` (V.10).

## Docs and comments

- A doc takes one position for each shape of declaration (VI.9):
  - a module: a block of `//` comments at its top, before its imports;
  - a type, a class, a routine, a field, a global and a member of a class: a `/** */` doc on the
    lines before it.
- The mark of a doc says which tool reads it (VI.9):
  - `/** */` marks a doc, which the editor shows at each use, and which documentation tools read;
  - `//` and one space mark a comment, which no tool reads as a doc. No tool reads a doc of a
    module, so the header of a module is a comment.
- A run of bindings shares one `const` (X.5). That `const` takes one doc for all its names, on the
  line before it (VI.1). A binding may also take its own doc, on the line before the binding.
- A doc of one line stays on one line, as `/** Name identity step. */`. Each deeper nuance of an
  outline stands two spaces deeper, after its mark (VI.2).
- `tsc` reads no doc, so reading holds each one.
- A TODO is a plain comment that opens with `TODO:`, with its journal as an outline below it
  (VIII.3):

  ```ts
  // TODO: Cache totals by revision, not once per report.
  //   Expected: report loop skips one sum per invoice (unmeasured).
  //   Cost: one more cache that each restore must invalidate (II.6).
  //   Evidence needed: report time before and after, on largest batch.
  ```

## Form

- TypeScript ships no formatter, so each rule of Article X holds, and reading holds it. A
  formatter waits for the Architect, as each other package does.
- Indent by two spaces, and use no tabs (X.1).
- A first-tier banner is `// === Title Case ===`, and a second-tier banner is
  `// --- Title Case ---`. Each one stands alone on its line, at the indent of the code around it
  (X.2).
- Each statement ends with `;`, so no line joins the next by accident. A string takes single
  quotes, and a template literal only where it holds a value.
- A signature that does not fit puts its parameters on one line of their own. Where that line does
  not fit either, it puts one on each line. A call that does not fit keeps the breaks that you wrote
  while each line fits, and otherwise puts one argument on each line. A list with one item on each
  line takes a comma after the last (X.3). That comma keeps one item to a line, even where they fit.
- An expression that does not fit breaks after a binary operator. Each line after the first takes
  four spaces more than the line where the statement opens.
- A guard clause that continues, breaks or returns may stand on one line, with no brace (X.4).
  Each `&&` beside a `||` takes parentheses, and so does `!` over a binary expression.
- Imports come in the three groups of X.5: the built-ins of Node, then packages, then modules of
  the project. No blank line stands between the groups. Each group is in alphabetical order of its
  source, and the names inside each brace too (X.10). A type alone takes `import type`, as
  `verbatimModuleSyntax` asks.
- A relative import names its `.ts` file, as `'../src/ring.ts'`, since Node adds no extension.
- A brace of an object, an import or a type takes one space inside, as `{ length: MODULUS }`.
  That is the exception of this file to the spaces of X.9.
- The flags of `tsconfig.json` are a list that the language does not order, so they stand in
  alphabetical order (X.10).
- The block of one configuration is an `if` at module level on a `const` option. It runs once,
  at load (X.11).

## Idioms

- **Ladder:** take the weakest construct (IV.3). A `const` comes before a `let`, and `var` never
  appears. A `readonly` array or tuple comes before a mutable one, and a plain object type before
  a class. A function comes before a generator, a generator before a class with state, and that
  class before a decorator.
- **Order:** a function may call a function declared below it, since JavaScript hoists each
  declaration of a function. A `const` or a class is in its dead zone until its line runs. So a
  statement at module level that uses one comes after it (I.1).
- **Poison:** TypeScript overloads no operator (IV.1). `tsc` refuses `+` and each other binary
  operator of arithmetic on an object, and lets `<` and unary `-` through. So a value type takes
  `valueOf(): never`, whose body throws `TypeError` with each alternative. The run then refuses
  each comparison and each unary `-`, and a test holds that poison at run.
- A tempting method takes a parameter of type `never`, and a body that throws `TypeError` with
  the alternative. `tsc` then refuses each call of it.
- **Equality:** `===` compares two objects by identity. A value type of a small closed domain
  interns each value in a table built at load, so `===` compares values, as `Step` does. Each
  other value type takes a method `equals`, and reading refuses `===` on it.
- **Build-time option:** an environment variable `<LIBRARY>_<OPTION>`, read once at load into a
  `const` global with a default (II.5). Validate it at load, with one `throw` for each reason to
  fail, as the worked example does. No routine branches on it. The one exception is the option of
  assertions (Assertions below), which costs one test of a constant at each check. A page reads
  no environment, so its option is a `const` of a module that the build writes.
- **Distinct type:** a class with a `private` constructor wraps a primitive, and its static
  `from<Source>` refuses each value outside its domain (IV.2, IV.8). Define only the operations
  that the domain has.
- **Absence and floats:** return `T | undefined` for absence, and never `null`, `-1` or `NaN`
  (IV.4). Where a failed case still carries a value, return an object of the value and a named flag,
  as `{ value, is_converged }`. `noUncheckedIndexedAccess` gives each read of an index the type
  `T | undefined`, so each read checks. Compare floats with one function of the project, with an
  absolute and a relative tolerance (IV.5). `tsc` cannot refuse `===` on a `number`, so reading
  holds that rule.
- **Assertions:** Node has no switch that drops a check, as `python -O` does. So an expensive
  check runs under `if (SHOULD_ASSERT)`, a `const` that reads the option `<LIBRARY>_ASSERT` at
  load (IV.4, II.5).
- **Messages:** a template literal states its claim first, then quotes each value in backticks
  (IV.4). Never join a value to a message with `+`.
- **Storage:** a closed domain is a union of string literals in `PascalCase`, which a `readonly`
  tuple lists once (IV.6). `erasableSyntaxOnly` refuses `enum`, since Node cannot strip it. A
  table is a `readonly` array or a `ReadonlyMap`, built once, at load.
- **Shown words:** hold the words that a page or a window shows in a
  `Readonly<Record<Message, Readonly<Record<Language, string>>>>`, over two closed unions (XIII.1).
  `tsc` refuses a missing cell or row, and a test refuses an empty cell. A message that holds a
  value is a function with a `switch` over the language, and no `default`. Since the function
  declares that it returns `string`, `tsc` refuses a language with no branch. `supportedLocalesOf`
  of each service of `Intl` gives an empty list for a language that the service lacks (XIII.8).
- **Signatures:** annotate each parameter, each return and each exported binding, so that `tsc`
  checks each call. A routine of several parameters of one type takes one object of named
  fields, so each call names its arguments (X.3). A wrapper of one primitive converts by a
  positional call, as `Step.fromPosition(n)` does.
- **Fields:** a field with no default is required. An optional field takes `?`, and
  `exactOptionalPropertyTypes` refuses an `undefined` written into it.
- **Profiler:** profile from outside, as `node --cpu-prof`, so no module imports an instrument
  (VII.4).
- **Data:** no value from `JSON.parse` leaves the module that speaks to the service that forces
  JSON. That module checks each field, and returns a typed value.

## Tests

- A test file is `tests/test_<name>.ts`, and `node --test` runs it. A suite is a call of
  `describe('<subject>', …)`, and a test is a call of `test('<claim>', …)` inside it. An
  assertion is a call of `node:assert/strict`, and its citation trails it, two spaces after it,
  as `// 2.4` (IX.1).
- A stub of a matrix sets its option, imports the module that reads it, and checks it. Then it
  imports the suite with `await import(…)`, since a static import runs before the body of the
  stub (IX.7).
- A stub asserts the option that it set. So two stubs in one process fail by name, and never test
  one configuration twice.
- A placeholder test passes `{ skip: '<reason>' }`, and never holds an empty body (IX.9).
- A suite samples a large domain from a generator seeded by a named constant, and tries the edge
  cases first, such as zero (IX.3). Where a guard skips samples, the test counts each sample that
  passed, and checks the count against a named floor, as `FLOOR_REFUSALS` (IX.3). `Math.random`
  takes no seed, so the suite holds its own generator, as the worked example does. No verdict reads
  the clock (IX.12).
- The count of samples is a named constant beside its claims (IX.4).
- A test that cannot run under one configuration passes `{ skip: '<reason>' }` there, from the
  option.

## Worked example

The example below follows each rule of form of `AGENTS.md` and of this file. With each package
in the cache of npm, and with no network, each command below passes:

```sh
npm ci --offline
node_modules/.bin/tsc
node --throw-deprecation --test tests/test_modulus_*.ts
```

Copy its shape, and not its domain. Beside the files below, `.gitignore` holds `node_modules/` and
`build/`, and `npm install` writes `package-lock.json`.

`package.json`:

```json
{
  "name": "ring",
  "version": "0.1.0",
  "description": "Advance steps around a ring of a fixed count of steps.",
  "private": true,
  "license": "LicenseRef-Proprietary",
  "type": "module",
  "engines": {
    "node": "22.23.5",
    "npm": "10.9.9"
  },
  "devDependencies": {
    "@types/node": "22.20.2",
    "typescript": "7.0.2"
  }
}
```

`.npmrc`:

```ini
engine-strict=true
save-exact=true
```

`tsconfig.json`:

```json
{
  "compilerOptions": {
    "allowImportingTsExtensions": true,
    "erasableSyntaxOnly": true,
    "exactOptionalPropertyTypes": true,
    "lib": ["es2024"],
    "module": "nodenext",
    "noEmit": true,
    "noFallthroughCasesInSwitch": true,
    "noImplicitOverride": true,
    "noImplicitReturns": true,
    "noPropertyAccessFromIndexSignature": true,
    "noUncheckedIndexedAccess": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "strict": true,
    "target": "es2024",
    "types": ["node"],
    "verbatimModuleSyntax": true
  },
  "include": ["src", "tests", "tools"]
}
```

`src/ring.ts`:

```ts
// Advance steps around ring of `MODULUS` steps, i.e. integers modulo `MODULUS`.
//
// |---------|----------|------------------------------------|
// | Code    | Notation | Meaning                            |
// |---------|----------|------------------------------------|
// | Step    | s        | position on ring, 0 .. MODULUS − 1 |
// | advance | x + y    | advance x by y, modulo MODULUS     |
// | inverse | −s       | step returning s to 0              |
// | ZERO    | 0        | identity step                      |
// |---------|----------|------------------------------------|
//
// TypeScript overloads no operator, so each operator of notation is its named method.
// Ring size is environment option, read once at load, so each size is its own process.
//   Cost: test matrix runs one process per size.
// Each position is one interned step, so `===` compares positions.
//   Cost: ring holds `MODULUS` steps from load, at most 16.
// Order and negation of steps are poisoned at run, since checker lets `<` and unary `-` through.
//   Cost: each sort of steps names its key, and `−s` is `inverse`; no comparison ignores wrap.
// Cost model unread: no hot path; each operation is one addition and one remainder (unmeasured).

/** Hold ring size as text that caller set, so each message echoes it unchanged. */
const TEXT_MODULUS: string = process.env['RING_MODULUS'] ?? '4';

// Refuse ring size that is not decimal digits, since `Number` reads empty text as 0, `1e1` as 10.
if (!/^[0-9]+$/.test(TEXT_MODULUS)) {
  throw new TypeError(`Modulus should be integer; got \`${TEXT_MODULUS}\`.`);
}

/** Count steps of ring; validated below. */
export const MODULUS: number = Number(TEXT_MODULUS);

// Validate ring size within library scope.
//   Code allows 1 .. 2²⁷ − 1 on Node 22; past it, `Array.from` refuses table of steps.
//   Ring of one step makes each law trivial, and suites walk every triple, so cost is cubic.
//   To lift either limit, change this check; past 16, sample triples in suites.
if (MODULUS < 2 || MODULUS > 16) {
  throw new RangeError(`Modulus should be in range 2..16; got \`${MODULUS}\`.`);
}


/** Define position on ring of `MODULUS` steps. */
export class Step {
  /** Hold each step of ring, by position; built once, at load. */
  static readonly #steps: readonly Step[] = Array.from({ length: MODULUS }, (_, n) => new Step(n));

  /** Read position of step, i.e. 0 .. MODULUS − 1. */
  readonly position: number;


  /** Wrap position; only `fromPosition` reads table, so each position is one step. */
  private constructor(position: number) {
    this.position = position;
  }


  /** Read step at position; refuse position outside ring. */
  static fromPosition(position: number): Step {
    const step = Step.#steps[position];
    if (step === undefined) {
      throw new RangeError(`Position should be in range 0..${MODULUS - 1}; got \`${position}\`.`);
    }
    return step;
  }


  /** Advance `this` by `other`, i.e. (this + other) mod MODULUS. */
  advance(other: Step): Step {
    return Step.fromPosition((this.position + other.position) % MODULUS);
  }


  /** Read step that advances `this` back to `ZERO`, i.e. (MODULUS − this) mod MODULUS. */
  get inverse(): Step {
    return Step.fromPosition((MODULUS - this.position) % MODULUS);
  }


  /** Poison order and negation of steps; each comparison and unary `-` call this, and it throws. */
  valueOf(): never {
    throw new TypeError(
      'Ring has no order or arithmetic; use `advance` or `inverse`, or sort by `position`.',
    );
  }
}

/** Name identity step. */
export const ZERO: Step = Step.fromPosition(0);
```

`tests/suites.ts`:

```ts
// Replicate ring laws of `ring` header table under one ring size; each stub picks size.

import assert from 'node:assert/strict';
import { describe, test } from 'node:test';
import { MODULUS, Step, ZERO } from '../src/ring.ts';

/** Name sampling constants of suite. */
const
  /** Count integers drawn for each law over unbounded domain. */
  COUNT_SAMPLES = 200,
  /** Name least refusals of run; each draw falls outside ring, save at odds of 16 in 2³². */
  FLOOR_REFUSALS = COUNT_SAMPLES,
  /** Seed generator, so each run draws same integers. */
  SEED = 0,
  /** Name integers each draw tries first: zero, bounds of ring, and bounds of 32 bits. */
  EDGES: readonly number[] = [0, 1, -1, MODULUS - 1, MODULUS, -MODULUS, 2 ** 31 - 1, -(2 ** 31)];


/** Yield every step of ring, i.e. `MODULUS` steps, exhaustively. */
function* enumerateSteps(): Generator<Step> {
  for (let n = 0; n < MODULUS; n++) {
    yield Step.fromPosition(n);
  }
}


/** Yield `EDGES`, then `COUNT_SAMPLES` integers of 32 bits from generator seeded by `SEED`. */
function* drawIntegers(): Generator<number> {
  yield* EDGES;
  let state = SEED;
  for (let k = 0; k < COUNT_SAMPLES; k++) {
    // Mulberry32: one step of counter, then two rounds of multiply and shift.
    state = (state + 0x6d2b79f5) >>> 0;
    let mixed = Math.imul(state ^ (state >>> 15), state | 1);
    mixed ^= mixed + Math.imul(mixed ^ (mixed >>> 7), mixed | 61);
    yield ((mixed ^ (mixed >>> 14)) >>> 0) - 2 ** 31;
  }
}


/** Reduce integer to position on ring, i.e. x mod MODULUS, never negative. */
function reduce(x: number): number {
  return ((x % MODULUS) + MODULUS) % MODULUS;
}



describe('ring laws', () => {
  test('advance is commutative and associative', () => {
    for (const a of enumerateSteps()) {
      for (const b of enumerateSteps()) {  // `MODULUS`² pairs
        assert.equal(a.advance(b), b.advance(a));  // commutative
        for (const c of enumerateSteps()) {  // `MODULUS`³ triples
          assert.equal(a.advance(b).advance(c), a.advance(b.advance(c)));  // associative
        }
      }
    }
  });


  test('identity and inverse', () => {
    for (const a of enumerateSteps()) {
      assert.equal(a.advance(ZERO), a);  // identity
      assert.equal(a.advance(a.inverse), ZERO);  // inverse returns to identity
      assert.equal(a.inverse.inverse, a);  // involution
    }
  });


  test('reduction carries integer sum to advance', () => {
    const integers = [...drawIntegers()];
    for (const x of integers) {
      for (const y of integers) {  // each pair of draws, edges among them
        const sum = Step.fromPosition(reduce(x)).advance(Step.fromPosition(reduce(y)));
        assert.equal(sum, Step.fromPosition(reduce(x + y)));  // homomorphism
      }
    }
  });


  test('position outside ring is refused', () => {
    let count_refused = 0;
    for (const n of [...drawIntegers(), 0.5, Number.NaN]) {
      if (Number.isInteger(n) && n >= 0 && n < MODULUS) continue;
      assert.throws(
        () => Step.fromPosition(n),
        { name: 'RangeError', message: /Position should be in range/ },
      );
      count_refused++;
    }
    assert.ok(count_refused >= FLOOR_REFUSALS);  // guard skips few
  });


  test('order and negation are poisoned', () => {
    const [a, b] = [Step.fromPosition(0), Step.fromPosition(1)];
    const poison = { name: 'TypeError', message: /Ring has no order or arithmetic/ };
    assert.throws(() => a < b, poison);  // order, at run
    assert.throws(() => -a, poison);  // negation, at run
  });
});
```

`tests/test_modulus_4.ts`, and its twins for rings of 2, 5 and 16 steps, since tests try each
end of a range:

```ts
// Run shared suite on ring of four steps.

process.env['RING_MODULUS'] = '4';

/** Read ring size that module took from option. */
const { MODULUS } = await import('../src/ring.ts');
if (MODULUS !== 4) {
  throw new Error(`Stub should run alone in its process; got modulus \`${MODULUS}\`.`);
}
await import('./suites.ts');
```
