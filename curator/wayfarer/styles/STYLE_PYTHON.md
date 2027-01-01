# Python style

This file spells each decision of `AGENTS.md` in Python. Each rule below names the decision
that it spells, as (VI.9).

## Language and toolchain

- Write Python. Use TypeScript only where JavaScript is forced, in a browser or a Node host.
  Never write plain JavaScript.
- TypeScript keeps only what its target alone can do, such as the DOM and WebGL. Each derived
  value stays in Python, and reaches the page as a Protocol Buffers message. `tsconfig.json` sets
  `strict`, `noUncheckedIndexedAccess` and `exactOptionalPropertyTypes`. Scripts take base
  JavaScript, Node built-ins in their `node:` form, `typescript`, `@types/node` and
  `@playwright/test`, and nothing else. A codec of Protocol Buffers waits for the Architect, as
  each other package does.
- The TypeScript of a project takes npm. `package.json` pins Node and npm exactly under
  `engines`, as `"node": "22.23.5"` and `"npm": "10.9.9"`. `.npmrc` sets `engine-strict=true` and
  `save-exact=true`. Commit `package-lock.json`, and never `node_modules/`.
- `npm audit` reads the advisories of GitHub for each package of that lock, and needs the network.
  With `--offline` it reads none, and still passes. `npm view <package>@<version> dist.attestations`
  prints the link of one release to its source, and nothing where it has none.
- The manifest is `pyproject.toml`, as the worked example shows. It holds `name`, `version`,
  `description`, `license`, the pin `requires-python = "==3.15.2"` and `dependencies`. It also
  holds the group `dev`, the build backend `uv_build`, and the configuration of each tool.
- `.python-version` holds the version that `requires-python` pins. The key `required-version` of
  `[tool.uv]` pins uv itself.
- The package manager is uv. Run `uv add <package>` for a dependency, and `uv add --dev <tool>`
  for a tool. Pin each tool exactly in the group `dev`, and `uv.lock` pins every other package.
  Commit `pyproject.toml`, `uv.lock` and `.python-version`, and never `.venv/`.
- `uv audit` reads the advisories for each package of the lock, and needs the network. With
  `--output-format json` it gives the `GHSA` identifier of each one. Open that identifier at
  `github.com/advisories`, since an advisory there can read `Unreviewed`. uv calls the command
  experimental, so no step of the gate runs it.
- The source of a module lives in `src/<module>/__init__.py`, with an empty `py.typed` beside it,
  as `uv init --lib` writes them. `.gitignore` holds `__pycache__/` and `build/`. The folders of
  uv, ruff, pytest and hypothesis each tell git to ignore them, and ty writes none.
- A licence that the list of the Software Package Data Exchange (SPDX) does not hold takes the
  prefix `LicenseRef-`, because `uv_build` refuses an unknown term.

## Gate

- The build script is `tools/build.py`. Run it as
  `uv run --locked --offline tools/build.py <subcommand>`. `--locked` fails where `uv.lock`
  disagrees with the manifest, and `--offline` keeps uv off the network. A task runner, such as tox,
  nox or poe, never holds its logic.
- The build script runs each tool as `sys.executable -m <tool>`, so each tool comes from the
  environment that uv synced. The manifest of the worked example turns off three rules for
  `tools/`, since the build script runs tools and prints its report.
- The step of the formatter runs `ruff format --check`.
- The subcommand `test` runs `ruff check`, then `ty check`, then pytest once for each stub
  `tests/test_*.py`. ty takes the place of a compiler, so a type error fails `test` before any
  test runs. Each stub runs in its own process, so a configuration fails by name.
- `ty check` reads each Python file of the project, so the build script needs no entry in its
  configuration. `error-on-warning` of `[tool.ty.terminal]` makes each warning of ty fail the
  gate.

## Names

- The case of each kind (V.1):
  - a type and a member of an enum: `PascalCase`;
  - a callable: `lowerCamelCase`;
  - a local, a parameter and a field: `snake_case`;
  - a global: `SCREAMING_SNAKE_CASE`.
- Python Enhancement Proposal (PEP) 8 spells a callable as a local, and a member of an enum as a
  global. This file follows V.1 instead, so that the case tells a callable from a local. A call of
  a library keeps the spelling of that library, as `os.environ.get` does.
- A name that Python or a library calls by its spelling keeps that spelling. So a special method
  stays `__add__`, and a hook of pytest stays `pytest_configure`. A test opens with `test`, so
  that pytest finds it.
