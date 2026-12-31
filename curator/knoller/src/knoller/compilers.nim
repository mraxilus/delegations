## Obtain compiler serving pin, fetching or building one when machine has none.
##   Every project pins its own compiler and one machine has one `nim` on PATH.
##     So one command over files of two pins would read one of them with wrong compiler.
##     `fetchBin` removes that: PATH when it already serves, else cache, else fetch.
##   Compiler is what `nim --version` says (`compilerAt`), never `NimVersion` caller was built
##       with.
##     Prebuilt binary and newer `nim` on PATH would otherwise disagree silently.
##
##   Cache is `$KNOLLER_NIM_DIR`, else `~/.cache/knoller/nim/<pin>`, beside Nim's own
##       `~/.cache/nim`.
##     Knoller owns cache, and koch and `.claude/hooks.sh` use it too.
##       So machine holds one toolchain for each pin whichever tool asked first.
##     Never inside checkout: audit reads untracked files, so toolchain there would be audited.
##   Release on platform nim-lang.org publishes arrives as tarball, in seconds.
##   Commit, and platform publishing none, is built from source, in minutes.
##     It is built by recipe `check.yml` already ran, so it is proven rather than new.
##   Fetched compiler is asked what it is before it is trusted.
##     Wrong tarball is not toolchain.
##     Half-built tree carries bootstrap `bin/nim` answering with another commit entirely.
##       Build therefore lands beside destination and moves in once finished.
##   Caller holds one `Toolchains`, which fetches each pin once however many files or projects
##       share it.
##     `Toolchains` holds failure too, so pin nothing serves costs one try.
##     Suites of koch, semantic pass of overseer and prover of each pin (`proofs.nim`) all read it.
##   Everything fetch prints goes to stderr (`runAside`).
##     That is its own line, and output of curl, tar, git and build, streamed line by line.
##     Stdout of caller holds its own product alone, such as report of `koch fix`.
##     Rejected: runner of `curator/overseer`, which streams to stdout, since output of subcommand
##         it runs is that subcommand's product.
##
##   Rejected:
##     - directory developer populates by hand, which leaves defect for anyone who has not;
##     - `choosenim` layout, second convention to maintain that cannot serve commit pin.
##   Cost: caller reaches network and may build compiler, once per pin, cached after.
##   Cost: digest catches truncated, mirrored or swapped file, and not compromised nim-lang.org.
##     Tarball is checked against digest nim-lang.org publishes beside it.
##     Digest catches no more since same host serves it over same TLS as tarball.
##     Signature would answer that and none is published.
##       No `.asc` exists for these tarballs, read rather than assumed.
##     `<url>.sha256` is exactly `sha256sum` output, for every release checked.
##   Cost: cached toolchain is few hundred megabytes and nothing prunes them.
##   Cost: on Windows nothing is fetched or built.
##     It is so since nim-lang.org publishes no tarball for Windows, and build needs `sh`.
##     Pin is served from PATH or cache alone there.
##     One line on stderr names both places, so pin nothing serves warns as it does elsewhere.

{.experimental: "strictFuncs".}

import std/[options, os, osproc, strutils, tables]
import ./pins


const  #  Name cache and hosts of toolchains, and platforms that they serve.
  KEY_HASH = "git hash:"  ## Mark line `nim --version` reports its commit under.
  KEY_CACHE* = "KNOLLER_NIM_DIR"  ## Name environment key overriding where toolchains are cached.
  DIRECTORY_CACHE* = ".cache/knoller/nim"
    ## Place default cache under home, beside Nim's own `~/.cache/nim`.
  DOWNLOAD = "https://nim-lang.org/download/nim-"  ## Hold prefix of published release tarball.
  DIGEST* = ".sha256"
    ## Name suffix of digest nim-lang.org publishes beside each tarball, in `sha256sum` format.
    ##   Format is digest, two spaces, file name.
    ##   Read from site rather than assumed.
    ##     Same sidecar exists for 2.2.4, 2.2.12, 2.4.0, 2.4.2 and 2.4.4.
    ##     No `.asc` is published for any.
  SOURCE* = "https://github.com/nim-lang/Nim"
    ## Locate repository to build from where no tarball serves pin.
  PLATFORMS* = [
    ("linux", "amd64", "linux_x64"),
    ("linux", "i386", "linux_x32"),
    ("macosx", "amd64", "macosx_x64"),
  ]
    ## List platforms nim-lang.org publishes tarball for, as `hostOS`, `hostCPU`, tarball name.
    ##   Anything absent here is built from source, which serves every platform Nim serves.


type  #  Define compiler, and toolchain that serves each pin.
  Compiler* = object  ## Define what `nim --version` says about compiler on PATH.
    version*: string  ## Hold dotted release version it names.
    commit*: string  ## Hold Git hash it reports; empty when it reports none.

  Toolchains* = object
    ## Define toolchain serving each pin asked so far, each fetched once (`fetchBin`).
    root*: string  ## Cache toolchains live under.
    running: Option[Compiler]  ## Cache compiler on PATH, read where first pin asks.
    bins: Table[string, Option[string]]
      ## Cache `bin` serving each pin asked: `some("")` names PATH, `none` failure.


