## Hold each print file to its terms: its size, program that writes it, and suite that repeats it.
##   Print file is `.3mf`, format of ISO/IEC 25422 that 3D printer takes (#2123).
##   Build writes it, and yet repository holds it.
##     Person prints it with no program of this repository at hand, and prints it on trust.
##     So file may never lag program that writes it, and these hold:
##       It takes `SIZE_PRINT` bytes at most, since history keeps each version for good.
##       Nim file of its project has its name, so reader finds program that writes it.
##       Suite of its project names it, as suite that writes it again and compares bytes does.
##
##   Cost: check reads name in suite, and never whether suite compares bytes.
##     Curator reads that in pull request that adds file.
##   Cost: comment that names file passes too, since suite is read as text.
##   Rejected: subcommand of koch that runs program and compares, second place where project says
##       how its file is written.

{.experimental: "strictFuncs".}

import std/[options, os, strutils]
import ./[checks, findings, kinds, layout]


const SIZE_PRINT = 1_000_000
  ## Bound bytes of one print file; plate of first housing took 350,000 (#2123).


func checkPrints*(tree: Tree): seq[Finding] =
  ## Report print file over its size, one that no program writes, and one that no suite names.
  ##   Layout check reports file that stands in no project.
  for e in tree:
    let directory = e.path.split('/').directoryProject
    if e.kind != some(Kind.Print) or directory.len == 0: continue
    if e.size > SIZE_PRINT:
      result.add finding(
        e.path,
        0,
        Check.SizePrint,
        "Print file over its size; got `" & $e.size & "`.",
        expected = some("at most " & $SIZE_PRINT),
        help = "leave out what printer needs not, since history keeps each version for good",
      )

    # Look for program outside suites, and for name of file inside them.
    let
      name = e.path.splitFile.name
      tests = directory & "/" & DIRECTORY_TESTS & "/"
    var has_program, has_suite = false
    for source in tree:
      if source.kind != some(Kind.Nim) or not source.path.startsWith(directory & "/"): continue
      if source.path.startsWith(tests):
        if e.path.extractFilename in source.content: has_suite = true
      elif source.path.splitFile.name == name: has_program = true
    if not has_program:
      result.add finding(
        e.path,
        0,
        Check.ProgramPrint,
        "Print file has program of its name in its project; got none for `" & name & "`.",
        help = "name Nim file that writes it `" & name & ".nim`",
      )
    if not has_suite:
      result.add finding(
        e.path,
        0,
        Check.SuitePrint,
        "Suite of project writes print file again and compares bytes; got none that names `" &
          e.path.extractFilename & "`.",
        help = "add test that runs program, and compares its bytes with file",
      )