- A property is a routine, so it takes the case of a callable, as `inverse` does in the example.
- A name that its module does not export opens with `_`. That mark is not a case, so V.1 holds.
- `ruff check` holds the case of a type, a parameter and a local. It refuses `mixedCase` in a
  field, a member of an enum and a global, and reading holds the rest of their case. Its rule
  N802 asks a callable for `snake_case`, so the worked example turns it off, and reading holds
  the case of a callable.
- The verb of each recurring kind of routine (V.3):
  - `construct…`: a routine that builds and returns data at import;
  - `define…`: a decorator or a factory that turns constructed data into code;
  - `emit…`: a routine that returns source text, or a tree of `ast`;
  - `from<Source>`: a class method that builds a value from another representation, and
    `new…` never appears;
  - `to<Target>`: a change of representation, with its subject first.
- A boolean opens with `is_`, `as_`, `should_`, `found_` or `has_`, since a local is in snake
  case (V.4). A mode is a parameter after `*`, which each call must name (`as_net=True`). A
  predicate is `is…`, since it is a callable.
- Python folds each identifier by Normalization Form KC (NFKC) of Unicode (PEP 3131), so `𝐱` and
  `x` name one binding. Python also spells no operator in Unicode. So each name is American
  Standard Code for Information Interchange (ASCII), as `ruff check` holds. The header table
  keeps each glyph of the notation (III.1, III.5).
- The entry block of a program is `if __name__ == "__main__":`. It holds no binding, and calls
  `main()` (V.10).

## Docs and comments

- A doc takes one position for each shape of declaration (VI.9):
  - a module, a class and a routine: a docstring, as the first statement of its body;
  - a field, a global and a member of an enum: a docstring on the line after the binding, at its
    indent.
- The mark of a doc says which tool reads it (VI.9):
  - `"""` marks a docstring. Python keeps the docstring of a module, a class and a routine in
    `__doc__`. It keeps no docstring of a binding, but documentation tools and editors read it;
  - `#` and one space mark a comment, which no tool reads as a doc.
- Python has no keyword that groups bindings, so each binding takes its own doc (VI.1).
- `ruff check` holds that each public module, class and routine has a docstring. It also holds
  that its summary is imperative, and ends in a period (VI.1). Reading holds each other doc.
- The formatter puts the first level of the outline of a docstring at the indent of its quotes.
  Each deeper nuance stands two spaces deeper (VI.2).
- A TODO is a plain comment that opens with `TODO:`, with its journal as an outline below it
  (VIII.3):

  ```python
  # TODO: Cache totals by revision, not once per report.
  #   Expected: report loop skips one sum per invoice (unmeasured).
  #   Cost: one more cache that each restore must invalidate (II.6).
  #   Evidence needed: report time before and after, on largest batch.
  ```

## Form

- The formatter is `ruff format`. Its output wins over each rule of Article X that it settles
  (X.1, X.2, X.3, X.9). Those rules are the indent of four spaces, the breaks, the spaces and the
  blank lines. The formatter also sets the quotes, and the comma after a last item. Run
  `ruff format` before each commit.
- `line-length` sets the width of a line to 100 characters (X.1). The formatter wraps code, and
  `ruff check` holds the width of each comment and docstring.
- A first-tier banner is `# === Title Case ===`, and a second-tier banner is
  `# --- Title Case ---`. Each one stands alone on its line, at the indent of the code around it
  (X.2).
- A banner takes two blank lines on each side at module level, and one on each side inside a
  class. Write at least one blank line after it, or the formatter joins it to the next
  definition. So the two tiers differ by their mark alone.
- A call or a signature with a comma after its last item stays one item to a line (X.3). The
  formatter keeps the break of that comma.
- `ruff check` holds the parentheses around each `and` beside an `or` (X.4). Reading holds the
  rest of X.4.
- `ruff check` sorts the imports into the three groups of X.5, each in alphabetical order, with
  case aside. A `lazy` import follows the eager imports of its group.
- `__all__` lists each export in alphabetical order, with case aside (X.10). The sort of
  `ruff check` puts case first, so the worked example turns that rule off, and reading holds it.
- The block of one configuration is an `if` at module level on a `Final` option. It runs once, at
  import (X.11).

## Idioms

- **Ladder:** take the weakest construct (IV.3). A `Final` constant comes before a module
  variable, and a `tuple` or a `frozenset` before a `list`, a `set` or a `dict`. A frozen
  dataclass with slots comes before an ordinary class. A function comes before a generator, a
  generator before a class with state, and that class before a decorator or a metaclass.
