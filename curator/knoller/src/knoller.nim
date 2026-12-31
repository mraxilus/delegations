## Fix Nim source by rules of `CONSTITUTION.md` and `STYLE.md` alone, as `koch fix` asks; library
##     umbrella.
##   Package holds fixers whose rule reads one file and nothing else, and checks they clear.
##   Package also holds fixer of type conversion.
##     That fixer asks semantic pass of compiler (`symbols.nim`) what text cannot settle.
##   `curator/overseer` reaches this umbrella by relative import, as `koch.nim` reaches overseer.
##   Parser of compiler proves each needless group out of process (`proofs.nim`).
##     Caller passes proof in, so chain stays pure.
##     Caller resolves semantic pass too, and passes answers in.
##   Pin of nimble file (`pins.nim`), and compiler serving it, live here too.
##     Compiler comes from PATH, cache or fetch (`compilers.nim`).
##     Koch and command line each take compiler of pin, and overseer imports knoller, never reverse.
##   Umbrella of crier is one path to sibling project (`LUT_REACHES_BY_PROJECT` of `imports.nim` of
##       overseer).
##     Crier is renderer each finding prints through, which koch compiles beside knoller.
##     Koch compiles both with no search path to any package.
##     So nimble file requires compiler alone, but for feature of `tools/tally.nim`, and package
##         builds from clone of whole repository.
##     Umbrella exports none of crier: each caller imports it.
##   Command line, `knoller [--dry-run] [--nim:path] path...`, lives in `command.nim`.
##     Umbrella runs it as program and exports none of it, since library caller needs none.
##   Cost: koch compiles this package, so its pin is `curator/overseer` pin.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./knoller/[
  alignment, articles, blanks, chain, claims, command, commands, compilers, configurations,
  constructors, conversions, cuts, declarations, declared, edits, entry, fences, form, generations,
  idioms, landmarks, markers, messages, names, outlines, packages, parentheses, pins, precedence,
  prefixes, proofs, purity, reports, rewrites, rules, sentences, skips, spacing, stages, staging,
  symbols, targets, tokens, verbs, views, waits, wrapping, writes,
]

export
  alignment, articles, blanks, chain, claims, commands, compilers, configurations, constructors,
  conversions, cuts, declarations, declared, edits, entry, fences, form, generations, idioms,
  landmarks, markers, messages, names, outlines, packages, parentheses, pins, precedence, prefixes,
  proofs, purity, reports, rewrites, rules, sentences, skips, spacing, stages, staging, symbols,
  targets, tokens, verbs, views, waits, wrapping, writes


when isMainModule:
  quit main()
