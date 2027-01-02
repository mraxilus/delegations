## Define pronouns that search reads in tree of text, and read words of their nodes.
##
##   |-------------|-----------------------------------------------------|----------------|
##   | Code        | Meaning                                             | CLL            |
##   |-------------|-----------------------------------------------------|----------------|
##   | KindPronoun | pronouns that search reads, each by rule of its own | 7.1, 17.9      |
##   | Reference   | one pronoun of text, beside words that it repeats   | 7.1            |
##   | RULES_SUMTI | rules of grammar whose nodes are sumti              | 21.1, 90 to 97 |
##   | wordKoha    | cmavo of KOhA that one simple sumti is              | 7.1            |
##   | subscript   | number that `xi` gives pronoun                      | 19.6           |
##   |-------------|-----------------------------------------------------|----------------|
##
##   Umbrella exports `KindPronoun` and `Reference` alone.
##     Each search of sumti reaches rest here, so that both read one node in one way.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, tables]

import ricysoho


type  #  Define what search gives.
  KindPronoun* {.pure.} = enum  ## Define pronouns that search reads, each by rule of its own.
    Ri  # `ri`, which counts sumti back (7.6).
    Letter  # Letter words of one sumti, which spell initials of earlier one (17.9).
    Reflexive  # `vo'a` or `vo'e` to `vo'u`, which give places of bridi around them (7.8).
    Utterance  # `di'u`, which repeats sentence before it (7.4).
    Relativized  # `ke'a`, which relative clause around it describes (7.10).

  Reference* = object  ## Define one pronoun of text, beside sumti or sentence that it repeats.
    kind*: KindPronoun  ## Tell which rule finds its words.
    pronoun*: Slice[int]  ## Hold bytes of `ri` or of letter words alone, without subscript.
    antecedent*: Option[Slice[int]]
      ## Hold bytes of sumti that pronoun repeats, or of sentence where it is `di'u`.
      ##   Empty where no sumti stands that far back, or subscript of `ri` is no plain number.
      ##   Empty where letter words spell no sumti before them.
      ##   Empty where nothing fills place that `vo'a` names, or no clause holds `ke'a`.
      ##     `vo'a` names place of main bridi of sentence, as list of words of CLL has it.
      ##   Empty where no sentence stands before `di'u`.
    antecedent_near*: Option[Slice[int]]
      ## Hold sumti that other rule of CLL gives `vo'a`, i.e. place of nearest bridi (7.8).
      ##   Same as `antecedent` where one bridi alone holds pronoun, and empty for other pronouns.
    is_fact*: bool
      ## Tell that `la'e` holds `di'u`, so that both name what sentence says (7.4).


const  #  Name rules, each by its number, and words that search reads.
  RULES_SUMTI* = ["sumti", "sumti-1", "sumti-2", "sumti-3", "sumti-4", "sumti-5", "sumti-6"]
    .mapIt(LUT_NUMBER_BY_RULE[it])
  RULE_SIMPLE* = LUT_NUMBER_BY_RULE["sumti-6"]
    ## Name rule of sumti that no quantifier or relative clause extends.
  RULE_TAIL* = LUT_NUMBER_BY_RULE["sumti-tail"]
    ## Name rule that opens with possessor and its relative clause (111).
  RULE_TAIL_INNER* = LUT_NUMBER_BY_RULE["sumti-tail-1"]
    ## Name rule of description past its gadri and possessor (112).
  RULE_CLAUSES* = LUT_NUMBER_BY_RULE["relative-clauses"]
  RULE_CLAUSE* = LUT_NUMBER_BY_RULE["relative-clause"]
  RULE_FREE* = LUT_NUMBER_BY_RULE["free"]
  SELMAHO_BREAK* = [Selmaho.I, Selmaho.Niho]  ## List what stands between two sentences.
  TERMINAL_ERASED* = TAG_UNREAD & " " & $Selmaho.Su
    ## Name leaf of `su`, which erases text before it (19.13).
  RULE_NUMBER = LUT_NUMBER_BY_RULE["number"]
  DIGITS = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## List word of each digit, at its value (18.2).
  SUBSCRIPT_MAX = 100_000_000
    ## Bound subscript, past count of sumti that any text here holds.
    ##   Next digit multiplies it by ten, and whole number has 32 bits on JavaScript.

