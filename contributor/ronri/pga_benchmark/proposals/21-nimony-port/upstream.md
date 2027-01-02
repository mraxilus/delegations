# Faults of Nimony that the port met

[Faults of Nim and Nimony (#1311)](https://github.com/mraxilus/delegations/issues/1311) lists each
fault of Nimony that this repository found, and the issue of each one holds its test. Each test ran
again on Nimony 6.0.0, commit `a02d1c5c4`, on 2026-12-31. Each one ran on master `a86153b3` of the
same day too, with the same result. Y57 ran on 2027-01-01, on 6.0.0 alone. This file holds the
result. Then it gives the cause, a workaround and a fix for the faults where the review found one.

- **Fixed.** Y7 (#1326): `export m except b` now hides a `b` that `m` re-exports. The port uses it.
- **Fixed in part.** Y24 (#1336): the form with a conversion works, and the form with an exported
  routine still fails.
- **Refused by design.** Y6 (#1325): a `static` parameter of a set is now an error of its own. The
  port holds its sets in an object (S9 of `deviations.md`).
- **Worse.** Y35 (#1359): the compiler now crashes, where it gave a message.
- **The other 20 still fail,** some with other words.

The port works around four of them: Y1, Y3, Y4 and Y11. Three more, Y8, Y10 and Y49, meet no code
that has the pragmas which Nimony gives for it. Twelve are new, from Y49 on, and the port works
around eight of those.

| Fault | What fails on 6.0.0 | In the port |
| --- | --- | --- |
| Y1 (#1320) | A constant `seq` of a `distinct` type does not fold | S9, L3 |
| Y3 (#1322) | A constant from a constant with private fields fails | S10 |
| Y4 (#1323) | A constant fails on `[]`, `[]=` or `items` of its module | S2 |
| Y8 (#1327) | `.borrow` in the body of a template runs at the definition | L5, `untyped` |
| Y9 (#1328) | A loop over an enum of 128 to 255 values breaks the contract of `..` | none |
| Y10 (#1329) | An importer cannot call a routine of an `{.untyped.}` template | L5, `dirty` |
| Y11 (#1330) | `in` on a set literal of `int` in `when` or `const` stops nimsem | L2 |
| Y14 (#1333) | A parameter typed by its default fails for a caller above | none |
| Y15 (#1334) | A `const` in n nested template calls runs 2^n times | none |
| Y49 | `T.high` in a template finds the `high` of Nimony for a `distinct` type | L6, `untyped` |
| Y50 | A constant in each of n modules in a chain runs 2ⁿ − 1 programs | S3, L3 |
| Y51 | `for e in E` takes its first step apart, and the loop can run 13 times slower | L8 |
| Y52 | A broken contract in a template names the line of the template alone | L7, a function |
| Y53 | A `static` parameter of a `distinct` type is not inferred | S9 |
| Y54 | `sqrt` runs in software in a build for a browser | none |
| Y55 | A global of about 1 MB with a default breaks memory in WebAssembly, in silence | none |
| Y56 | A search whose answer is constant runs at each call in WebAssembly | S11 |
| Y57 | `abs` of a float copies it through memory three times in a browser | B5 |
| Y58 (#2372) | A `static` parameter refuses a set, but takes an object that holds one | S9 |
| Y59 | A plugin gets a constant default of a `static` parameter as its name, not its value | S11 |
| Y60 | A contract with `in` or `<=` of sets is not decided as the program builds | L7 |

**Patches.** Those of Y1, Y3, Y4 and Y8 apply to 6.0.0 as they stand. A build with all four passes
the test of each one. It also passes the folders `const`, `consteval`, `templates` and `borrows` of
the tests of Nimony, as the build without them does. The patch of Y9 no longer applies. A section
names the commit that its line numbers and its patch belong to.

## Y1: A constant `seq` of a `distinct` type does not fold

**Cause,** by the lines of `1df3edf5`:

1. `semConstExpr` passes the value of each constant to `annotateConstantType` (`semconst.nim`
   138-151).
2. For a `distinct` type, that routine writes `(dconv` and the type. It unwraps a `conv` or an
   `hconv` that an evaluation put around the value (`expreval.nim` 1582-1590).
3. Likely, and not traced: a later pass sees the value that step 2 wrote. For a `seq`, `evalImpl`
   passes the address of its data through unchanged (1310-1320). So each element arrives as `(dconv
   Score (suf 1 "i64"))`.
4. Step 2 does not unwrap a `dconv`, so the element keeps it, and the error path reports it. For a
   `seq` from a block, and for a `distinct string`, that message names no position.

**Workaround.** Use `let` for the `seq`. Or keep a constant `seq` of the base type, and convert each
element where it is used.

**Fix.** The patch adds `DconvX` to the unwrap of step 2.

**Patch,** written for `1df3edf5`. Tests of Nimony: the 35 tests of `const` and `consteval`.

```diff
--- a/src/nimony/expreval.nim
+++ b/src/nimony/expreval.nim
@@ -1584,8 +1584,10 @@
         buf.addSymUse(sym, n.info)
         inc opened
         # a value computed by compile-time execution arrives as a `conv`
-        # to the distinct type (#2926); the `dconv` above replaces it
-        if n.isTagLit and n.exprKind in {ConvX, HconvX}:
+        # to the distinct type (#2926); the `dconv` above replaces it. A value
+        # that an earlier pass annotated, such as an element of a constant
+        # `seq`, arrives as a `dconv`.
+        if n.isTagLit and n.exprKind in {ConvX, HconvX, DconvX}:
           inc n
           skip n # type
         typ = decl.body
```

**Related:**

- nim-lang/nimony#2949, commit `e4f161c0`, which the patch extends. Its test is
  `const/tdistinctconv.nim`.
- nim-lang/nimony#2727, whose fix added the unwrap of `conv` for a range.

## Y3: A constant from a constant with private fields fails

**Cause,** by the lines of `2c5b3dca`:

1. A call or a block that does not fold goes to `executeExpr` (`exprexec.nim` 759), which builds a
   program that computes it.
2. `emitUsedDecls` copies each used declaration of the same module into that program (709-741). So
   the program holds the first constant with its value, which is an object constructor.
3. `rewriteTreeToIdents` turns each symbol into an identifier (160-201), and so also each field name
   of that constructor.
4. The object constructor skips the check of visibility for a field symbol, and not for a field
   identifier (`sem.nim` 5090-5099). So a private field is "undeclared". `len` and `data` of a `seq`
   are private too (`seqimpl.nim` 6-8).
5. For a field access, `rewriteTreeToIdents` already sets the token to `AlreadyChecked` (179-192).
   It has no such case for a constructor.
6. A constant of another module is imported, and not copied, so it works.

**Workaround.** Declare the first constant in another module, and import it.

**Fix.** The patch adds a case for `oconstr` to `rewriteTreeToIdents`. Each field name stays a
symbol, which counts as checked (`sem.nim` 5094-5096).

**Patch,** written for `2c5b3dca`. Tests of Nimony: the 35 tests of `const` and `consteval`.

```diff
diff --git a/src/nimony/exprexec.nim b/src/nimony/exprexec.nim
index 192e219..c7897ec 100644
--- a/src/nimony/exprexec.nim
+++ b/src/nimony/exprexec.nim
@@ -176,6 +176,27 @@ proc rewriteTreeToIdents(newDest: var TokenBuf; n: var Cursor; thisMod: string)
           emitSymAsIdent(newDest, n.symId, n.info, thisMod)
         else:
           rewriteTreeToIdents(newDest, n, thisMod)
+    elif n.exprKind == OconstrX:
+      # A copied constant value may set private fields (`len` and `data` of
+      # a `seq`). Keep each field name a Symbol: sem reads a Symbol as
+      # "visibility already checked", as it does for `AlreadyChecked` below.
+      newDest.addParLe(n.cursorTagId, n.info)
+      n.into:
+        if n.hasMore:
+          rewriteTreeToIdents(newDest, n, thisMod) # type
+        while n.hasMore:
+          if n.substructureKind == KvU:
+            newDest.addParLe(n.cursorTagId, n.info)
+            n.into:
+              if n.isSymbol:
+                newDest.addSymUse(n.symId, n.info)
+                inc n
+              while n.hasMore:
+                rewriteTreeToIdents(newDest, n, thisMod)
+            newDest.addParRi()
+          else:
+            rewriteTreeToIdents(newDest, n, thisMod)
+      newDest.addParRi()
     elif n.exprKind in {DotX, DdotX}:
       # The sub-compile runs under a synthesized module suffix, so a private
       # field's access token can no longer name a module the check would
```

**Related:**

- nim-lang/nimony#2230, commit `149dfb61`, which added `AlreadyChecked` for a field access.
- nim-lang/nimony#2866, commit `d5ebfc67`, which changed how the program copies declarations, and
  not this routine.

## Y4: A constant fails on `[]`, `[]=` or `items` of its module

**Cause,** by the lines of `2c5b3dca`:

1. A `const` of a module runs in the signature phase (`sem.nim` 5661-5665). In that phase,
   `semProcImpl` copies each body as it was parsed (`semdecls.nim` 1415-1427).
2. `emitUsedDecls` copies each declaration that the program of the constant needs (`exprexec.nim`
   709-741). For a raw body, `collectTopLevelIdents` resolves each identifier that the body spells
   (697-707).
3. A raw body spells `result[i] = v` as `(asgn (at result i) v)`, and `for x in b` as `(for b ...)`.
   No identifier names `[]`, `[]=` or `items`. So the program lacks them, and its build sees only
   those of `system`.
4. In the body of a routine, the constant runs in the body phase, where each call is a symbol. So
   the same constant works there.

**Workaround.** Put the type and its operators in a module of their own. Or put the `const` in the
body of a routine, which does not help for a generic type.

**Fix.** In the patch, an `at` node also resolves `[]` and `[]=` in the scope of the module, and a
`for` node also resolves `items` and `pairs`. It can copy a routine that the program does not use. A
wider fix would check the needed bodies before the copy, through a driver for routines in
`loadSymWithPhase` (`templates.nim` 524-535). Nobody tried it.

**Patch,** written for `2c5b3dca`. Tests of Nimony: the 35 tests of `const` and `consteval`.

```diff
diff --git a/src/nimony/exprexec.nim b/src/nimony/exprexec.nim
index 192e219..9635013 100644
--- a/src/nimony/exprexec.nim
+++ b/src/nimony/exprexec.nim
@@ -703,6 +703,18 @@
       for sym in topLevelSyms(s, n.strId): stack.add sym
     inc n
   else:
+    # Calls that a raw body makes without spelling the name of the callee:
+    # `x[i]` is `(at x i)`, `x[i] = v` is `(asgn (at x i) v)`, and
+    # `for x in c` calls `items` or `pairs`.
+    var implicit: seq[string] = @[]
+    if n.exprKind == AtX:
+      implicit.add "[]"
+      implicit.add "[]="
+    elif n.stmtKind == ForS:
+      implicit.add "items"
+      implicit.add "pairs"
+    for name in implicit:
+      for sym in topLevelSyms(s, pool.strings.getOrIncl(name)): stack.add sym
     n.loopInto:
       collectTopLevelIdents(s, n, stack)

```

**Generic type of the module, by the lines of `1df3edf5`:**

1. `emitUsedDecls` skips each instance of a generic routine or type, since the program finds the
   generic original in its imports (`exprexec.nim` 752-760).
2. The checked signature of a routine names only the instance, as `Pair[int64]`. So nothing copies a
   `Pair` of the module itself, and it is "undeclared". This fails in the body of a routine too, and
   the patch does not mend it. It has no run on `2c5b3dca`.
3. As the type of a result, the program copies `Pair`, and its type variable as a declaration of its
   own. That builds with all the patches, likely through the one of Y5.
4. Suggested, not tested: where `emitUsedDecls` skips an instance, push its generic original on the
   stack. `instantiationTypevars` gives the `(invoke …)` that names it (`exprexec.nim` 76-93). The
   program then copies an original of the module, and instantiates it.

**Related:**

- nim-lang/nimony#2866, commit `d5ebfc67`, which added `collectTopLevelIdents`.
- Row S2 of `deviations.md`, which gives what this fault forced on the port.

## Y8: `.borrow` in the body of a template runs at the definition

**Cause,** by the lines of `1df3edf5`:

1. For `.borrow` in generic code, the body waits for the instantiation. The gate in `semEmptyBody`
   reads only `c.routine.inGeneric` (`semdecls.nim` 1281).
2. `semProcImpl` gives each routine a fresh `SemRoutine`, with `inGeneric` at 0 (1351). A template
   raises it for its own routine only (1365-1366). So a `func` in the body of a template reads 0,
   and `semBorrow` runs at the definition (1289).
3. There each parameter has the type `T`, so `genBorrowedProcBody` finds no parameter of a
   `distinct` type (`semborrow.nim` 17), and the build stops.

**Workaround.** Use `{.untyped.}` with `inject` on each routine, or `{.untyped, dirty.}` with none.
`{.dirty.}` alone does not help.

**Fix.** In the patch, the gate also waits while `c.inGenericDefinition > 0`. So each expansion
checks the routine with concrete types. The patch mends the form `[T](t: typedesc[T])` with
`inject`. The form `(T: typedesc)` still gives "not a type". Without `inject`, the routine stays
invisible to the caller. The port uses the workaround (L5 of `deviations.md`).

**Patch,** written for `1df3edf5`. Tests of Nimony: the 20 tests of `templates` and the 15 of
`borrows`.

```diff
diff --git a/src/nimony/semdecls.nim b/src/nimony/semdecls.nim
index 4d50cd9..aead3ca 100644
--- a/src/nimony/semdecls.nim
+++ b/src/nimony/semdecls.nim
@@ -1280,8 +1280,11 @@
       inc it.n # skip DotToken
-    elif kind != TemplateY and c.routine.inGeneric > 0:
+    elif kind != TemplateY and (c.routine.inGeneric > 0 or c.inGenericDefinition > 0):
       # A generic routine's parameters are still typevars here, so there is no
       # distinct base to convert to. Leave the body empty and let each
       # instantiation build it: `checkGenericInst` runs with concrete types.
+      # A routine declared in a template body waits as well: its parameters
+      # can have the type of a template parameter, and each expansion checks
+      # the routine again with concrete types.
       # Templates are excluded: they carry `inGeneric > 0` unconditionally and
       # have no separate instantiation pass to defer to.
       takeTree dest, it.n
```

**Related:**

- nim-lang/nimony#2241, and nim-lang/nimony#2266, which added the gate for it and left templates on
  the old path.
- nim-lang/nimony#2906, items 5 and 7, of the same family. Commit `d06a2580` fixed item 7, and does
  not touch the gate.
- Y10, whose cause is another one. This patch does not mend it.

## Y9: A loop over an enum of 128 to 255 values breaks the contract of `..`

**Cause,** by the lines of `1df3edf5`:

1. `..` and `countup` require `b < high(T)`, unless `T` has spare bits (`iterators.nim` 14-20 and
   76-82). For 1 byte, the test is `ord(high(T)) < 127`, and for 2 bytes `< 32767`. Both are limits
   of a signed type.
2. An enum with no negative value has an unsigned storage: `uint8` up to 255, and `uint16` up to
   65535 (`semtypes.nim` 183-189).
3. `items` of an enum loops up to `high(E)`. At 128 values, `127 < 127` is false, so the prover
   reports "contract violated". But in a `uint8`, `inc` takes 127 to 128, and the loop ends. On
   master `96b0e562`, `items` runs, and `..` and `countup` still fail (#1328).
4. The doc comment of `..` exempts "an enum whose `high` is below what its storage holds" (25-27).
   The test does not follow it for an unsigned storage.
5. An enum of 32768 to 65535 values likely fails for the same reason. Nobody ran it.

**Workaround.** Loop over a set of all values, as `for e in {E.low..E.high}`. Or loop over the
ordinals with `..<`, and convert each one. Both also run on `941d128` and under Nim 2.4.0.

**Fix.** The patch accepts the unsigned limit where `low(T)` is not negative. The text of the
contract changes, so `tdotdothigh.msgs` and `tstringhigh_past.msgs` of `errmsgs` need the new text.
An enum of 256 values still fails, and so does a range that ends at `high` of a plain integer. Both
are right, since `inc` wraps there.

**Patch,** written for `1df3edf5`. Tests of Nimony: the folders `iter`, `enums`, `contracts`,
`sets`, `basics`, `rtchecks`, `sysbasics` and `errmsgs`.

```diff
diff --git a/lib/std/system/iterators.nim b/lib/std/system/iterators.nim
index 51df0fd7..d50a77cf 100644
--- a/lib/std/system/iterators.nim
+++ b/lib/std/system/iterators.nim
@@ -13,8 +13,8 @@ iterator `..<`*[T: Ordinal and Comparable and Orderable](a, b: T): T {.inline,

 iterator `..`*[T: Ordinal and Comparable and Orderable](a, b: T): T {.inline,
     requires: b < high(T) or
-      (sizeof(T) == 1 and ord(high(T)) < 127) or
-      (sizeof(T) == 2 and ord(high(T)) < 32767) or
+      (sizeof(T) == 1 and (ord(high(T)) < 127 or ord(low(T)) >= 0 and ord(high(T)) < 255)) or
+      (sizeof(T) == 2 and (ord(high(T)) < 32767 or ord(low(T)) >= 0 and ord(high(T)) < 65535)) or
       (sizeof(T) == 4 and ord(high(T)) < 2147483647) or
       (sizeof(T) == 8 and ord(high(T)) < 9223372036854775807),
     ensures: (a <= result and result <= b).} =
@@ -77,6 +77,6 @@
     requires: b < high(T) or
-      (sizeof(T) == 1 and ord(high(T)) < 127) or
-      (sizeof(T) == 2 and ord(high(T)) < 32767) or
+      (sizeof(T) == 1 and (ord(high(T)) < 127 or ord(low(T)) >= 0 and ord(high(T)) < 255)) or
+      (sizeof(T) == 2 and (ord(high(T)) < 32767 or ord(low(T)) >= 0 and ord(high(T)) < 65535)) or
       (sizeof(T) == 4 and ord(high(T)) < 2147483647) or
       (sizeof(T) == 8 and ord(high(T)) < 9223372036854775807),
     ensures: (a <= result and result <= b).} =
```

**Related:**

- nim-lang/nimony#2880, commit `41e0f254`, which added the contract.
- nim-lang/nimony#2749, closed, on the loop that never ends at `high(T)`.
- `for b in false..true`, which never ends, since C keeps `bool` at 1. The same exemption lets it
  pass, and this patch does not change that.

## Y10: An importer cannot call a routine of an `{.untyped.}` template

**Cause,** by the lines of `2c5b3dca`:

1. `makeTemplateSym` gives a routine in the body of an `{.untyped.}` template a global name
   (`sembasics.nim` 495-496), so that other modules find its expansion.
2. So the module holds two routines with an export marker, one in the body of the template and one
   from the expansion. The index of its `.s.nif` file lists both (`nifcoreparse.nim` 469-477).
3. Likely, and not traced: the importer takes both as candidates. A parameter of the first has the
   type `T.0` of the template, which sigmatch cannot load, and `isObjectType` asserts that it can
   (`sigmatch.nim` 305-307).
4. With `{.inject.}` or `{.dirty.}`, the body keeps the name as an identifier, so the index lists
   only the expansion.

**Workaround.** Put `{.inject.}` on each routine, or `{.dirty.}` beside `{.untyped.}` on the
template.

**Fix.** Suggested, not tested: leave a `SymbolDef` inside a `template` declaration out of the
index. The expansion has a fresh global name at module scope (`templates.nim` 73), so it stays
importable.

**Related:**

- nim-lang/nimony#2382, commit `417a81b8`, which added the global name. Nobody tested whether the
  crash came with it.

## Y11: `in` on a set literal of `int` in `when` or `const` stops nimsem

**Cause,** by the lines of `2c5b3dca`:

1. The set constructor gives `{32, 64}` the element type `int64`, which `semCurly` rejects as too
   large (`sem.nim` 4221-4224). The rule of `language.md` 716-718 gives it `range[0..255]`, and
   `sem.nim` 4219-4220 holds that rule only as a comment.
2. `in` expands to `contains`, which writes the type `set[int64]` as the first child of `(inset
   ...)` (`semcall.nim` 83-95). The check of that type then puts an error node there, which is
   likely and not proven (`semtypes.nim` 1170-1176).
3. `semConstBoolExpr` evaluates the condition before sem reports its errors (`semconst.nim` 57-62).
   `evalInSet` asserts that the first child is a set type (`expreval.nim` 741), and stops nimsem.
   `evalSetOp` holds the same assertion (823).

**Workaround.** Compare with `!=`, or give the constant and the literals a small type, as `int16`.
Or test against an array, as `[32, 64]`, which costs one compiled program.

**Fix.** Suggested, not tested, in two parts. First, `evalInSet` and `evalSetOp` return the first
child where it is an error node, and use `cannotEval` for any other type that is no set. That gives
messages in place of the crash. Second, implement the rule of the manual in `semCurly`, so that the
literal builds as in Nim 2.

**Related:**

- nim-lang/nimony#2192, fixed by nim-lang/nimony#2193, commit `44ae0da6`, which wrote the code that
  puts the error node there.

## Y14: A parameter typed by its default fails for a caller above

**Cause,** by the lines of `2c5b3dca`:

1. In the signature phase, `semExpr` copies a call and does not check it (`sem.nim` 5632-5636 and
   6028-6030). So its type stays `auto`.
2. For a parameter without a written type, `semLocal` takes the type of its default (`semdecls.nim`
   414-443). A literal has its type in that phase, and a call has `auto`.
3. Likely, and not traced: the body phase checks the declaration again only when it reaches it. An
   earlier call matches against `auto`, and `singleArgOnFormal` reports it (`sigmatch.nim`
   2501-2505).
4. `design.md` 12 says that Nimony needs no forward declaration. Nim 2.4.0 needs one here. With one,
   the program is valid in both, and Nimony refuses it with the same message.

**Workaround.** Write the type of the parameter. Only a caller above it, in the same module, needs
that.

**Fix.** Suggested, not tested: evaluate the default of such a parameter whole in the signature
phase, as `semTypeExpr` does for a type expression (`sem.nim` 1682-1697). A default that calls a
later routine can then fail.

**Related:**

- nim-lang/nimony#2928 and nim-lang/nimony#1905, both open, which are other faults of a default.

## Y15: A `const` in n nested template calls runs 2^n times

**Cause,** by the lines of `2c5b3dca`:

1. `semCall` checks each argument before it picks an overload, and keeps the tree from before the
   check (`semcall.nim` 1665-1689).
2. For an `untyped` parameter, `useArg` passes that first tree on, and drops the checked one
   (`sigmatch.nim` 1577-1585).
3. `semTemplateCall` then checks the expansion (`semcall.nim` 281-283). So each level checks its
   body twice, and each check of a `const` builds and runs its program (`exprexec.nim` 759-823).
4. The first check runs in the scope of the caller, before the template declares its names. So a
   program can run with a binding that the build never uses, and an instance can report an
   `{.error.}` that Nim 2 never meets.

**Workaround.** Put the `const` outside the template calls, as at module level. It then runs once.

**Fix.** Suggested, not tested, in two parts. Where each candidate takes `untyped` at a position,
skip the check of that argument. Where a typed overload competes, check it without side effects:
build no program, and make no instance.

**Related:**

- nim-lang/nimony#1136, commit `3432eeeb`, which chose this check on purpose. It closes
  nim-lang/nimony#1114, which names its side effects as the problem that remains. `language.md`
  4504-4505 says that such an argument "is not required to be type-checked".
- nim-lang/nimony#2655, closed and not merged. It would compile the program of a call once for each
  process, and still start it at each call. So it does not mend this, by its code alone.

## Y49: `T.high` in a template finds the `high` of Nimony for a `distinct` type

**Test.** A module declares `Rank = distinct int` and a template `high` of its own for it. A second
template, `last[T: Colour | Rank](t: typedesc[T]): T = T.high`, then gives 9223372036854775807 for
`Rank`. Nim 2.4.4 gives the value of the own template.

**Cause.** Not traced. The body likely binds `high` where the template is declared, since the enum
`Colour` already matches the `high` of `system`.

**Workaround.** Mark the template `{.untyped.}`, so each call looks `high` up for its own type. The
port does so.

## Y50: A constant in each of n modules in a chain runs 2ⁿ − 1 programs

**Test.** Module `m0` holds `const c0 = f0(1)`, and each next module holds a constant computed from
the one before. A clean build of 1 to 6 such modules runs 1, 3, 7, 15, 31 and 63 programs. It takes
0.4, 1.0, 2.2, 4.7, 10.0 and 20.7 s.

**Cause.** The program of a constant has a build and a cache of its own, `<module>.eval`. That build
checks each imported module again, and so runs each constant of those modules again.

**Workaround.** Keep one constant that needs a program in each chain, or use `let`.

**Fix.** Suggested, not tested: let the build of such a program read the checked modules of the
build that asks for it.

## Y51: `for e in E` takes its first step apart

**Test.** A routine negates an array of 16 floats, indexed by an enum, through `for e in E`. With
`-d:danger`, 200 million calls take 6.2 s. With an iterator that counts from 0 to 15, they take
0.46 s.

**Cause.** The C code holds the first step before the loop. gcc 13.3.0 then stores the result in
pairs that start at the second element. The copy of the result reads pairs that start at the first
one. Each such read waits for two stores, which is likely and not measured by a counter.

**Workaround.** Declare `iterator items(t: typedesc[E]): E` for the enum, as a loop over ordinals.

## Y52: A broken contract in a template names the line of the template alone

**Test.** `template get(a: untyped; i: int): untyped = a[pick(i)]` calls a `pick` that requires
`i < 4`. `get(a, 7)` gives "contract violated" at the line of the template. No line names the call,
where a type error adds "Trace: instantiation from here".

**Workaround.** Write a function in place of the template, as `[]` of the port does.

## Y53: A `static` parameter of a `distinct` type is not inferred

**Test.** With `Mask = distinct uint64` and `Box[M: static Mask]`, a call of
`func read[M: static Mask](b: Box[M])` fails: "does not match constraint Mask". The same code works
for `uint64`, and for an object.

**Workaround.** Use an object with one field.

## Y54: `sqrt` runs in software in a browser

**Test.** 20 million calls of `sqrt` take 39.4 s in Node 22.24.0, as JavaScript of a danger build.
Nim 2 takes 0.1 s. As WebAssembly they take 0.8 s.

**Cause.** `HardwareSqrt` of `lib/std/math/power.nim` leaves out a build for a browser. So `sqrt`
calls `sqrtBits64`, which works on the 64 bits of the number. JavaScript has `Math.sqrt`, and
WebAssembly has `f64.sqrt`.

**Workaround.** As JavaScript, `func root(x: float): float {.importjs: "Math.sqrt(#)".}` takes
0.09 s for the same calls.

## Y55: A large global with a default breaks memory in WebAssembly

**Test.** `var xs = default(array[200_000, float64])` at the top of a module, then `echo xs[7]`. As
JavaScript, the program ends with "stack overflow". As WebAssembly, it ends with "null function or
function signature mismatch", which names no cause. With 100 000 numbers it works.

**Cause.** Likely, and not traced: the module builds the default on its stack of 1 MB, and copies it
into the global. The JavaScript compares each frame with `SP_MIN`, the end of that stack. The
WebAssembly holds no such check, so the stack runs into the data below it.

**Workaround.** Mark the global `{.noinit.}`, since the memory of a new module is zero.

## Y56: A search whose answer is constant runs at each call in WebAssembly

**Test.** `get(m, A) + get(m, D)` reads two elements of an array by their constant indices:

```nim
type E = enum A, B, C, D
type S = object
  xs: array[4, float]
const SET: array[4, E] = [A, B, C, D]
func at(e: E): int {.inline.} =
  for i in 0..<4:
    if SET[i] == e: return i
  0
func get(m: S, e: static[E]): float {.inline.} = m.xs[at(e)]
proc sum(m: S): float {.exportc.} = get(m, A) + get(m, D)
```

`nimony -d:danger c` gives two loads and one sum, since gcc folds both searches. As WebAssembly,
`sum` keeps two loops, and `wasm-opt -O3` of Binaryen 123 keeps them too.

**Cause.** Likely, and not traced: no optimiser runs behind the WebAssembly of Nimony. The emitted
code also adds the constant 0 to addresses.

**Workaround.** Let a plugin write the offset itself, as the sums of the port and `typed.md` do.

## Y57: `abs` of a float copies it through memory in a browser

**Test.** `grade` of a multivector at rga4d reads 16 numbers through `abs`. As JavaScript of a
danger build it takes 1 396 ns in Node 22.24.0, and 160 with `if x < 0: -x else: x` in its place. As
WebAssembly it takes 346 and 55 ns. In C, `abs` is the faster one.

**Cause.** `abs` of `lib/std/system.nim` for `float64` clears the sign bit through two casts to
`uint64`. Each cast becomes a copy of 8 bytes through memory. JavaScript then masks a `BigInt`.
JavaScript has `Math.abs`, and WebAssembly has `f64.abs`.

**Workaround.** Compare with zero in a build for a browser, as `magnitude` of the port does.

## Y58: A `static` parameter refuses a set, but takes an object that holds one

**Test and patch.**
[The static set fault (#2372)](https://github.com/mraxilus/delegations/issues/2372)
holds two tests, a patch of three files, and what the tests of Nimony give with it.

**Cause.** `walkStatic` of `typeallowed.nim` looks for a set through tuples and arrays, and not
through objects. Commit `3a96b644` added it, and says that no compiler should decide when two sets
are equal. `evalBitSetImpl` of `expreval.nim` already turns a constant set into bits.

**Workaround.** An object with one field, and a call in `static` that builds it.

## Y59: A constant default of a `static` parameter reaches a plugin as its name

**Test.** `template show(a: static[int]; d: static[int] = D) {.plugin.}`, where `D` is a constant.
The plugin of `show(1)` reads `(stmts show 1 D.0.m)`. With `show(1, static D)` it reads the value.
With the default `static D`, the compiler says "default value of a `static` parameter must be a
constant expression".

**Workaround.** Write the argument at each call, or ask the compiler for the type (`needTypes`).

## Y60: A contract with `in` or `<=` of sets is not decided as the program builds

**Test.** `{.requires: b in B.bases.}` with a constant `b` that the set lacks. The program builds,
and stops as it runs. `{.requires: card(B.bases * {b}) == 1.}` stops the build. In a `when`, all
three forms give their answer.

**Workaround.** Count the common part, as `[]` of the port does.

## Thirteen more faults

The review of the port met these on `1df3edf5`, and wrote no entry for them. The issue of each one
holds its test. This list adds what the review found of the cause, and which text of Nimony the
result breaks. Each one still fails on 6.0.0, and Y24 in one of its two forms.

- **Y24 (#1336).** The program of `int(grade(2))` returns `(conv Grade 2)`, and the conversion
  around the call does not look through it (`expreval.nim` 1095-1150). A block form builds. Near
  nim-lang/nimony#2926, closed. On 6.0.0 the form with a conversion works.
- **Y27 (#1351).** Nested `mapIt` fails with "Type mismatch" inside `sequtils.nim`, and with "not a
  type" on `2c5b3dca`.
- **Y28 (#1352).** An undeclared routine inside a conversion gives "got: auto".
- **Y29 (#1353).** A routine that the body of a template declares is not visible to the caller,
  against `language.md` 4590-4598. `{.inject.}` on the routine makes it visible.
- **Y30 (#1354).** `language.md` 3179-3181 says that an undecided contract keeps a guard at run
  time. nim-lang/nimony#2880 says that an unknown bound is not checked outside a module of
  `staticContracts`.
- **Y32 (#1356).** In a type position, sem reads `sizes[0]` as a type before any fold. On `2c5b3dca`
  the message was "invalid array index type".
- **Y35 (#1359).** On 6.0.0 the compiler crashes in `nifcore.nim`. On `1df3edf5`, the program of the
  constant held the type, and none of the borrowed operators that `..` needs since
  nim-lang/nimony#2915. It builds on `941d128`, and in a module that imports the type.
- **Y37 (#1361).** The checksum of a module holds the body of an inline or a generic routine only
  (`nifindexes.nim` 84-87). Near nim-lang/nimony#1878, closed.
- **Y42 (#1366).** `differences.md` 58-65 says that a value bound to a range carries a proof
  obligation. Near nim-lang/nimony#2856, closed.
- **Y43 (#1367).** `language.md` 2141-2144 says that a failed conversion raises, or fails at compile
  time. A value at run time passes too.
- **Y45 (#1369).** The same line builds in a routine. nim-lang/nimony#1553, closed, had this message
  for `when`.
- **Y47 (#1371).** A literal argument works.
- **Y48 (#1372).** `language.md` 2196 allows `addr` of an l-value, and `addr v.elements[1]` builds.
  A result type of `var float` does not help.
