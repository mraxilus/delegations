## Keep cache of build of koch inside its checkout.
##   Default cache is one folder under home of user for every checkout.
##     So builds of two worktrees at once write same objects, and link of one fails on symbols of
##         other.
##     It also compiles whole koch again each time other checkout built last.
##   Rejected: `nimcache` in `koch.nim.cfg`. Nim 2.4.4 asserts there on `nim r koch`, since it reads
##     folder of config as empty where call names project with no extension.
##   Rejected: `config.nims`, which each compile in tree loads.
##   Cost: about 0.1 s more for each run of `nim r koch`, as compiler runs this script first; built
##     koch, which hooks run, takes none (container, 2026-12-21).
##   Cost: each checkout compiles koch once from cold, and removal of worktree removes its cache.

import std/os


switch("nimcache", thisDir().absolutePath / "binaries" / "nimcache")
