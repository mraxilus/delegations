## Replicate names check as koch prints it, article where sentence ends, with words glossaries
##   admit. Renames that names check asks are knoller's, held in its suite.
##   Check itself is knoller's, and its cases are held in
##       `curator/knoller/tests/suites/test_names.nim`.
##   Here each rule renders through `toFindings`, as static pass prints it.
##   Acronym check (V.9) is overseer's, since it reads glossaries, so its cases are held here.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]
import ../../../knoller/src/knoller
import ../../src/[findings, names]


const CASES_BROKEN = """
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
  ## Hold every kind in case of another kind.
  ##   Copy of same fixture in `curator/knoller/tests/suites/test_names.nim`, whose check reads
  ##     it; fix to one is finished only when other is checked.


func breaches(source: string, exempt: seq[string] = @[]): seq[string] =
  ## Read each message static pass prints for names of source.
  ##   Messages come from names check, entry block, generation calls, then acronyms.
  let found = toFindings(
    checkNames("x.nim", source, exempt) & checkBlockEntry("x.nim", source) &
      checkGenerations("x.nim", source)
  )
  (found & checkAcronyms("x.nim", source, exempt)).mapIt(it.brief)



suite "Names":
  test "glossary gives exemptions from standards spans and terms":
    const glossary = "# d\n\n## Standards\n\n- **SI**, BIPM, 9th: `s` and `m` (Table 2), so " &
        "`ms`.\n- **Acronyms**, Architect: `3D`, `JSON` and `fps`.\n\n## Language\n\n" &
        "**Measurand**:\nOne.\n"
    let exempt = glossary.exemptionsGlossary
    for w in ["s", "m", "ms", "3D", "JSON", "fps", "Measurand"]: check w in exempt
    check "BIPM" notin exempt  # owner, not symbol
    check "# d\n\n## Standards\n\nRule of\n#795.\n\n- **SI**, BIPM, 9th: `s`.\n"
      .exemptionsGlossary == @["s"]  # number wrapped to line start closes no section (#1440)
    check "func toJSON() = discard\n".breaches(exempt).len == 0  # V.9, glossary admits it
    check "func toJSON() = discard\n".breaches.len == 1  # V.9, none admits it


  test "each rule of names prints its article where sentence ends, as koch prints it":
    for (source, message) in [
      ("proc f(dir_hint: int) = discard\n",
        "name coins abbreviation (V.6); got `dir_hint`; expect `directory`; help: spell each " &
          "word of the name in full"),
      ("func toJSON() = discard\n",
        "acronym stays only where glossary lists it (V.9); got `JSON` in `toJSON`; help: " &
          "propose it with /propose-term, or spell it out"),
      ("proc getGrade() = discard\n",
        "action is imperative verb and property is bare noun (V.3); got `getGrade`; help: name " &
          "the action by an imperative verb, and the property by a bare noun"),
      ("func gradeOf(m: Multivector): Grade = m.grade\n",
        "routine closes with `Of` only where it spells generic type (V.3); got `gradeOf`; help: " &
          "drop `Of` from the name of the routine"),
      ("proc constructSeeds(scene: var Scene) = discard\n",
        "`construct…` names compile-time routine returning data structure (V.3); got `proc " &
          "constructSeeds`; help: name the routine by the verb of its kind"),
      ("template defineKind(name: untyped) = discard\n",
        "`define…` names macro (V.3); got `template defineKind`; help: name the routine by the " &
          "verb of its kind"),
      ("macro emitCatalogue(): untyped = discard\n",
        "`emit…` names compile-time routine returning syntax tree, never macro (V.3); got `macro " &
          "emitCatalogue`; help: name the routine by the verb of its kind"),
      ("discard MESHES.emitObject(placed)\n",
        "call of `define…` or `emit…` is prefix call, as `emitFunc(name, docs)` (STYLE.md §5); " &
          "got `MESHES.emitObject`; help: write the call as a prefix call, its receiver as " &
          "first argument"),
      ("const LUT_GRADE = 1\n",
        "lookup table reads `lut_<value>_by_<key>` (V.5); got `LUT_GRADE`; help: name the " &
          "table `lut_<value>_by_<key>`"),
      ("func mixed(m: int): bool = true\n",
        "predicate `func` is `is…` in camel case (V.4); got `mixed`; help: name the predicate " &
          "`is…` in camel case"),
      ("proc f(quiet: bool) = discard\n",
        "boolean opens `is_`, `as_`, `should_`, `found_` or `has_` (V.4); got `quiet`; help: " &
          "open the name with `is_`, `as_`, `should_`, `found_` or `has_`"),
      ("var 𝐧 = 2\n", "notation holds over case only for immutable global (III.5); got `𝐧`; " &
        "help: give the global the case of its kind, or make it immutable"),
      ("type basis_digits = int\n", "type is `PascalCase` (V.1); got `basis_digits`; expect " &
        "`BasisDigits`; help: rename it to the case of its kind"),
      ("type Space = enum\n  base, Anti\n", "member is `PascalCase` (V.11); got `base`; expect " &
        "`Base`; help: rename it to the case of its kind"),
      ("type Pair[Key, V] = object\n", "placeholder is one capital letter (V.12); got `Key`; " &
        "help: name the placeholder by one capital letter"),
      ("type Algebra = int\nconst ALGEBRA = 1\n",
        "global never shares its word with type (V.10); got `ALGEBRA`; help: give the global a " &
          "word that no type takes"),
      ("proc f(a: Basis) =\n  let flags_a = a.toFlags\n",
        "name holding `a` in another representation leads with `a` (V.2); got `flags_a`; help: " &
          "lead the name with the value that it holds"),
      ("proc f(c: Basis) =\n  let flags_c = c.dual.toFlags\n",
        "name holding value in another representation leads with a name of its chain, `c` or " &
          "`dual` (V.2); got `flags_c`; help: lead the name with the value that it holds"),
      ("type ProverOf* = proc (pin: string): Prover {.closure.}\n",
        "type closes with `Of` only where alias of its instance takes its bare name (V.13); got " &
          "`ProverOf`; help: drop `Of` from the name of the type, or give its bare name to the " &
          "alias of its instance"),
      ("type\n  Mesh* = object\n  MeshSet* = object\n",
        "collection type takes plural of its member `Mesh` (V.6); got `MeshSet`; help: name the " &
          "collection by the plural of its member"),
      ("when isMainModule:\n  let verb = paramStr(1)\n",
        "entry block holds no binding (V.10); got `verb`; help: move the code that binds into " &
          "`proc main`"),
    ]:
      check source.breaches == @[message]  # short text of each, article in its summary


  test "exemptions are jargon, root glossary and glossary of path's own project":
    let glossaries = @[
      ("GLOSSARY.md", "# R\n\n## Standards\n\n- **S**: `ms`.\n\n## Language\n"),
      ("curator/overseer/GLOSSARY.md", "# A\n\n## Standards\n\n- **T**: `px`.\n\n## Language\n"),
      ("curator/teacher/GLOSSARY.md", "# P\n\n## Standards\n\n- **U**: `au`.\n\n## Language\n"),
    ]
    let exempt = glossaries.exemptions("curator/overseer/src/a.nim")
    check "ms" in exempt and "px" in exempt and "lut" in exempt
    check "au" notin exempt  # other project's glossary