- **Order:** a routine may call a routine defined below it, because Python finds the name at the
  call. An annotation may name a class defined below it, because Python reads each annotation late
  (PEP 649). A statement at module level runs at import, so each name that it uses comes first
  (I.1).
- **Lazy imports:** an import that only annotations use is `lazy` (PEP 810), as `ruff check` asks.
  So the module that it names loads only at its first use.
- **Poison:** give a tempting operator a parameter of type `Never`, and a body that raises
  `TypeError` with the alternative (IV.1). ty then refuses each use of the operator, and the run
  refuses it with the message. A test holds the poison with
  `# ty: ignore[unsupported-operator]` on one use, because ty fails on an ignore that it does not
  need.
- A tempting method takes `@deprecated("<alternative>", category=None)` instead. ty fails each
  call of it, and its message names the alternative. ty does not see a deprecated operator method
  through its operator, so an operator takes the parameter of type `Never`.
- **Build-time option:** an environment variable `<LIBRARY>_<OPTION>`, read once at import into a
  `Final` global with a default (II.5). Validate it at import, with one `raise` for each reason to
  fail, as the worked example does. No routine branches on it.
- **Distinct type:** a frozen dataclass with slots wraps a primitive, and refuses each value
  outside its domain in `__post_init__` (IV.2, IV.8). Define only the operators that the domain
  has, and ty refuses each other operator.
- **Absence and floats:** return `T | None` for absence, and never `-1` or `nan` (IV.4). Where a
  failed case still carries a value, return a `NamedTuple` with a named flag. Compare floats with
  `math.isclose`, with `rel_tol` and `abs_tol` both set to the tolerance (IV.5). Python cannot
  poison `==` on `float`, so reading holds that rule.
- **Assertions:** put an expensive check under `if __debug__:`. `python -O` drops that block, as
  it drops each `assert` (IV.4).
- **Messages:** an f-string states its claim first, then quotes each value in backticks (IV.4).
  Write `{x=}` where the value alone would not say which binding it is. Never join a value to a
  message with `+`.
- **Storage:** a closed domain is an `Enum` (IV.6). Its table is a `tuple`, or a mapping that
  only reads, and the module builds it once, at import. Python puts each object on the heap, so
  the gate holds in that shape alone.
- **Shown words:** hold the words that a page or a window shows in a mapping that only reads
  (XIII.1). It leads from `Message` to `Language` to `str`, over two closed `Enum`s. ty misses a
  gap there, so a loop over both enums raises at import for a cell that is missing or empty. A
  message that holds a value is a function with a `match` over the language. Its last case calls
  `assert_never(language)`, so ty refuses a language with no branch.
- **Signatures:** annotate each parameter and each return, as `ruff check` asks, so that ty
  checks each call. A dataclass of several fields takes `kw_only=True`, so each construction
  names its arguments (X.3). A wrapper of one primitive converts by a positional call, as
  `Step(3)` does.
- **Fields:** a field with no default is required, and each other field takes its default inline.
- **Profiler:** profile from outside, as `python -m cProfile`, so no module imports an instrument
  (VII.4).
- **Data:** no value from `json.loads` leaves the module that speaks to the service that forces
  JSON.

## Tests

- A test file is `tests/test_<name>.py`, and pytest runs it. A suite is a class `Test<Subject>`,
  and a test is one of its methods, `test<Claim>`. An assertion is a bare `assert`, and its
  citation trails it, two spaces after it, as `# 2.4` (IX.1).
- A stub of a matrix sets its option, imports the suite, and lists the suite in `__all__` (IX.7).
  The stubs of the worked example show it. Without `__all__`, the fix of `ruff check` deletes the
  import, as unused.
- A stub asserts the option that it set. So two stubs in one process fail at collection, and
  never test one configuration twice.
- A placeholder test calls `pytest.skip("<reason>")`, and never `pass` (IX.9).
- A suite samples a large domain with hypothesis, which also tries edge cases, such as zero
  (IX.3). `tests/conftest.py` loads one profile with `derandomize=True`, `database=None` and
  `deadline=None`. So each run draws the same samples, and no verdict depends on the clock
  (IX.12).
- A suite that samples without hypothesis takes its own `random.Random(0)` (IX.3).
- The count of samples is a named constant beside its claims, passed to `@settings` as
  `max_examples` (IX.4).
- `[tool.pytest]` sets `strict`, and turns each warning into a failure, so no warning passes in
  silence.
- A test that cannot run under one configuration skips there, with `pytest.mark.skipif` and its
  reason.

## Worked example