func isServedBy*(pin: string, compiler: Compiler): bool =
  ## Decide whether compiler is one pin names, by commit or by version.
  pin == (if pin.isCommit: compiler.commit else: compiler.version)


proc compilerAt(path_nim: string): Compiler =
  ## Read version and commit compiler at path reports; empty record when it will not run.
  ##   Commit comes from `git hash:` line, which release tarballs carry as well as builds made from
  ##       source.
  ##     So commit pin is checkable either way.
  ##   Absent compiler is empty record on Windows too, where no shell stands between.
  ##     So start raises rather than exits 127 as `sh` does.
  let (output, code) =
    try: execCmdEx(path_nim.quoteShell & " --version")
    except OSError: ("", 1)
  if code != 0: return
  let lines = output.splitLines
  for word in lines[0].splitWhitespace:
    if word.isVersion:
      result.version = word
      break
  for line in lines:
    let s = line.strip
    if not s.startsWith(KEY_HASH): continue
    let hash = s[KEY_HASH.len .. ^1].strip
    if hash.isCommit: result.commit = hash
    break


proc compilerRunning*(): Compiler =
  ## Read compiler on PATH, i.e. one caller itself was invoked through.
  compilerAt(NIM)


func platform*(name_os, cpu: string): string =
  ## Read tarball name nim-lang.org publishes for platform; empty when it publishes none.
  for (name, arch, tarball) in PLATFORMS:
    if name == name_os and arch == cpu: return tarball
  ""


func isBuilt*(pin, platform: string): bool =
  ## Decide whether pin must be built from source rather than fetched as tarball.
  ##   Commit is never published, and platform without tarball has nothing to fetch.
  pin.isCommit or platform.len == 0


func urlRelease*(version, platform: string): string =
  ## Read address of published tarball for release on platform.
  DOWNLOAD & version & "-" & platform & ".tar.xz"


func urlDigest*(version, platform: string): string =
  ## Read address of digest published beside that tarball.
  urlRelease(version, platform) & DIGEST


func digestPinned*(published: string): string =
  ## Read digest out of what that address serves; empty when text is not one.
  ##   Sidecar is `sha256sum` output, so digest is first field and name is second. Only
  ##       first field is read, and only when it is exactly sixty-four lowercase hex digits.
  ##     Page that answered with redirect, error document or nothing at all would otherwise arrive
  ##         as digest.
  ##     That digest never matches, and reports mismatch where truth is that nothing was published.
  let first = published.strip.split(Whitespace)
  if first.len == 0: return ""
  let candidate = first[0]
  if candidate.len != 64: return ""
  for c in candidate:
    if c notin {'0'..'9', 'a'..'f'}: return ""
  candidate


proc rootCache*(override: string): string =
  ## Read cache directory toolchains live under, override winning when set.
  if override.len > 0: override else: getHomeDir() / DIRECTORY_CACHE


func binCached*(root, pin: string): string =
  ## Read directory holding compiler serving pin, once it is cached.
  root / pin / "bin"


proc digest*(path: string): string =
  ## Read file's SHA-256, as `sha256sum` writes it; empty when it cannot be read.
  ##   Shelled out rather than computed here for reason `std/sha1` is rejected.
  ##     `std/sha1` is deprecated and too weak.
  ##     Digest of this strength lives in `checksums`, package this project does not take.
  ##       Knoller is standard library alone.
  let (written, code) = execCmdEx("sha256sum " & quoteShell(path))
  if code != 0: return ""
  digestPinned(written)


proc runAside(directory, program: string; arguments: openArray[string]): int =
  ## Run program with arguments in directory; return exit code.
  ##   Its stdout and stderr stream to stderr line by line.
  let process = startProcess(
    program,
    args = arguments,
    workingDir = directory,
    options = {poStdErrToStdOut, poUsePath},
  )
  defer: process.close
  for line in process.lines: stderr.writeLine line
  process.waitForExit


proc removeStale(path: string) =
  ## Remove whatever stands at path of cache, so tree can move there.
  ##   Link goes as itself, since `removeDir` follows it and erases what it points at.
  ##   Absent path is no error.
  if symlinkExists(path) or fileExists(path): removeFile(path)
  else: removeDir(path)


proc moveIn(work, directory, pin: string) =
  ## Move finished tree of pin from work to directory of cache.
  ##   Whatever stands there gives way, since move onto it raises.
  ##   Tree other run finished meanwhile serves pin, so it stays, and this one goes.
  if pin.isServedBy(compilerAt(directory / "bin" / NIM)): removeDir(work)
  else:
    removeStale(directory)
    moveDir(work, directory)


