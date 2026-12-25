## Hold kept readings of `kept.nim` header: each answer is that of its text, and text reads once.
##   Suite reads count of readings, so rule that makes fixers scan text again fails here.
##   Gap: rule that calls scanner itself, as `spacing.nim` does, raises no count.

{.experimental: "strictFuncs".}

import std/[importutils, sequtils, unittest]
import ../../src/knoller/[
  chain, declared {.all.}, kept, pools, reports, tokens {.all.}, views {.all.},
]
import ./sources


const  #  Hold texts that readings are held over.
  TEXTS = ["", "\n", "a", "b", SOURCE, OPERATORS, ENTRY_BINDS, ENTRY_CALLS, ALIASES]
    ## List texts, empty one first, since thread that read nothing holds empty key.
  MATH = """
{.experimental: "strictFuncs".}


func shift(values: seq[int], k: int): seq[int] =
  ## Shift each value after first.
  for i in 1..<values.len: result.add values[i-1] + k
  result.add values[1..^1]
"""
    ## Hold operators glued inside brackets, whose neighbours `isMerging` reads as text of own.

privateAccess(Kept)
privateAccess(Walk)


type Readings = tuple[tokens: seq[Token], code, commented: string, walk: Walk]
  ## Define each reading that thread keeps of one text.


func readings(source: string): Readings =
  ## Read each kept reading of source through its public readers.
  (
    source.tokens,
    source.codeOnly,
    source.codeAndComments,
    Walk(
      names: source.declarations,
      heads: source.heads,
      sections: source.sectionsBare,
      bodied: source.linesBodied,
    ),
  )


func readingsAnew(source: string): Readings =
  ## Read each reading of source through scanners alone, as reference that kept ones are held to.
  (source.scan, source.clearAll, source.clearLiterals, source.walk)


func length(source: string): int =
  ## Count bytes of source, and refuse empty one, as reader that raises.
  if source.len == 0: raise newException(ValueError, "Source holds nothing.")
  source.len


func mutants(source: string): seq[string] =
  ## Change each byte of source in turn, so texts share length and all bytes but one.
  for i in 0..<source.len:
    result.add source
    result[^1][i] = if source[i] == '#': '"' else: '#'


func counts(): array[4, int] =
  ## Count readings that this thread made of each kind.
  {.cast(noSideEffect).}:
    [TOKENS_KEPT.count, CODE_KEPT.count, CODE_COMMENTED_KEPT.count, WALK_KEPT.count]


func countsAfter(source: string): array[4, int] =
  ## Count readings that this thread made once it read source.
  discard source.readings
  counts()



suite "Internal: Kept Readings":
  test "each text gives its own reading, whatever text was read before it":
    # Domain: every ordered pair of texts, empty one among them.
    for before in TEXTS:
      for source in TEXTS:
        discard before.readings
        check source.readings == source.readingsAnew


  test "text that differs by one byte gives its own reading":
    # Domain: each byte of one source changed in turn, read after source itself.
    for mutant in ENTRY_CALLS.mutants:
      discard ENTRY_CALLS.readings
      check mutant.readings == mutant.readingsAnew


  test "thread that read nothing reads empty text as any other":
    check mapParallel(@["", ""], readings, threads = 2) == @["", ""].mapIt(it.readingsAnew)


  test "each thread keeps its own readings":
    let texts = (0..<200).toSeq.mapIt(TEXTS[it mod TEXTS.len])
    check mapParallel(texts, readings, threads = 4) == texts.mapIt(it.readingsAnew)

    # Count of fresh thread starts at zero, whatever this one read, so no thread shares its place.
    #   Pool of two can give both jobs to one thread, which then counts to two.
    for counted in mapParallel(@[SOURCE, OPERATORS], countsAfter, threads = 2):
      for count in counted: check count in 1..2
    for count in counts(): check count > 2


  test "one expression can hold readings of two texts":
    # Compare outside `check`, which copies each side first, so it would hide lent reading.
    let are_equal = [
      SOURCE.tokens == OPERATORS.tokens,
      SOURCE.codeOnly == OPERATORS.codeOnly,
      SOURCE.codeAndComments == OPERATORS.codeAndComments,
      SOURCE.declarations == OPERATORS.declarations,
      SOURCE.heads == OPERATORS.heads,
      SOURCE.sectionsBare == OPERATORS.sectionsBare,
      SOURCE.linesBodied == OPERATORS.linesBodied,
    ]
    check true notin are_equal


  test "reader that raises leaves text before it kept, and its own text raises again":
    var kept: Kept[int]
    check kept.read("abc", length) == 3
    for _ in 1..2: expect ValueError: discard kept.read("", length)
    check kept.read("abc", length) == 3
    check kept.count == 1  # reading of `abc` alone


  test "text reads while Nim compiles too":
    # Whole fixer is left out, as closure of `idioms.nim` compiles so in some orders of modules.
    const readings_compiled = SOURCE.readings
    check readings_compiled == SOURCE.readingsAnew


  test "fixers and checks of settled text with no fence make one reading of each kind":
    for source in [MATH, SOURCE, OPERATORS, ENTRY_BINDS, ENTRY_CALLS]:
      let settled = formatted("a.nim", source, Dialect.Module).source
      discard "".readings
      let before = counts()
      check formatted("a.nim", settled, Dialect.Module).source == settled
      discard checkSource("a.nim", settled, Dialect.Module)
      for (then, now) in zip(before, counts()): check now - then == 1
