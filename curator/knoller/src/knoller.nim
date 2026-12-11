## Fix Nim source by rules of `CONSTITUTION.md` and `STYLE.md` alone, as `koch fix` asks; library
##     umbrella.
##   Package holds fixers whose rule reads one file and nothing else, and checks they clear; and
##       fixer of type conversion, which asks semantic pass of compiler (`symbols.nim`) what text
##       cannot settle. `curator/audit` reaches this umbrella by relative import, as `koch.nim`
##       reaches audit. Parser of compiler proves each needless group out of process
##       (`proofs.nim`), and caller passes it in, so chain stays pure; caller resolves semantic
##       pass, too, and passes answers in.
##   Pin of nimble file (`pins.nim`), and compiler serving it, from PATH, cache or fetch
##       (`compilers.nim`), live here too: koch and command line each take compiler of pin, and
##       audit imports knoller, never reverse.
##   Every import stays inside `src/` but umbrella of crier, renderer each finding prints through,
##       which koch compiles beside knoller; so nimble file requires compiler alone, and package
##       builds from clone of whole repository (`tests/suites/test_imports.nim`). Umbrella exports
##       none of crier: each caller imports it.
##   Command line, `knoller [--check] [--nim:path] path...`, lives in `command.nim`; umbrella
##       runs it as program and exports none of it, since library caller needs none.
##   Cost: koch compiles this package, so its pin is `curator/audit` pin.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./knoller/[
  articles, blanks, chain, claims, command, commands, compilers, configurations, constructors,
  conversions, cuts, declarations, declared, edits, entry, fences, form, generations, idioms,
  landmarks, markers, messages, names, outlines, packages, parentheses, pins, precedence, prefixes,
  proofs, purity, reports, rewrites, rules, sentences, skips, spacing, stages, staging, symbols,
  targets, tokens, verbs, views, waits, wrapping,
]

export
  articles, blanks, chain, claims, commands, compilers, configurations, constructors, conversions,
  cuts, declarations, declared, edits, entry, fences, form, generations, idioms, landmarks, markers,
  messages, names, outlines, packages, parentheses, pins, precedence, prefixes, proofs, purity,
  reports, rewrites, rules, sentences, skips, spacing, stages, staging, symbols, targets, tokens,
  verbs, views, waits, wrapping


when isMainModule:
  quit main()