The example below follows each rule of form of `AGENTS.md` and of this file. With each package
in the cache of uv, and with no network, each command below passes:

```sh
uv sync --locked --offline
uv run --locked --offline ruff format --check
uv run --locked --offline ruff check
uv run --locked --offline ty check
for size in 2 4 5 16; do
  uv run --locked --offline python -m pytest "tests/test_modulus_$size.py" || exit 1
done
```

Copy its shape, and not its domain. Beside the files below, `.python-version` holds `3.15.2`,
`src/ring/py.typed` is empty, `.gitignore` holds `__pycache__/` and `build/`, and `uv lock` writes
`uv.lock`.

`pyproject.toml`:

```toml
[project]
name = "ring"
version = "0.1.0"
description = "Advance steps around a ring of a fixed count of steps."
license = "LicenseRef-Proprietary"
requires-python = "==3.15.2"
dependencies = []

[dependency-groups]
dev = [
    "hypothesis==6.170.27",
    "pytest==9.2.0",
    "ruff==0.17.6",
    "ty==1.1.0",
]

[build-system]
requires = ["uv_build==0.13.12"]
build-backend = "uv_build"

[tool.uv]
required-version = "==0.13.12"

[tool.ruff]
line-length = 100
src = ["src", "tests"]

[tool.ruff.lint]
select = ["ALL"]
ignore = [
    "COM812",  # Formatter owns trailing commas.
    "CPY001",  # Manifest names licence once.
    "EM",  # Fix would bind abbreviation `msg` (V.6).
    "ERA001",  # Work in progress may stay commented out (VIII.4).
    "FIX002",  # TODO is design journal (VIII.3).
    "N802",  # Callable takes lowerCamelCase (V.1).
    "RUF022",  # Sort of `__all__` counts case, and X.10 does not.
    "S101",  # Assertion holds internal impossibility (IV.4).
    "TD002",  # Git records who wrote each TODO.
    "TD003",  # TODO journal needs no issue (VIII.3).
    "TRY003",  # Class for each message prevents no mistake (IV.2).
]
allowed-confusables = ["−"]  # Notation keeps its minus sign (III.1).

[tool.ruff.lint.isort]
force-sort-within-sections = true  # Each group is alphabetical (X.5).
order-by-type = false  # Case does not count (X.10).

[tool.ruff.lint.per-file-ignores]
"tests/**" = ["PLR2004"]  # Stub names its configuration as literal.
"tools/**" = ["INP001", "S603", "T201"]  # Build script runs tools and prints report.

[tool.ruff.lint.pydocstyle]
convention = "pep257"

[tool.pytest]
strict = true
filterwarnings = ["error"]

[tool.ty.terminal]
error-on-warning = true  # Each warning fails gate.
```

`src/ring/__init__.py`:

```python
"""Advance steps around ring of `MODULUS` steps, i.e. integers modulo `MODULUS`.

|-----------|----------|------------------------------------|
| Code      | Notation | Meaning                            |
|-----------|----------|------------------------------------|
| Step      | s        | position on ring, 0 .. MODULUS − 1 |
| x + y     | x + y    | advance x by y, modulo MODULUS     |
| -s        | −s       | step returning s to 0              |
| ZERO      | 0        | identity step                      |
|-----------|----------|------------------------------------|

Ring size is environment option, read once at import, so each size is its own process.
  Cost: test matrix runs one process per size.
Order of steps is poisoned, since ring has no order.
  Cost: each sort of steps names its key; in return no comparison ignores wrap.
Cost model unread: no hot path; each operation is one addition and one modulo (unmeasured).
"""

from dataclasses import dataclass
import os
from typing import Final, Never

_TEXT_MODULUS: Final = os.environ.get("RING_MODULUS", "4")
"""Hold ring size as text that caller set, so each message echoes it unchanged."""

# Refuse ring size that is not decimal digits, since `int` also reads sign, spaces and `_`.
if not (_TEXT_MODULUS.isascii() and _TEXT_MODULUS.isdigit()):
    raise ValueError(f"Modulus should be integer; got `{_TEXT_MODULUS}`.")

MODULUS: Final = int(_TEXT_MODULUS)
"""Count steps of ring; validated below."""

# Validate ring size within library scope.
#   Code allows 1 and more, since `int` has no upper bound.
#   Ring of one step makes each law trivial, and suites walk every triple, so cost is cubic.
#   To lift either limit, change this check; past 16, sample triples in suites.
if MODULUS not in range(2, 17):
    raise ValueError(f"Modulus should be in range 2..16; got `{MODULUS}`.")


@dataclass(frozen=True, slots=True)
class Step:
    """Define position on ring of `MODULUS` steps."""

    position: int
    """Read position of step, i.e. 0 .. MODULUS − 1."""

    def __post_init__(self) -> None:
        """Refuse position outside ring."""
        if self.position not in range(MODULUS):
            raise ValueError(
                f"Position should be in range 0..{MODULUS - 1}; got `{self.position}`."
            )

    def __add__(self, other: Step) -> Step:
        """Advance `self` by `other`, i.e. (self + other) mod MODULUS."""
        return Step((self.position + other.position) % MODULUS)

    def advance(self, other: Step) -> Step:
        """Advance step by step; reach for name in prose, symbol in equations."""
        return self + other

    def __neg__(self) -> Step:
        """Read step that advances `self` back to `ZERO`, i.e. (MODULUS − self) mod MODULUS."""
        return Step((MODULUS - self.position) % MODULUS)

    @property
    def inverse(self) -> Step:
        """Read inverse of step; reach for name in prose, symbol in equations."""
        return -self

    def __lt__(self, other: Never) -> bool:
        """Poison order of steps; type `Never` makes checker refuse each use."""
        raise TypeError("Ring has no order; sort by `position` where order of positions is meant.")


ZERO: Final = Step(0)
"""Name identity step."""

__all__ = ["MODULUS", "Step", "ZERO"]
```