static:
  doAssert SUBSCRIPT_MAX <= (int32.high - DIGITS.high) div 10,
    "Bound of subscript should leave room for one digit more in 32 bits; got `" &
      $SUBSCRIPT_MAX & "`."



#[ Words of Terminal ]#

func isRead*(terminal: TerminalNif): bool = not terminal.terminal.startsWith(TAG_UNREAD)
  ## Test whether grammar read terminal, rather than passed its words by.


func isSelmaho*(terminal: TerminalNif, selmaho: Selmaho): bool = terminal.terminal == $selmaho
  ## Test whether terminal is of selma'o.


func digit(terminal: TerminalNif): Option[int] =
  ## Get value of digit, spelled as cmavo or as numeral.
  if not terminal.isSelmaho(Selmaho.Pa): return
  for word in terminal.words:
    let value = DIGITS.find(word.letters)
    if value >= 0: return some(value)
    if word.letters.len == 1 and word.letters[0] in {'0'..'9'}:
      return some(ord(word.letters[0]) - ord('0'))



#[ Nodes of Sumti ]#

func isRule*(node: Node, rules: varargs[int]): bool {.inline.} =
  ## Test whether node is of one of rules of grammar.
  ##   Node of error is of none, since `rule` of it names place where grammar stopped.
  ##     So each walk asks here, and imports parser without `rule`.
  ##   Compare numbers, inline, since names cost each walk more (`PROVENANCE.md`).
  not node.is_terminal and node.stop.isNone and node.number in rules


func leaves*(node: Node): seq[int] =
  ## List each leaf of node, in order of text.
  if node.is_terminal: return @[node.at]
  for child in node.children: result.add child.leaves


func bytes*(leaves: Slice[int], terminals: openArray[TerminalNif]): Slice[int] =
  ## Find bytes from first leaf to last one.
  terminals[leaves.a].words[0].start ..< terminals[leaves.b].words[^1].finish


func wordKoha*(node: Node, terminals: openArray[TerminalNif]): Option[WordNif] =
  ## Get cmavo of KOhA that simple sumti is, where it is one.
  if not node.children[0].is_terminal: return
  template terminal: untyped = terminals[node.children[0].at]
    ## Alias leaf of cmavo, which `let` would copy.
  if not terminal.isSelmaho(Selmaho.Koha): return
  for word in terminal.words:
    if word.letters.selmaho == some(Selmaho.Koha): return some(word)


func isSubscript*(node: Node, terminals: openArray[TerminalNif]): bool =
  ## Test whether node is free modifier that `xi` opens (19.6).
  node.isRule(RULE_FREE) and node.children[0].is_terminal and
    terminals[node.children[0].at].isSelmaho(Selmaho.Xi)


func subscript*(node: Node, terminals: openArray[TerminalNif]): Option[int] =
  ## Read number that subscript gives pronoun, i.e. 1 with no subscript.
  ##   Empty where subscript is no plain number, as letter or `ro`.
  ##   First subscript alone counts, since later one is subscript of it (18.13).
  node.walkChildren(k, child):
    if not child.isSubscript(terminals): continue
    child.walkChildren(i, number):
      if not number.isRule(RULE_NUMBER): continue
      var count = 0
      number.walkChildren(j, part):
        let digit = (if part.is_terminal: terminals[part.at].digit else: none(int))
        if digit.isNone: return
        count = min(count * 10 + digit.get, SUBSCRIPT_MAX)
      return some(count)
    return
  some(1)
