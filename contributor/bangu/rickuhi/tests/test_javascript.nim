discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:testing -d:release -d:nodejs $options $file"
"""
## Run suites on answers of every backend compiled to JavaScript, since pages run there (IX.5).
##   JavaScript is its own configuration of same suites, so this stub imports them (IX.7).
##   `test_suites.nim` runs every suite natively, over thousands of texts.
##     Here those take many minutes, so `test_backends.nim` holds page to same answers instead.
##   `test_service.nim` runs `curl` as process, and page has none.
##   Abort define is left out, so every failing test reports in one run.
##   Cost: each suite here compiles twice, once for each backend.

{.warning[UnusedImport]: off.}  # Suite runs for effect and exports nothing.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./suites/[test_answers, test_backends, test_queues]