`tests/suites.py`:

```python
"""Replicate ring laws of `ring` header table under one ring size; each stub picks size."""

from typing import Final
lazy from collections.abc import Iterator

from hypothesis import given, settings
from hypothesis import strategies as st
import pytest

from ring import MODULUS, Step, ZERO

COUNT_SAMPLES: Final = 200
"""Count integers sampled for each law over unbounded domain."""


def enumerateSteps() -> Iterator[Step]:
    """Yield every step of ring, i.e. `MODULUS` steps, exhaustively."""
    for n in range(MODULUS):
        yield Step(n)


class TestRing:
    """Define suite of ring laws, over every step and over sampled integers."""

    def testAdvanceIsCommutativeAndAssociative(self) -> None:
        """Check advance over every pair and triple of steps."""
        for a in enumerateSteps():
            for b in enumerateSteps():  # `MODULUS`² pairs
                assert a + b == b + a  # commutative
                assert a.advance(b) == a + b  # alias forwards
                for c in enumerateSteps():  # `MODULUS`³ triples
                    assert (a + b) + c == a + (b + c)  # associative

    def testIdentityAndInverse(self) -> None:
        """Check identity, inverse and involution over every step."""
        for a in enumerateSteps():
            assert a + ZERO == a  # identity
            assert a + -a == ZERO  # inverse returns to identity
            assert a.inverse == -a  # alias forwards
            assert a.inverse.inverse == a  # involution

    @settings(max_examples=COUNT_SAMPLES)
    @given(st.integers(), st.integers())
    def testAdvanceAgreesWithIntegerSum(self, x: int, y: int) -> None:
        """Check that reduction modulo `MODULUS` carries integer sum to advance."""
        assert Step(x % MODULUS) + Step(y % MODULUS) == Step((x + y) % MODULUS)  # homomorphism

    @settings(max_examples=COUNT_SAMPLES)
    @given(st.integers(max_value=-1) | st.integers(min_value=MODULUS))
    def testPositionOutsideRingIsRefused(self, n: int) -> None:
        """Refuse each sampled position outside ring."""
        with pytest.raises(ValueError, match="Position should be in range"):
            Step(n)

    def testOrderIsPoisoned(self) -> None:
        """Refuse order of steps, at type check and at run."""
        with pytest.raises(TypeError, match="Ring has no order"):
            _ = Step(0) < Step(1)  # ty: ignore[unsupported-operator]  # unused ignore fails gate
```

`tests/conftest.py`:

```python
"""Load hypothesis profile that gives same verdict on same code."""

from hypothesis import settings

settings.register_profile("gate", database=None, deadline=None, derandomize=True)
settings.load_profile("gate")
```

`tests/test_modulus_4.py`, and its twins for rings of 2, 5 and 16 steps, since tests try each
end of a range:

```python
"""Run shared suite on ring of four steps."""

import os

os.environ["RING_MODULUS"] = "4"

from ring import MODULUS
from suites import TestRing

assert MODULUS == 4, f"Stub should run alone in its process; got modulus `{MODULUS}`."

__all__ = ["TestRing"]
```
