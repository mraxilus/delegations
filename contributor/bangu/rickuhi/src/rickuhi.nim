## Judge meaning of lojban text that its grammar cannot see.
##   Parser `ricysoho` reads text by rules of CLL 21.1 alone, and writes its tree as NIF.
##   This library reads that NIF, and gives what tree means past its grammar.
##     `speech` alone comes before parser, since text heard holds too few words to read.
##
##   |---------------|------------------------------------------------|------|
##   | Module        | Subject                                        | CLL  |
##   |---------------|------------------------------------------------|------|
##   | `pronouns`    | pronouns that search reads, and their answers  | 7.1  |
##   | `antecedents` | sumti that each pronoun repeats, by counting   | 7.6  |
##   | `bridi`       | sumti that `vo'a` or `ke'a` repeats, by place  | 7.8  |
##   | `utterances`  | sentence that `di'u` repeats, by order         | 7.4  |
##   | `referents`   | what writer meant by them, which model judges  | none |
##   | `repairs`     | changes of one word that make sentence read    | 21.1 |
##   | `picks`       | repair that model picks by text around it      | none |
##   | `slips`       | slips that read, which model flags             | none |
##   | `speech`      | words that speaker likely said, by sounds      | none |
##   | `leaves`      | tree of those words, with syllables as heard   | none |
##   |---------------|------------------------------------------------|------|
##
##   `ricysoho` is package, since both projects exist to understand lojban, each its own half.
##     Cost: build needs clone that `atlas.lock` pins.
##   `service` asks model of service, and stands outside this surface.
##     So caller that asks model of its own compiles none of it.
##     Cost: caller that wants it imports `rickuhi/service` by name.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./rickuhi/[antecedents, leaves, picks, pronouns, referents, repairs, slips, speech]

export antecedents, leaves, referents, speech
export picks except SENTENCES_AROUND
export pronouns except
  RULE_CLAUSE, RULE_CLAUSES, RULE_FREE, RULE_SIMPLE, RULE_TAIL, RULE_TAIL_INNER, RULES_SUMTI,
  TERMINAL_ERASED, bytes, isRead, isRule, isSelmaho, isSubscript, leaves, subscript, wordKoha
export repairs except Reading, isErasing, isOpening, isWhole, sentences, shown, words
export slips except places
