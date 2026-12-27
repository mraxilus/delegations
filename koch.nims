## Keep cache of build of koch inside its checkout, and optimise koch where delegate waits on it.
##   Default cache is one folder under home of user for every checkout.
##     So builds of two worktrees at once write same objects, and link of one fails on symbols of
##         other.
##     It also compiles whole koch again each time other checkout built last.
##     Rejected: `nimcache` in `koch.nim.cfg`. Nim 2.4.4 asserts there on `nim r koch`, since it
##       reads folder of config as empty where call names project with no extension.
##     Cost: each checkout compiles koch once from cold, and removal of worktree removes its cache.
##   Delegate runs one build of koch many times, so build spends more for each run to take less.
##     Static pass takes 3.75 s in place of 11.4 s, and hook at end of turn 1.5 s in place of 4.6 s.
##     Build after change of one module of hooks takes 11.8 s in place of 7.9 s, and cold one 25.6 s
##       in place of 12.4 s (container of 4 cores, 2026-12-27).
##     `-O1` for `-O3` of Nim, which gains 0.4 s of that pass and takes 4 to 8 s more of each build.
##     Runner builds koch for each job and runs it once there, so it keeps build with no optimiser.
##   Cost: crash of optimised koch names no line, so run it again as `nim r -d:debug koch <verb>`.
##   Rejected: `config.nims`, which each compile in tree loads.
##   Cost: about 0.1 s more for each run of `nim r koch`, as compiler runs this script first; built
##     koch, which hooks run, takes none (container, 2026-12-21).

import std/os


switch("nimcache", thisDir().absolutePath / "binaries" / "nimcache")
if getEnv("CI").len == 0 and not defined(debug):
  switch("define", "release")
  switch("gcc.options.speed", "-O1")
