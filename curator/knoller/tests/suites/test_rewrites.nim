## Hold edits and rename planner to their contract.
##   Each edit applies to source as given, in any order.
##   Rename is planned whole from what semantic pass resolves, or refused whole with reason.
##     Rename is never planned or refused in part.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils, tables, unittest]
import ../../src/knoller/[edits, rewrites, rules, symbols, tokens]


const  #  Hold module, its user, and rename that reaches both.
  DECLARING = "proc f*(ctx: int): int =\n  ## Read `ctx` back.\n  ctx + 1\n"
    ## Declare parameter `ctx` in file, and name it in its doc.
  USING = "import ./a\nlet ctx = 2\necho f(ctx)\n"
    ## Name other symbol `ctx` in file, which rename leaves.
  RENAME = Rename(
    path: "p/a.nim",
    line: 1,
    column: 8,
    name: "ctx",
    renamed: "context",
    rule: Rule.Abbreviation,
  )
    ## Hold rename of parameter `ctx` to `context`.


func answers(): Table[string, Answer] =
  ## Answer semantic pass gives both files: parameter in one, global in other.
  let
    parameter = Symbol(kind: "skParam", name: "a.f.ctx", file: "/r/p/a.nim", line: 1, column: 8)
    global = Symbol(kind: "skLet", name: "b.ctx", file: "/r/p/b.nim", line: 2, column: 4)
  result["p/a.nim"] = Answer(path: "p/a.nim")
  result["p/a.nim"].symbols[(1, 8)] = parameter
  result["p/a.nim"].symbols[(3, 2)] = parameter
  result["p/a.nim"].globals["context"] = @[]
  result["p/b.nim"] = Answer(path: "p/b.nim")
  result["p/b.nim"].symbols[(2, 4)] = global
  result["p/b.nim"].symbols[(3, 7)] = global


func planBoth(
  declaring = DECLARING, answers = answers(), fenced = initTable[string, seq[int]]()
): Plan =
  ## Plan `RENAME` over both files.
  planRename(RENAME, [("p/a.nim", declaring), ("p/b.nim", USING)], answers, fenced)



