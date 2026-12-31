## Find sentence that `di'u` repeats, i.e. last one before it, by levels of text.
##
##   |-----------------------|--------------------------------------------------|---------------|
##   | Code                  | Meaning                                          | CLL           |
##   |-----------------------|--------------------------------------------------|---------------|
##   | KindPronoun.Utterance | `di'u`, i.e. sentence before                     | 7.4           |
##   | sentences             | bytes of each sentence, quoted ones among them   | 19.1 to 19.3  |
##   | referencesUtterance   | each `di'u`, beside sentence that it repeats     | 7.4           |
##   | is_fact               | whether `la'e` makes it what that sentence says  | 7.4           |
##   |-----------------------|--------------------------------------------------|---------------|
##
##   Sentence is what `.i` or `ni'o` parts from next one, without what joins both, as `.i je`.
##     So `tu'e` opens none, and each sentence in its group counts.
##     It begins past each address and remark that opens it, and holds those after its first word.
##     Address, as `coi do`, is sentence where nothing else stands between two `.i`.
##       So is name that opens text, as `.djan. .i mi klama`.
##     Whole remark of `sei` and word of attitude never are.
##     Words that parser marks as wrong are, even where grammar joins none of them.
##       So remark that breaks some rule is too, as `sei` alone.
##       Cost: quotation that parser breaks off gives as its last sentence one before break.
##   Quotation of `lu` and parenthesis of `to` hold sentences on level of their own.
##   `di'u` past first sentence of its level repeats sentence before it there.
##   `di'u` in first sentence of quotation repeats last one that somebody said before.
##     That is last sentence of last quotation on level around it, since speakers answer in turn.
##     With no quotation before it, sentence before quotation counts.
##     Quotation of `lo'u` or `zoi` holds no sentence, so it counts as none.
##     Cost: CLL says no more than "previous utterance", so this reading is choice
##         (`PROVENANCE.md`).
##     Cost: nothing ends reach of last quotation, however much text stands after it.
##   `di'u` in first sentence of parenthesis repeats words that parenthesis breaks off.
##
##   `di'u` names words of sentence, and `la'e di'u` what they say, i.e. fact or event (7.4).
##     Search gives same bytes for both, and `is_fact` tells them apart.
##     `la'e lu'e di'u` names words again, since `lu'e` names sign of what follows it (6.10).
##   Cost: `di'e`, `dei`, `de'u` and others of series get no search.
##     Four texts hold 372 `di'u`, and 28 of all others.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, tables]

import ricysoho except rule

import ./pronouns


type  #  Define what walk over tree holds.
  Role {.pure.} = enum  ## Define what words do in sentence that holds them.
    Statement
    Address  # Words after `coi` or `doi`, which make sentence only where nothing else does.
    Remark  # Words of `sei` and other free modifiers, which make none.

  Level = object  ## Define sentences of one level, i.e. of whole text, quotation or parenthesis.
    selmaho: Option[Selmaho]  ## Hold what opens level, i.e. `LU` or `TO`; none for whole text.
    start: Option[int]  ## Mark first byte of sentence that walk reads, once it holds words.
    is_full: bool  ## Tell that this sentence holds more than address.
    role: Role  ## Hold what words that walk reads now do in it.
    finish: int  ## Hold byte after last word of it.
    before: Option[Slice[int]]  ## Hold last sentence that ended here.
    spoken: Option[Slice[int]]  ## Hold last sentence of last quotation that ended here.

  Walk = object  ## Define state of one walk over trees of text.
    terminals: seq[TerminalNif]
    levels: seq[Level]  ## Hold each level around walk, whole text first.
    is_fact: bool  ## Tell that walk stands in sumti of `la'e`, and in nothing inside it.
    sentences: seq[Slice[int]]
    references: seq[Reference]


const
  WORD_UTTERANCE = "di'u"
  WORD_FACT = "la'e"  ## Name word that turns words into what they say.
  WORD_SIGN = "lu'e"  ## Name word that turns thing into its sign, so that it undoes `la'e`.
  RULE_TEXT = LUT_NUMBER_BY_RULE["text"]
  RULES_JOINING = ["text", "text-1", "statement-1", "statement-2"].mapIt(LUT_NUMBER_BY_RULE[it])
    ## List rules whose nodes hold words beside sentences, as joiners after `.i` (0 to 13).
  RULES_HOLDING = ["text-1", "paragraphs", "statement-2", "statement-3"]
    .mapIt(LUT_NUMBER_BY_RULE[it])
    ## List rules of those children of such nodes that hold sentences.
  SELMAHO_LEVEL = [(Selmaho.Lu, Selmaho.Lihu), (Selmaho.To, Selmaho.Toi)]
    ## List what opens and closes each level.
  SELMAHO_ADDRESS = [Selmaho.Coi, Selmaho.Doi]
  SELMAHO_BREAK = [Selmaho.I, Selmaho.Niho]
  SELMAHO_PASSED = [Selmaho.To, Selmaho.Toi, Selmaho.Tuhe, Selmaho.Tuhu]
    ## List words that say nothing of their sentence, so none begins or ends with them.
    ##   `li'u` begins none either, as where parser breaks off text that quotation holds.


func current(level: Level): Option[Slice[int]] =
  ## Get sentence that walk reads, as far as it goes.
  if level.start.isSome: result = some(level.start.get ..< level.finish)