proc fetchRelease(version, platform, directory: string) =
  ## Fetch published tarball, check it against its digest, and unpack it as `directory`.
  ##   Digest is one published beside tarball.
  ##   Leave `directory` as it stands where any step fails, for caller to ask.
  ##   Tarball holds one top folder, `nim-<version>`, which becomes `directory` itself.
  ##     So every pin has same shape whether fetched or built.
  ##   Digest is fetched from same host over same TLS as tarball.
  ##     So what it defends against is truncated, mirrored or swapped file, never nim-lang.org
  ##         itself.
  ##   That is weaker than signature and is what is published.
  ##     No `.asc` exists for these tarballs, checked rather than assumed.
  ##   Repository pins every other fetch it makes; this is that pin for one that had none.
  ##     Its limit is stated instead of overclaimed.
  let work = directory & ".fetching"
  removeStale(work)
  createDir(work)
  defer: removeDir(work)
  let archive = work / "nim.tar.xz"
  if runAside(work, "curl", ["-sSLf", "-o", archive, urlRelease(version, platform)]) != 0: return
  let sidecar = work / "nim.tar.xz.sha256"
  if runAside(work, "curl", ["-sSLf", "-o", sidecar, urlDigest(version, platform)]) != 0:
    stderr.writeLine "No digest published beside tarball, so it is refused; got `" &
        urlDigest(version, platform) & "`."
    return
  let (wanted, got) = (digestPinned(readFile(sidecar)), archive.digest)
  if wanted.len == 0 or wanted != got:
    stderr.writeLine "Digest of tarball does not match published one; wanted `" & wanted &
        "`, got `" & got & "`."
    return
  if runAside(work, "tar", ["xf", archive]) != 0: return
  let unpacked = work / ("nim-" & version)
  if dirExists(unpacked): moveIn(unpacked, directory, version)


proc buildSource(pin, directory: string) =
  ## Clone Nim, check pin out and build it, then move finished tree to `directory`.
  ##   Same recipe `check.yml` runs for commit pin, so it is proven rather than new.
  ##   Version pin arrives here only where no tarball is published, and its tag is `v<x>`.
  ##   Commit has no release, so it builds from clone of git (`PROVENANCE.md`, Git).
  ##   Build happens beside `directory` and moves in once done, as fetch does.
  ##     Half-built tree carries `bin/nim` of bootstrap stage.
  ##     That binary answers `--version` with another commit entirely (measured 2026-09-06).
  ##       Probe read bootstrap binary five minutes before boot completed.
  ##     So second caller reading it mid-build would take it for finished toolchain.
  let work = directory & ".building"
  removeStale(work)
  let reference = if pin.isCommit: pin else: "v" & pin
  if runAside(".", "git", ["clone", "--filter=blob:none", "--quiet", SOURCE, work]) != 0:
    return
  if runAside(work, "git", ["checkout", "--quiet", reference]) != 0: return
  if runAside(work, "sh", ["build_all.sh"]) != 0: return
  moveIn(work, directory, pin)


proc fetchBin*(pin: string, running: Compiler, root: string): Option[string] =
  ## Fetch `bin` of toolchain serving pin: PATH where it serves, cache next, else download or build.
  ##   `none` is failure; `some("")` names compiler on PATH.
  ##     CI installs that compiler per job, and so always takes first branch.
  ##   Two outcomes stay apart, since empty string means PATH everywhere else here.
  ##     It would otherwise read as success.
  if pin.isServedBy(running): return some("")
  let bin = binCached(root, pin)
  if pin.isServedBy(compilerAt(bin / NIM)): return some(bin)
  let directory = root / pin
  when defined(windows):
    stderr.writeLine "No toolchain serves Nim " & pin & " on PATH or in `" & directory &
      "`, and knoller fetches none on Windows."
    none(string)
  else:
    createDir(root)
    stderr.writeLine "== fetching Nim " & pin
    let platform = platform(hostOS, hostCPU)
    if pin.isBuilt(platform): buildSource(pin, directory)
    else: fetchRelease(pin, platform, directory)

    # Ask compiler at pin what it is, however fetch ended: other run may have finished tree.
    #   Wrong tarball or half-built tree is not toolchain.
    if pin.isServedBy(compilerAt(bin / NIM)): return some(bin)
    removeStale(directory)
    none(string)


proc initToolchains*(
  root: string = rootCache(getEnv(KEY_CACHE)), running = none(Compiler)
): Toolchains =
  ## Construct toolchains of none fetched yet, under cache `root`.
  ##   Compiler on PATH is read where first pin asks, unless `running` names it.
  Toolchains(root: root, running: running)


proc fetchBin*(toolchains: var Toolchains, pin: string): Option[string] =
  ## Fetch `bin` of toolchain serving pin on first ask alone, which can take minutes.
  ##   `some("")` names PATH, and `none` failure, which no later ask tries again.
  if pin notin toolchains.bins:
    if toolchains.running.isNone: toolchains.running = some(compilerRunning())
    toolchains.bins[pin] = fetchBin(pin, toolchains.running.get, toolchains.root)
  toolchains.bins[pin]


proc binFor*(toolchains: var Toolchains, pin: string): Option[string] = toolchains.fetchBin(pin)
  ## Forward to `fetchBin` for `curator/overseer`, which calls this name still.
  ##   TODO: Remove with last call of overseer (#1983).