suite "Internal: Rewrites":
  test "edits apply to source as given, in any order; insertions at one offset by rank":
    let
      source = "let v = x.float.int\n"
      edits = @[
        Edit(first: 8, after: 8, text: "float(", rank: -7),
        Edit(first: 9, after: 15, text: ")"),
        Edit(first: 8, after: 8, text: "int(", rank: -11),
        Edit(first: 15, after: 19, text: ")"),
      ]
    check source.applied(edits) == "let v = int(float(x))\n"  # outer opens first
    check source.applied(edits.reversed) == "let v = int(float(x))\n"  # order given is none
    check source.applied([Edit(first: 8, after: 9, text: "y")]) == "let v = y.float.int\n"
    check source.applied([]) == source


  test "replacement given twice applies once, and insertion given twice applies twice":
    # Case as found (K2 of #1549): renames of two overloads wrote one named argument each, so
    #     `keepEnd` became `keep_endd`.
    let
      source = "f(ctx = 1)\n"
      edit = Edit(first: 2, after: 5, text: "context")
    check source.applied([edit, edit]) == "f(context = 1)\n"
    let opened = Edit(first: 2, after: 2, text: "(")
    check source.applied([opened, opened]) == "f(((ctx = 1)\n"  # two wrappers open alike


  test "rename asks every site of old name in scope, and globals of new name in declaring file":
    let queries = RENAME.queries([("p/a.nim", DECLARING), ("p/b.nim", USING)])
    check queries.len == 2
    check queries[0].sites == @[(1, 8), (3, 2)] and queries[0].names == @["context"]
    check queries[1].sites == @[(2, 4), (3, 7)] and queries[1].names.len == 0


  test "rename writes declaration, each use resolving to it, and mention in backticks":
    let plan = planBoth()
    check plan.refusal.len == 0
    check DECLARING.applied(plan.edits["p/a.nim"]) ==
      "proc f*(context: int): int =\n  ## Read `context` back.\n  context + 1\n"
    check "p/b.nim" notin plan.edits  # other symbol of same name stays
    check plan.lines == @[("p/a.nim", 1), ("p/a.nim", 3)]


  test "named argument and constructor field resolve through callee they name":
    let
      declaring = "proc f*(ctx: int): int = ctx\n"
      calling = "import ./a\nlet ctx = 2\necho f(ctx = ctx), g(ctx = 1)\n"
      routine = Symbol(kind: "skProc", name: "a.f", file: "/r/p/a.nim", line: 1, column: 5)
      other = Symbol(kind: "skProc", name: "b.g", file: "/r/p/b.nim", line: 9, column: 5)
      parameter = Symbol(kind: "skParam", name: "a.f.ctx", file: "/r/p/a.nim", line: 1, column: 8)
      global = Symbol(kind: "skLet", name: "b.ctx", file: "/r/p/b.nim", line: 2, column: 4)
      files = [("p/a.nim", declaring), ("p/b.nim", calling)]
    check RENAME.queries(files)[1].sites == @[(2, 4), (3, 7), (3, 13), (3, 21), (3, 5), (3, 19)]
    var named = initTable[string, Answer]()
    named["p/a.nim"] = Answer(path: "p/a.nim")
    named["p/a.nim"].symbols[(1, 8)] = parameter
    named["p/a.nim"].symbols[(1, 25)] = parameter
    named["p/b.nim"] = Answer(path: "p/b.nim")
    for site in [(2, 4), (3, 13)]: named["p/b.nim"].symbols[site] = global
    named["p/b.nim"].symbols[(3, 5)] = routine  # `ctx =` of `f` names its parameter
    named["p/b.nim"].symbols[(3, 19)] = other  # `ctx =` of `g` names `g`'s own
    let plan = planRename(RENAME, files, named, initTable[string, seq[int]]())
    check plan.refusal.len == 0
    check calling.applied(plan.edits["p/b.nim"]) ==
      "import ./a\nlet ctx = 2\necho f(context = ctx), g(ctx = 1)\n"


  test "named argument is parameter of overload that callee resolves to, never of its sibling":
    # Case as found (K2 of #1549): overloads share qualified name of parameter, `a.f.ctx`.
    let
      declaring = "proc f*(ctx: int): int = 1\nproc f*[T](s: T, ctx: int): int = 2\n"
      calling = "import ./a\necho f(ctx = 1), f(\"s\", ctx = 2)\n"
      files = [("p/a.nim", declaring), ("p/b.nim", calling)]
    var
      resolved = initTable[string, Answer]()
      renames = [RENAME, RENAME]
    (renames[1].line, renames[1].column) = (2, 17)
    for path in ["p/a.nim", "p/b.nim"]: resolved[path] = Answer(path: path)
    for (site, line, column) in [((2, 5), 1, 5), ((2, 17), 2, 5)]:
      resolved["p/b.nim"].symbols[site] =
        Symbol(kind: "skProc", name: "a.f", file: "/r/p/a.nim", line: line, column: column)
    for (line, column) in [(1, 8), (2, 17)]:
      resolved["p/a.nim"].symbols[(line, column)] =
        Symbol(kind: "skParam", name: "a.f.ctx", file: "/r/p/a.nim", line: line, column: column)
    let plans = renames.mapIt(planRename(it, files, resolved, initTable[string, seq[int]]()))
    check plans.allIt(it.refusal.len == 0)
    check calling.applied(plans[0].edits["p/b.nim"]) ==
        "import ./a\necho f(context = 1), f(\"s\", ctx = 2)\n"
    check calling.applied(plans[1].edits["p/b.nim"]) ==
        "import ./a\necho f(ctx = 1), f(\"s\", context = 2)\n"


  test "parameter of nested routine is its own, though answers spell its name apart":
    # Case as found by review of #1716: `plan.copyFile.dest` of parameter beside `a.plan.copyFile`
    #     of routine, so argument `dest =` stayed and named parameter of `os.copyFile`.
    #   Domain: routine of parameter, and routine of same name in other scope.
    let
      nested = "proc f() =\n  proc g(ctx: int) = discard\n  g(ctx = 1)\n"
      source = nested & "proc g(ctx: int) = discard\n"
      other = Symbol(kind: "skProc", name: "a.g", file: "/r/p/a.nim", line: 4, column: 5)
    for (callee, written) in [
      (Symbol(kind: "skProc", name: "a.f.g", file: "/r/p/a.nim", line: 2, column: 7), "context"),
      (other, "ctx"),
    ]:
      var
        rename = RENAME
        resolved = initTable[string, Answer]()
      (rename.line, rename.column) = (2, 9)
      resolved["p/a.nim"] = Answer(path: "p/a.nim")
      resolved["p/a.nim"].symbols[(2, 9)] =
          Symbol(kind: "skParam", name: "f.g.ctx", file: "/r/p/a.nim", line: 2, column: 9)
      resolved["p/a.nim"].symbols[(3, 2)] = callee
      resolved["p/a.nim"].symbols[(4, 7)] =
          Symbol(kind: "skParam", name: "a.g.ctx", file: "/r/p/a.nim", line: 4, column: 7)
      let plan = planRename(rename, [("p/a.nim", source)], resolved, initTable[string, seq[int]]())
      check plan.refusal.len == 0
      check source.applied(plan.edits["p/a.nim"]) ==
          source.replace(
            "proc g(ctx: int) = discard\n  g(ctx",
            "proc g(context: int) = discard\n  g(" & written
          )


  test "parameter whose type `using` gives keeps its name":
    # Case as found by review of #1716: `using ctx: int` stayed, so parameter lost its type.
    for (head, is_refused) in [
      ("proc f*(ctx) = discard\n", true),
      ("proc f*(ctx; b: int) = discard\n", true),
      ("proc f*(ctx, b) = discard\n", true),
      ("proc f*(ctx, b: int) = discard\n", false),  # group gives it type
      ("proc f*(ctx = 1) = discard\n", false),
    ]:
      for section in ["using ctx: int\n", ""]:
        var
          rename = RENAME
          resolved = initTable[string, Answer]()
        let
          source = head & section
          symbol = Symbol(kind: "skParam", name: "a.f.ctx", file: "/r/p/a.nim", line: 1, column: 8)
        resolved["p/a.nim"] = Answer(path: "p/a.nim")
        for site in [(1, 8), (2, 6)]: resolved["p/a.nim"].symbols[site] = symbol
        let
          files = [("p/a.nim", source)]
          plan = planRename(rename, files, resolved, initTable[string, seq[int]]())
        if is_refused and section.len > 0:
          check plan.refusal == "`using` gives type of parameter by its name"
        else: check plan.refusal.len == 0


  test "forward declaration and its routine take one name, by plan of either":
    # Case as found by probe of K2: Nim matches two only where parameters share names.
    #   Domain: parameter of first, then of second, whose lists break lines otherwise.
    let source = "proc f*(ctx: int): int  ## Of `ctx`.\nproc g(ctx: int) = discard\n" &
        "proc f(\n  ctx: int\n): int = ctx\n"
    var resolved = initTable[string, Answer]()
    resolved["p/a.nim"] = Answer(path: "p/a.nim")
    for (site, line, column) in [((1, 8), 1, 8), ((2, 7), 2, 7), ((4, 2), 4, 2), ((5, 9), 4, 2)]:
      let owner = if line == 2: "g" else: "f"
      resolved["p/a.nim"].symbols[site] =
        Symbol(kind: "skParam", name: "a." & owner & ".ctx", file: "/r/p/a.nim", line: line,
               column: column)
    # Call resolves to routine alone, so plan of forward declaration must write its argument too.
    let calling = "import ./a\necho f(ctx = 1)\n"
    resolved["p/b.nim"] = Answer(path: "p/b.nim")
    resolved["p/b.nim"].symbols[(2, 5)] =
        Symbol(kind: "skProc", name: "a.f", file: "/r/p/a.nim", line: 3, column: 5)
    for (line, column, lines) in [(1, 8, @[1]), (4, 2, @[4, 5, 2])]:
      var rename = RENAME
      (rename.line, rename.column) = (line, column)
      let
        files = [("p/a.nim", source), ("p/b.nim", calling)]
        plan = planRename(rename, files, resolved, initTable[string, seq[int]]())
      check plan.refusal.len == 0
      check source.applied(plan.edits["p/a.nim"]) ==
          "proc f*(context: int): int  ## Of `ctx`.\nproc g(ctx: int) = discard\n" &
          "proc f(\n  context: int\n): int = context\n"  # mention stays, since `g` keeps its own
      check calling.applied(plan.edits["p/b.nim"]) == "import ./a\necho f(context = 1)\n"
      check plan.lines.mapIt(it[1]) == lines  # plan of other one reports its own sites
      let fenced = planRename(rename, files, resolved, {"p/a.nim": @[0]}.toTable)
      check fenced.refusal == "`p/a.nim:1` is fenced"  # so neither is written
    # Cases as found by review of #1716: comment, last separator, or `;` for `,` parted pair.
    for (first, second, is_pair) in [
      ("(ctx: int, n = 1)", "(\n  ctx: int,  # Depth.\n  n = 1,\n)", true),
      ("(ctx: int; n = 1)", "(ctx: int, n = 1;)", true),
      ("(ctx: int, n = 1)", "(ctx: int, n = 2)", false),
      ("(ctx: int, n = 1)", "(ctx: int)", false),
    ]:
      let
        paired = "proc f*" & first & ": int\nproc f" & second & ": int = 1\n"
        line = if '\n' in second: 3 else: 2
        column = if '\n' in second: 2 else: 7
      var sites = initTable[string, Answer]()
      sites["p/a.nim"] = Answer(path: "p/a.nim")
      for (line, column) in [(1, 8), (line, column)]:
        sites["p/a.nim"].symbols[(line, column)] =
            Symbol(kind: "skParam", name: "a.f.ctx", file: "/r/p/a.nim", line: line, column: column)
      let plan = planRename(RENAME, [("p/a.nim", paired)], sites, initTable[string, seq[int]]())
      check plan.edits["p/a.nim"].len == (if is_pair: 2 else: 1)


  test "name through callee that may take field from elsewhere refuses rename":
    # Cases as found by probe of K2: field of heir and of alias stayed as written, and value
    #     holding routine kept name of its parameter.
    let
      declaring = "type\n  Base = object of RootObj\n    ctx: int\n  Heir = object of Base\n" &
          "    more: int\n  Same = Base\n  Other = object\n    more, ctx: int\n"
      field = Symbol(kind: "skField", name: "a.Base.ctx", file: "/r/p/a.nim", line: 3, column: 4)
      parameter = Symbol(kind: "skParam", name: "a.f.ctx", file: "/r/p/a.nim", line: 3, column: 4)
    for (declared, kind, name, line, refusal) in [
      (field, "skType", "Base", 2, ""),
      (field, "skType", "Heir", 4, "`p/b.nim:1` names it through `Heir`, which declares none"),
      (field, "skType", "Same", 6, "`p/b.nim:1` names it through `Same`, which declares none"),
      (field, "skType", "Other", 7, ""),
      (field, "skProc", "make", 9, ""),  # parameter of routine is no field
      (field, "skLet", "held", 9, ""),
      (parameter, "skLet", "held", 9, "`p/b.nim:1` names it through `held`, which declares none"),
      (parameter, "skType", "Other", 7, ""),
      (parameter, "skType", "Heir", 4, ""),  # constructor names no parameter
      (field, "skParam", "kind", 9, "`p/b.nim:1` names it through `kind`, which declares none"),
        # case as found by review of #1716: parameter `typedesc` constructs type it stands for
    ]:
      var
        rename = RENAME
        resolved = initTable[string, Answer]()
      (rename.line, rename.column) = (3, 4)
      for path in ["p/a.nim", "p/b.nim"]: resolved[path] = Answer(path: path)
      resolved["p/a.nim"].symbols[(3, 4)] = declared
      resolved["p/a.nim"].symbols[(8, 10)] = Symbol(kind: "skField", name: "a.Other.ctx")
      resolved["p/b.nim"].symbols[(1, 0)] =
        Symbol(kind: kind, name: "a." & name, file: "/r/p/a.nim", line: line, column: 2)
      let
        calling = "x" & name & "(ctx: 1)\n"
        site = (1, 0)
        plan = planRename(
          rename,
          [("p/a.nim", declaring), ("p/b.nim", calling)],
          resolved,
          initTable[string, seq[int]](),
        )
      check site in resolved["p/b.nim"].symbols and plan.refusal == refusal
      if refusal.len == 0: check ("p/b.nim" in plan.edits) == (name == "Base")


  test "callee is read in its own file, though path of other file ends as its path does":
    # Case as found by review of #1716: `sub/a.nim` was read as `a.nim`, whose type declares `ctx`.
    let
      base = "type Base* = object of RootObj\n  ctx*: int\n"
      files = [
        ("a.nim", "type Heir = object\n  ctx: int\n"),
        ("b.nim", base),
        ("sub/a.nim", "type Heir = object of Base\nlet a = Heir(ctx: 1)\n"),
      ]
      field = Symbol(kind: "skField", name: "b.Base.ctx", file: "/r/b.nim", line: 2, column: 2)
      heir = Symbol(kind: "skType", name: "a.Heir", file: "/r/sub/a.nim", line: 1, column: 5)
      rename = Rename(path: "b.nim", line: 2, column: 2, name: "ctx", renamed: "context",
                      rule: Rule.Abbreviation)
    var resolved = initTable[string, Answer]()
    for (path, _) in files: resolved[path] = Answer(path: path)
    resolved["a.nim"].symbols[(2, 2)] =
        Symbol(kind: "skField", name: "a.Heir.ctx", file: "/r/a.nim", line: 2, column: 2)
    resolved["b.nim"].symbols[(2, 2)] = field
    resolved["sub/a.nim"].symbols[(2, 8)] = heir
    check planRename(rename, files, resolved, initTable[string, seq[int]]()).refusal ==
        "`sub/a.nim:2` names it through `Heir`, which declares none"


  test "template naming field or argument by its parameter refuses rename of that name":
    # Case as found (K7 of #1549): `genOid(result, incr, fuzz)` of `std/oids` took `FUZZ`, so
    #     `result.fuzz` in template named field `FUZZ`.
    #   Domain: each place whose name template puts argument for, and each it does not.
    const said = "template `t` puts argument for `ctx` as name at `p/b.nim:"
    for (body, refusal) in [
      ("template t(r: var R, ctx: int) =\n  r.ctx = ctx\n", said & "2`"),
      ("template t(a, ctx: int): R = R(a: a, ctx: ctx)\n", said & "1`"),
      ("template t*[T](ctx: T): int {.dirty.} =\n  ## T.\n\n  f(cTx = ctx)\n", said & "4`"),
      ("template t(ctx: int): int = ctx + 1\nlet a = r.ctx\n", ""),  # field outside template
      ("template t(ctx: int): int =\n  ctx + 1\nf(ctx = 1)\n", ""),
      ("template t(r: var R, ctx: int) =\n  ctx.inc r.ctx", said & "2`"),  # last token of file
      ("template t(a: int): int = r.ctx\n", ""),  # name is no parameter
      ("template u() = discard\nfunc t(r: R, ctx: int): int = r.ctx + ctx\n", ""),
        # routine puts nothing
      ("template t(ctx: int): int =\n  let a = ctx\n  a.ord\n", ""),
    ]:
      let
        files = [("p/a.nim", DECLARING), ("p/b.nim", body)]
        text = RENAME.planText(files)
      check text.refusal == refusal and not text.is_clash
      if refusal.len > 0:
        check planRename(RENAME, files, answers(), initTable[string, seq[int]]()).refusal == refusal
      var respelled = RENAME
      respelled.renamed = "c_tx"  # Nim reads it as `ctx`, so argument still names field
      check respelled.planText(files).refusal.len == 0
      var local = RENAME
      local.is_local = true
      check local.planText(files).refusal == refusal  # argument may be local of other file
    var local = RENAME
    local.is_local = true
    let files = [("p/b.nim", USING), ("p/a.nim", DECLARING & "let context = 1\n")]
    check RENAME.planText(files).refusal.len == 0  # file read first names `ctx`, so pass decides
    check local.planText(files).refusal == "`context` already stands in `p/a.nim`"


  test "rename spans each site by its own spelling, which Nim reads as declared name":
    let
      declaring = "proc f*(tmp_dir: int): int = tmpDir + 1\n"
      rename = Rename(
        path: "p/a.nim",
        line: 1,
        column: 8,
        name: "tmp_dir",
        renamed: "temporary_directory",
        rule: Rule.Abbreviation,
      )
      parameter =
        Symbol(kind: "skParam", name: "a.f.tmp_dir", file: "/r/p/a.nim", line: 1, column: 8)
    var spelled = initTable[string, Answer]()
    spelled["p/a.nim"] = Answer(path: "p/a.nim")
    for site in [(1, 8), (1, 29)]: spelled["p/a.nim"].symbols[site] = parameter
    spelled["p/a.nim"].globals["temporary_directory"] = @[]
    let plan = planRename(rename, [("p/a.nim", declaring)], spelled, initTable[string, seq[int]]())
    check plan.refusal.len == 0
    check declaring.applied(plan.edits["p/a.nim"]) ==
      "proc f*(temporary_directory: int): int = temporary_directory + 1\n"  # `tmpDir` whole


  test "rename Nim reads as same name skips presence and shadow, since it changes no reading":
    let
      declaring = "proc f*(localValue: int): int = localValue\n"
      other = "let local_value = 2\n"
      rename = Rename(
        path: "p/a.nim",
        line: 1,
        column: 8,
        name: "localValue",
        renamed: "local_value",
        rule: Rule.CaseName,
      )
      parameter =
        Symbol(kind: "skParam", name: "a.f.localValue", file: "/r/p/a.nim", line: 1, column: 8)
      global = Symbol(kind: "skLet", name: "b.local_value", file: "/r/p/b.nim", line: 1, column: 4)
    var same = initTable[string, Answer]()
    same["p/a.nim"] = Answer(path: "p/a.nim")
    for site in [(1, 8), (1, 32)]: same["p/a.nim"].symbols[site] = parameter
    same["p/a.nim"].globals["local_value"] = @[global]  # one name to Nim already
    same["p/b.nim"] = Answer(path: "p/b.nim")
    same["p/b.nim"].symbols[(1, 4)] = global
    let plan = planRename(
      rename,
      [("p/a.nim", declaring), ("p/b.nim", other)],
      same,
      initTable[string, seq[int]](),
    )
    check plan.refusal.len == 0  # V.1
    check declaring.applied(plan.edits["p/a.nim"]) ==
      "proc f*(local_value: int): int = local_value\n"  # V.1
    check "p/b.nim" notin plan.edits  # other symbol keeps its spelling


  test "new name shadows global or enum member, never field, parameter or local of other scope":
    for (symbol, refusal) in [
      (Symbol(kind: "skField", name: "camera.SphereWorld.context"), ""),
      (Symbol(kind: "skParam", name: "osdirs.walkDir.context"), ""),
      (Symbol(kind: "skLet", name: "m.run.context"), ""),
      (Symbol(kind: "skProc", name: "m.context"), "`context` would shadow `m.context`"),
      (Symbol(kind: "skEnumField", name: "m.Mode.context"),
        "`context` would shadow `m.Mode.context`"),
    ]:
      var nested = answers()
      nested["p/a.nim"].globals["context"] = @[symbol]
      check planBoth(answers = nested).refusal == refusal  # bare name reaches global and member


  test "rename to keyword or to implicit `result` is refused, as compiler reads either otherwise":
    for (renamed, refusal) in [
      ("type", "`type` is keyword"),
      ("t_ype", "`t_ype` is keyword"),
      ("result", "`result` names implicit result of routine"),
    ]:
      var rename = RENAME
      rename.renamed = renamed
      let files = [("p/a.nim", DECLARING), ("p/b.nim", USING)]
      check planRename(rename, files, answers(), initTable[string, seq[int]]()).refusal == refusal
    check not "Type".isKeyword  # first letter exact, so `Type` is name


  test "rename is refused whole where any site, or new name, cannot be proved":
    var unresolved = answers()
    unresolved["p/a.nim"].reason = "undeclared identifier"
    check planBoth(answers = unresolved).refusal == "declaring file does not compile on its pin"
    var unknown = answers()
    unknown["p/b.nim"].symbols.del((3, 7))
    check planBoth(answers = unknown).refusal == "`p/b.nim:3` resolves to no symbol"
    var implicit = answers()
    implicit["p/a.nim"].symbols[(3, 2)] = Symbol(kind: "skIterator", name: "iterators.items")
    check planBoth(answers = implicit).refusal ==
      "`p/a.nim:3` resolves to `iterators.items`, which its token does not name"  # `for x in ctx`
    check planBoth(DECLARING & "let s = &\"{ctx + 1}\"\n").refusal ==
      "`p/a.nim:4` names `ctx` inside interpolated string"  # strformat reads it, no token stands
    check planBoth(DECLARING & "let s = \"a\" & \"{ctx}\"\n").refusal.len == 0  # plain string
    check planBoth(DECLARING & "let s = \"a\"&\"{ctx}\"\n").refusal.len == 0  # glued `&` joins
    var elsewhere = answers()
    elsewhere["p/a.nim"].symbols[(1, 8)].line = 9  # site uses name declared on other line
    check planBoth(answers = elsewhere).refusal == "`p/a.nim:1` names symbol declared elsewhere"
    var shadowing = answers()
    shadowing["p/a.nim"].globals["context"] = @[Symbol(kind: "skProc", name: "m.context")]
    check planBoth(answers = shadowing).refusal == "`context` would shadow `m.context`"
    let present = DECLARING & "let context = 1\n"
    check planBoth(present).refusal == "`context` already stands in `p/a.nim`"
    let respelled = DECLARING & "let conText = 1\n"  # Nim reads it as new name
    check planBoth(respelled).refusal ==
      "Nim reads `context` as `conText`, which already stands in `p/a.nim`"  # spelling file holds
    check planBoth(fenced = {"p/a.nim": @[2]}.toTable).refusal == "`p/a.nim:3` is fenced"
    let wide = DECLARING.replace("  ctx + 1", "  ctx + " & "1".repeat(92))
    check planBoth(wide).refusal.endsWith("would cross 100 characters")
    check planBoth(wide).edits.len == 0  # nothing planned in part


  test "rename text refuses is refused before semantic pass, as pass refuses it":
    # Case (#1128): on PGA library at `7ef9f4db`, three cut renames of `antiscalar` asked
    #     `nimsuggest`, 4.6 s in all.
    #   Each asked it, and was refused since `scalarAnti` stands in declaring file of `antiscalar`.
    #   Domain: each refusal text decides before pass, as `planRename` orders them.
    #   Domain also holds each rename pass decides:
    #     File before declaring file naming old name.
    #     New name standing in other file alone.
    #     New name Nim reads as old one.
    #     New name standing nowhere.
    #   Keyword and `result` clash too, since fix refuses that very name (#1138).
    let
      present = DECLARING & "let context = 1\n"
      respelled = DECLARING & "let conText = 1\n"
      interpolated = DECLARING & "let s = &\"{ctx + 1}\"\n"
    for (declaring, other, renamed, is_first, refusal, is_clash) in [
      (DECLARING, USING, "type", true, "`type` is keyword", true),
      (DECLARING, USING, "result", true, "`result` names implicit result of routine", true),
      (present, USING, "context", true, "`context` already stands in `p/a.nim`", true),
      (respelled, USING, "context", true,
        "Nim reads `context` as `conText`, which already stands in `p/a.nim`", true),
      (interpolated, USING, "context", true,
        "`p/a.nim:4` names `ctx` inside interpolated string", false),
      (present, USING, "context", false, "", false),  # other file names `ctx` first
      (DECLARING, USING & "let context = 1\n", "context", true, "", false),  # pass decides
      (DECLARING & "let cTx = 1\n", USING, "cTx", true, "", false),  # Nim reads it as `ctx`
      (DECLARING, USING, "context", true, "", false),  # stands nowhere
    ]:
      var rename = RENAME
      rename.renamed = renamed
      let
        files =
          if is_first: @[("p/a.nim", declaring), ("p/b.nim", other)]
          else: @[("p/b.nim", other), ("p/a.nim", declaring)]
        text = planText(rename, files)
      check text.refusal == refusal and text.is_clash == is_clash
      check text.edits.len == 0 and text.lines.len == 0
      if refusal.len > 0:
        let pass = planRename(rename, files, answers(), initTable[string, seq[int]]())
        check pass.refusal == refusal and pass.is_clash == is_clash  # as pass that compiles