func close(walk: var Walk) =
  ## End sentence that walk reads on nearest level.
  let sentence = walk.levels[^1].current
  if sentence.isSome:
    walk.sentences.add sentence.get
    walk.levels[^1].before = sentence
  walk.levels[^1].start = none(int)
  walk.levels[^1].is_full = false


func antecedent(levels: openArray[Level]): Option[Slice[int]] =
  ## Find sentence that `di'u` repeats on nearest level, else on those around it.
  for k in countdown(levels.high, 0):
    if levels[k].before.isSome or k == 0: return levels[k].before
    let around = levels[k-1]
    if levels[k].selmaho == some(Selmaho.Lu) and around.spoken.isSome: return around.spoken
    if levels[k].selmaho == some(Selmaho.To) and around.is_full: return around.current


func read(walk: var Walk, at: int) =
  ## Read one leaf, whose words belong to sentence of nearest level.
  template terminal: untyped = walk.terminals[at]  ## Alias leaf, which `let` would copy.
  if terminal.terminal == TERMINAL_ERASED:
    walk.levels = @[Level()]
    walk.sentences.setLen 0
  if not terminal.isRead or terminal.words.len == 0 or
      SELMAHO_PASSED.anyIt(terminal.isSelmaho(it)):
    return
  if terminal.isSelmaho(Selmaho.Lihu) and walk.levels[^1].start.isNone: return
  if SELMAHO_BREAK.anyIt(terminal.isSelmaho(it)):
    walk.close
    return

  # Begin sentence at its first word, and again where only address stood before.
  let
    role = walk.levels[^1].role
    is_new = walk.levels[^1].start.isNone or
      (role == Role.Statement and not walk.levels[^1].is_full)
  if is_new and role != Role.Remark: walk.levels[^1].start = some(terminal.words[0].start)
  if role == Role.Statement: walk.levels[^1].is_full = true
  walk.levels[^1].finish = terminal.words[^1].finish
  if not terminal.isSelmaho(Selmaho.Koha): return
  for word in terminal.words:
    if word.letters == WORD_UTTERANCE:
      walk.references.add Reference(
        kind: KindPronoun.Utterance,
        pronoun: word.start ..< word.finish,
        antecedent: walk.levels.antecedent,
        is_fact: walk.is_fact
      )


func role(walk: Walk, node: Node): Role =
  ## Tell what words of free modifier do, by word that opens it.
  if node.is_terminal:
    template terminal: untyped = walk.terminals[node.at]
    return if SELMAHO_ADDRESS.anyIt(terminal.isSelmaho(it)): Role.Address else: Role.Remark
  walk.role(node.children[0])


func leave(walk: var Walk, depth: int) =
  ## End each level past `depth`, and keep what quotation said last.
  while walk.levels.len > depth:
    walk.close
    let level = walk.levels.pop
    if level.selmaho == some(Selmaho.Lu) and level.before.isSome:
      walk.levels[^1].spoken = level.before
      walk.levels[^1].finish = level.before.get.b + 1  # Text can leave out `li'u`.


func visit(walk: var Walk, node: Node) =
  ## Walk node in order of text, with level of its own from `lu` or `to` to its end.
  if node.is_terminal:
    walk.read(node.at)
    return
  let
    depth = walk.levels.len
    is_fact = walk.is_fact
  if not node.isRule(RULES_SUMTI): walk.is_fact = false
  node.walkChildren(k, child):
    template terminal: untyped = walk.terminals[child.at]  ## Alias leaf, as `read` does.
    template isLeaf(selmaho: Selmaho): bool = child.is_terminal and terminal.isSelmaho(selmaho)
    if SELMAHO_LEVEL.anyIt(isLeaf(it[1])): walk.leave(depth)

    # Read free modifier and joiner as no part of sentence, save text that hangs from it.
    let role = walk.levels[^1].role
    walk.levels[^1].role =
      if child.isRule(RULE_FREE): walk.role(child)
      elif child.isRule(RULE_TEXT): Role.Statement
      elif not node.isRule(RULES_JOINING) or child.isRule(RULES_HOLDING): role
      elif child.is_terminal and terminal.terminal == $TERMINAL_CMENE: Role.Address
      else: Role.Remark
    walk.visit(child)
    walk.levels[^1].role = role

    # Mark what follows child, i.e. sumti after `la'e`, and speech.
    if isLeaf(Selmaho.Lahe):
      for word in terminal.words:
        if word.letters in [WORD_FACT, WORD_SIGN]: walk.is_fact = word.letters == WORD_FACT
    for (opener, _) in SELMAHO_LEVEL:
      if isLeaf(opener): walk.levels.add Level(selmaho: some(opener))
  walk.leave(depth)
  walk.is_fact = is_fact


func walked(trees: openArray[Node], terminals: seq[TerminalNif]): Walk =
  ## Walk whole text.
  result = Walk(terminals: terminals, levels: @[Level()])
  for tree in trees: result.visit(tree)
  result.close


func referencesUtterance*(trees: openArray[Node], terminals: seq[TerminalNif]): seq[Reference] =
  ## Find each `di'u` of trees, beside sentence that it repeats.
  trees.walked(terminals).references


func sentences*(nif: string): seq[Slice[int]] =
  ## Bound each sentence of text in order of their first bytes, quoted ones among them.
  var
    terminals: seq[TerminalNif]
    trees: seq[Node]
  let module = nif.readModule
  for k in module.roots:
    if not module.text(k).startsWith('.'): trees.add module.toTree(k, terminals)
  trees.walked(terminals).sentences.sortedByIt(it.a)
