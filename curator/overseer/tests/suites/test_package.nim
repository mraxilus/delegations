## Hold package of whole repository: one `atlas use` imports each project (`delegations.nimble`).
##   First suite runs hook of that file over this tree, as Atlas runs it, then compiles importers.
##     Atlas itself is not run, since it reads commit and suite reads tree.
##     Run by hand against GitHub is in `PROVENANCE.md`, Package of repository.
##   Project that does not build beside rest is finding of `koch check-package`, held for its own
##       branch, so program here leaves out those alone.
##   Second suite holds that check over tree of its own, whose projects break in each way.
##   Hook writes into `build/packages`, which git ignores.

{.experimental: "strictFuncs".}

import std/[algorithm, os, sequtils, strutils, tempfiles, unittest]
import ../../src/[findings, layout, package, scope, tree]


const  #  Hold paths of package, and projects that need package of other repository.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    ## Name checkout suite reads, which holds package file.
  PACKAGES = ROOT / DIRECTORY_PACKAGES  ## Name folder that hook writes and importers search.
  FLOOR_MODULES = 150  ## Count modules that hook writes at least, over all projects.
  NAMES_NEEDING = ["pga_benchmark", "pga_visualiser"]
    ## List projects whose umbrella imports `pga`, which `replications` on GitLab holds.
  LOCK_OUTSIDE = """{"items": {"pga": {"url": "https://gitlab.com/mraxilus/replications"}}}"""
    ## Hold lock that names package of other repository.
  LOCK_RENAMED = """{"items": {
    "pga": {"url": "https://gitlab.com/mraxilus/replications"},
    "renamed": {"url": "https://github.com/mraxilus/delegations?subdir=curator%2Frenamed"}
  }}"""  ## Hold lock that names one beside project that tree no longer holds.


proc checked(source, folder: string): tuple[output: string, code: int] =
  ## Check program of source, in folder outside checkout, with path that Atlas writes for it.
  let path = folder / "importer.nim"
  writeFile(path, source)
  ROOT.runNim(argumentsCheck(ROOT, path))


proc writeProject(root, directory, source: string; lock = "") =
  ## Write umbrella of project below root, and its lock where given.
  createDir(root / directory / "src")
  writeFile(root / directory / "src" / directory.lastPathPart & ".nim", source)
  if lock.len > 0: writeFile(root / directory / "atlas.lock", lock)



suite "Package of repository":
  let folder = createTempDir("package_", "")

  # Leave module of project that is gone, which earlier install wrote.
  createDir(PACKAGES)
  writeFile(PACKAGES / "gone.nim", "import ../../curator/gone/src/gone as source\n")
  let
    (output, code) = ROOT.installPackages
    names = ROOT.readTree.directoriesProject.mapIt(it.lastPathPart)
    held = names.filterIt(fileExists(PACKAGES / it & ".nim"))


  test "hook writes module for each project, for each module below it, and leaves no other":
    # Each project gives module of its name, then each module below folder of that name.
    checkpoint output
    check code == 0
    check names.filterIt(it notin held) == @["wayfarer"]  # none of its modules has its name
    var expected: seq[string]
    for directory in ROOT.readTree.directoriesProject:
      let (source, name) = (ROOT / directory / "src", directory.lastPathPart)
      if name notin held: continue
      expected.add name & ".nim"
      for path in walkDirRec(source / name, relative = true):
        if path.endsWith(".nim"): expected.add name / path
    let written = toSeq(walkDirRec(PACKAGES, relative = true))
    check written.sorted == expected.sorted
    check written.len >= FLOOR_MODULES and written.anyIt(it.count(DirSep) >= 2)  # nested among them


  test "one program imports each project, save those that `koch check` names as broken":
    # Case as found on 2026-12-27: `ricysoho` changed its public form, and two projects that pin
    #   it had not moved their locks yet. So this suite failed on each branch of checker.
    let names = held.filterIt(it notin NAMES_NEEDING)
    var (found, code) = checked("import " & names.join(", ") & "\n", folder)
    if code != 0:
      # Project is left out only where it fails alone, and check then names fault, or left it out.
      #   So clash of two that each build still fails.
      #   Case as found: reviewer of #1939 saw fault of `ricysoho` break program of each importer.
      let
        builds = ROOT.buildPackages(ROOT.readTree.directoriesProject)
        broken = builds.filterIt(it.isBroken).mapIt(it.directory.lastPathPart)
        unread = builds.filterIt(it.isLeftOut(held)).mapIt(it.directory.lastPathPart)
      checkpoint broken.join(", ")
      check unread.sorted == NAMES_NEEDING and builds.checkBuilds.len > 0
      (found, code) =
        checked("import " & names.filterIt(it notin broken).join(", ") & "\n", folder)
    checkpoint found
    check code == 0


  test "only `pga` is missing from two projects":
    for name in NAMES_NEEDING:
      let (found, code) = checked("import " & name & "\n", folder)
      check code != 0 and "cannot open file: pga" in found


  test "type of project is one, whether importer or sibling names it":
    # Case as found on 2026-12-22: knoller of one clone gave `Notice` that crier of other refused.
    let (found, code) = checked("import crier, knoller\n" &
      "echo Report(path: \"a.nim\", line: 1).toNotice.render(Form.Line)\n", folder)
    checkpoint found
    check code == 0


  removeDir(folder)



