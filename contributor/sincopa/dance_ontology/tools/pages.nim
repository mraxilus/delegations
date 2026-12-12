## Copy page shell into build.
##   Command `pages <build>` copies `pages/app/index.html` to `<build>/app/`.
##     There build driver compiles that page's script beside it.
##   Explorer's is only shell.
##     Body simulation's engine is C, which no browser runs.
##     So that page is player of sweeps run here, and needs no shell of its own.
##   Shell is committed file, since repository registers `Html` and `Svg` as kinds it reads.
##     Cost: page and its script are built by two steps that must agree on directory name.
##   Cost: paths are relative to project directory, as every path in build driver is.
##   Cost: runs once per build, so no hot path exists (unmeasured).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/os


const PAGES = "pages"  ## Name directory committed pages live in.


proc copyShell(build: string) =
  ## Copy Explorer's committed page shell under `build`, creating its directory.
  ##   Only shell, as header says.
  createDir(build / "app")
  copyFile(PAGES / "app" / "index.html", build / "app" / "index.html")
  echo "wrote ", build / "app" / "index.html"


when isMainModule:
  doAssert paramCount() == 1, "Usage: pages <build>; got `" & $paramCount() & "` arguments."
  copyShell(paramStr(1))