suite "Check of package":
  let folder = createTempDir("tree_", "").expandFilename
  copyFile(ROOT / FILE_PACKAGE, folder / FILE_PACKAGE)
  folder.writeProject("curator/alpha", """
func read*(text: string): int = text.len
func first*[T](item: T): int = item.gone
""")
  folder.writeProject("contributor/ronri/beta", "import alpha\n\n\nlet size* = readGone(\"a\")\n")
  folder.writeProject("contributor/ronri/gamma", "import beta\n\n\nlet twice* = size + size\n")
  folder.writeProject("contributor/ronri/delta", "import alpha\n\n\nlet width* = read(\"a\")\n")
  folder.writeProject("contributor/ronri/epsilon", "import alpha, pga\n", LOCK_OUTSIDE)
  folder.writeProject("contributor/ronri/zeta", "import alpha, pga\n")
  folder.writeProject("contributor/ronri/eta", "import alpha\n\n\nlet one* = first(1)\n")
  folder.writeProject("contributor/ronri/theta", "import alpha/gone\n", LOCK_OUTSIDE)
  folder.writeProject("contributor/ronri/iota", "import renamed\n", LOCK_RENAMED)
  folder.writeProject("contributor/ronri/kappa", "let fine* = 1\n")
  folder.writeProject("contributor/ronri/lambda", "import kappa/inner\n\n\nlet four* = deep\n")
  createDir(folder / "contributor/ronri/kappa/src/kappa")
  writeFile(folder / "contributor/ronri/kappa/src/kappa/inner.nim", "let deep* = lost\n")
  folder.writeProject("contributor/ronri/mu", "let five* = 5\n")
  createDir(folder / "contributor/ronri/mu/src/mu")
  writeFile(folder / "contributor/ronri/mu/src/mu/page.nim", "import std/dom\n")
  let
    directories = @["curator/alpha"] & [
      "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta", "iota", "kappa", "lambda", "mu",
    ].mapIt("contributor/ronri/" & it)
    found = folder.checkPackage(directories)
    places = found.mapIt(it.path.lastPathPart & ":" & $it.line)


  test "project that breaks is finding at line where compiler stops (D1 of #1939)":
    check "beta.nim:4" in places
    for f in found:
      check f.rule == "koch.package-build"
      if f.path.endsWith("beta.nim"):
        check f.path == "contributor/ronri/beta/src/beta.nim" and "'readGone'" in f.message


  test "project that builds beside rest is no finding, nor is one that breaks through other":
    # `gamma` imports `beta`, so it breaks with it, and `beta` alone has to change.
    check places.sorted ==
      @["beta.nim:4", "eta.nim:4", "inner.nim:1", "iota.nim:1", "theta.nim:1", "zeta.nim:1"]


  test "fault in module that umbrella never imports is finding of project that holds it":
    # Case as found: reviewer of #1939 saw `rickuhi` charged with fault of module of `ricysoho`.
    #   `lambda` imports `kappa/inner`, whose fault umbrella of `kappa` never reaches.
    let inner = found.filterIt(it.path.endsWith("inner.nim"))
    check inner.mapIt(it.path) == @["contributor/ronri/kappa/src/kappa/inner.nim"]
    check "'lost'" in inner[0].message and "lambda" notin found.mapIt(it.path).join


  test "module for JavaScript alone is no fault, and umbrella above it is read":
    check "mu.nim" notin found.mapIt(it.path).join and "page.nim" notin found.mapIt(it.path).join
    let script = "/r/js/dom.nim(1, 2) Error: fatal error: Module dom is " &
      "designed to be used with the JavaScript backend.\n"
    for (output, is_broken) in {
      script: false, script & "/r/a.nim(1, 2) Error: b\n": false,
      "/r/a.nim(1, 2) Error: b\n" & script: true, "": true,
    }:
      check Build(code: 1, reports: reports(output, "/r")).isBroken == is_broken


  test "error in generic of sibling that builds alone is finding of project that calls it":
    let build = Build(
      directory: "contributor/ronri/eta",
      code: 1,
      reports: reports(
        "/r/contributor/ronri/eta/src/eta.nim(4, 17) template/generic instantiation of `first`\n" &
          "/r/curator/alpha/src/alpha.nim(2, 36) Error: undeclared field: 'gone' " &
            "[type declared in /r/a.nim(1, 2)]\n",
        "/r",
      ),
    )
    let named = checkBuilds([Build(directory: "curator/alpha"), build])
    check named.mapIt((it.path, it.line)) == @[("contributor/ronri/eta/src/eta.nim", 4)]
    check named[0].message.endsWith("got `undeclared field: 'gone'`.")


  test "project that needs package of other repository is left out where its lock names one":
    # `zeta` has no such lock, so its import names nothing that any importer could add.
    #   `theta` has one, yet module it misses is of project of this tree.
    #   `iota` misses project that its lock pins from this repository, and that tree renamed.
    #     Case as found: reviewer of #1939 renamed `ricysoho`, and `rictadni` went silent.
    check "epsilon.nim:1" notin places and "zeta.nim:1" in places and "theta.nim:1" in places
    check "iota.nim:1" in places


  test "finding fails branch of its own project alone, and each other branch lists it":
    let beta = found.filterIt(it.path.endsWith("beta.nim"))
    for (branch, count_own) in {
      "contributor/ronri/beta/name": 1, "contributor/ronri/gamma/name": 0,
      "curator/name": 0, "curator/alpha/name": 0, "main": 0,
    }:
      let (held, own) = splitHeld(branch, beta)
      check own.len == count_own and held.len == 1 - count_own


  test "compiler that crashes with no error named is finding of project with its exit code":
    let named = checkBuilds([Build(directory: "curator/alpha", code: 139)])
    check named.len == 1 and named[0].path == "curator/alpha/src/alpha.nim"
    check named[0].line == 0 and "`exit code 139`" in named[0].message


  test "two projects that break through each other are never silent":
    # First error of each program lies in other project, as where each imports other.
    let named = checkBuilds([
      Build(directory: "curator/alpha", code: 1, reports: reports(
        "/r/curator/omega/src/omega.nim(3, 1) Error: b\n", "/r")),
      Build(directory: "curator/omega", code: 1, reports: reports(
        "/r/curator/alpha/src/alpha.nim(2, 1) Error: a\n", "/r")),
    ])
    check named.mapIt(it.path) == @["curator/omega/src/omega.nim", "curator/alpha/src/alpha.nim"]


  test "install hook that fails is finding at package file, which blocks each branch":
    writeFile(folder / FILE_PACKAGE, "after install:\n  gone()\n")
    let named = folder.checkPackage(directories)
    check named.len == 1 and named[0].path == "delegations.nimble"
    check splitHeld("contributor/ronri/beta/name", named).own.len == 1


  removeDir(folder)
