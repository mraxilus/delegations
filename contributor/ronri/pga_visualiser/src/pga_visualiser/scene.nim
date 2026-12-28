## Hold objects visualiser draws, and catalogue of operations that derive new ones.
##
## Scene is fixed-capacity and owned by caller, so nothing is allocated after setup.
##   Storage is structure-of-arrays, one array per field.
##     It is addressed by handle rather than dense position.
##     Handle is assigned once, on `addObject`, and never moves again.
##   Label is fixed char storage rather than string, so GUI can edit it in place.
## Free handles thread onto intrusive singly-linked list, `next_free`.
##   `addObject` and `removeObject` run in constant time however many objects scene holds.
##   Link lives inside handle array itself.
##     Dead handle's `next_free` costs nothing beyond what handle carries while alive.
##   Stable handle keeps every cross-frame index GUI holds valid, without generation counter.
##     Such indexes are operands picked, object hovered, object mid-drag.
##     Staleness narrows to removed object's own references.
## Operation catalogue is what makes scene live rather than scripted.
##   Every entry is one of library's named aliases, applied to objects user picks.
##
##   |---------|--------------------------------|--------------------------------------|
##   | Arity   | Operations                     | Meaning                              |
##   |---------|--------------------------------|--------------------------------------|
##   | One     | ⊖ ∩ ∪ \ / ★ ☆ ~ ~∘ - ^ ∙ ∘     | Attitude, support, duals, norms.     |
##   | Two     | + - ∧ ∨ ⟑ ⟇ ∙ ∘ ∧★ ∧☆ ∨★ ∨☆    | Join, meet, geometric products.      |
##   |---------|--------------------------------|--------------------------------------|
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.
##   `saveScene`/`loadScene` are native-only (`when not defined(js)`); browser saves and
##   loads via download/upload.

{.experimental: "strictFuncs".}

import std/[math, options, strformat, strutils, unicode]

import pga
import ./[boundary, format, motors, tessellate, wording]



#[ Scene Configuration ]#

#  Allow caller to resize scene without editing source.
#    E.g. `--define:visualiser.objects_max=128 --define:visualiser.label_max=48`.
const
  OBJECTS_MAX* {.define: "visualiser.objects_max".} = 5040
    ## Bound objects scene may hold at once.
    ##   Sized so demo holds real solar neighbourhood; see `orrery`.
    ##   Four capacities in `mesh` are sized against this and checked below.
    ##     `mesh` cannot see it from where it sits in import order.
  LABEL_MAX* {.define: "visualiser.label_max".} = 40  ## Bound characters label may hold.
static:
  doAssert OBJECTS_MAX > 0, &"Scene capacity must be positive; got `{OBJECTS_MAX}`."
  doAssert LABEL_MAX >= 8, &"Label must hold 8 characters; got `{LABEL_MAX}`."

  # Tie mesh's capacities to this one where both are visible.
  #   Overflowing any is `doAssert` at draw time, dead page, so raising `OBJECTS_MAX` fails
  #   to compile instead.
  doAssert VERTICES_MAX >= 2 * OBJECTS_MAX,
    &"`mesh.VERTICES_MAX` must hold every point drawn twice, `{2*OBJECTS_MAX}` at this " &
    &"capacity; got `{VERTICES_MAX}`."
  doAssert DISCS_MAX >= 2 * OBJECTS_MAX + 1,
    &"`mesh.DISCS_MAX` must hold every plane drawn twice plus a preview, " &
    &"`{2*OBJECTS_MAX + 1}` at this capacity; got `{DISCS_MAX}`."
  doAssert DOMES_MAX >= 2 * OBJECTS_MAX + 1,
    &"`mesh.DOMES_MAX` must hold every horizon plane drawn twice plus a preview, " &
    &"`{2*OBJECTS_MAX + 1}` at this capacity; got `{DOMES_MAX}`."
  doAssert RINGS_MAX >= 2 * OBJECTS_MAX + 1,
    &"`mesh.RINGS_MAX` must hold every plane's rim drawn twice plus a preview, " &
    &"`{2*OBJECTS_MAX + 1}` at this capacity; got `{RINGS_MAX}`."
  # Bind on scene of lines.
  #   Rim is one ring record, so what fills ribbons is two segments `tessellate.addLine`
  #   steps out per anchor, drawn twice.
  doAssert RIBBONS_MAX >= 4 * OBJECTS_MAX + 1,
    &"`mesh.RIBBONS_MAX` must hold a scene of lines, each two segments drawn twice, " &
    &"plus a preview, `{4*OBJECTS_MAX + 1}` at this capacity; got `{RIBBONS_MAX}`."



#[ Type Definitions ]#

type  #  Define label and handle of object, scene, operation, preview, saved object and memory.
  Label* = array[LABEL_MAX, char]
    ## Define object's display text, terminated by 0, so GUI may edit it without allocating.

  Object* = object  ## Define handle onto one live handle's data.
    ##   View on native builds, copy under JS backend.
    ##     There value parameter's address does not carry across calls.
    ##   Holds pointer into `scene`'s storage plus handle number.
    ##     Reading `.geometry`, `.label`, `.ink`, `.isVisible` or `.born` resolves into that
    ##       storage each time.
    ##     Do not hold one across mutation of its own handle (`removeObject` then `addObject`).
    when defined(js):
      scene: Scene
    else:
      scene: ptr Scene
    handle: int

  Scene* = object  ## Define fixed-capacity arena of objects, addressed by stable handle.
    geometries: array[OBJECTS_MAX, Multivector]  ## Store per-handle geometry.
    labels: array[OBJECTS_MAX, Label]  ## Store per-handle display label.
    inks: array[OBJECTS_MAX, Ink]  ## Store per-handle palette entry.
    radii: array[OBJECTS_MAX, float]  ## Store per-handle drawn radius, in world units.
      ##   See `radiusAt`.
      ##   Read only for point: line and plane take their size from camera and horizon.
    are_visible: array[OBJECTS_MAX, bool]  ## Mark per-handle visibility.
    are_alive: array[OBJECTS_MAX, bool]  ## Mark per-handle occupancy; false where handle is free.
    borns: array[OBJECTS_MAX, float]  ## Store per-handle moment object was added.
      ##   Appear animation reads it.
      ##   Not written to scene file, since clock reading means nothing across runs.
      ##   Loaded object is stamped all same, so file replays own construction.
      ##     See `bornReplaying`.
    revisions_placing: array[OBJECTS_MAX, int]  ## Store per-handle revision at which handle's
      ##   placing inputs last changed; see `revisionPlacingAt`.
      ##   Placing inputs are geometry and anchor override.
    orders: array[OBJECTS_MAX, uint32]  ## Store per-handle creation ordinal.
      ##   How many objects scene had ever been given when this one arrived.
      ##   Separate from `borns` because clock reading cannot answer this.
      ##     Two objects added in one frame share reading.
      ##     Loaded readings are stamped for replay.
      ##     Refilled handle keeps old reading until overwritten.
      ##   Only ever increases, and is never reused.
      ##   Survives save and load, because file's object sequence is this order.
      ##     Buys `saveScene` writing objects in order built.
      ##       So reload replays construction even after removals scrambled handle order.
    anchor_overrides: array[OBJECTS_MAX, Option[Position]]  ## Mark where plane's circle should
      ##     centre.
      ##   For object whose construction fixes that more specifically than its support.
      ##     Support is closest to origin; see `creationAnchor`.
      ##   None for anything else.
      ##   Not saved or loaded: rendering hint recomputed from how object was built.
    next_free: array[OBJECTS_MAX, Option[int]]  ## Link to next free handle; intrusive free list.
    handle_free_first: Option[int]  ## Name head of free list; none where scene is full.
    count_live: int  ## Count occupied handles, so `len` need not rescan `are_alive`.
    handle_live_last: int  ## Mark one past highest handle ever occupied; see `bound`.
    count_created: uint32  ## Count ordinals handed out so far, and next one to hand out.
      ##   Counts additions over scene's whole life, never removals.
    count_edits: int  ## Count how many times scene's drawn content has changed; see `revision`.
    index_ink: int  ## Track how far categorical cycle has been walked; next hue to hand out.
      ##   Own counter rather than `len`, because drag that built nothing still steps palette.
      ##     Reader watched colour on band and it should not be offered again.
      ##   Undo restores it with rest of scene.
      ##   Not written to file: `loadScene` sets it from object count.

  Arity* {.pure.} = enum  ## Define count of operands operation consumes.
    One, Two

  Operation* {.pure.} = enum  ## Define every operation GUI may apply to scene's objects.
    ##   Name one-operand operations, in order library's own documentation lists them.
    Attitude, Support, SupportAnti, Bulk, Weight, Unitize,
    ComplementLeft, ComplementRight, DualBulk, DualWeight,
    Reverse, ReverseAnti, Negate,
    ## Name two-operand operations, likewise.
    Add, Subtract, Wedge, WedgeAnti, WedgeDot, WedgeDotAnti, Dot, DotAnti,
    ExpandBulk, ExpandWeight, ContractBulk, ContractWeight,
    ProjectCentral, ProjectOrthogonal,

  Preview* = object  ## Define what applying operation would build, ready to draw and frame.
    ##   One statement of uncommitted construction, shared by every path offering one.
    ##     Drag's rubber-band answer and both apply pickers.
    geometry*: Multivector  ## Hold what operation makes of its operands.
    anchor*: Option[Position]  ## Mark where plane's disc should centre, from `creationAnchor`.
      ##   None for every other kind.
      ##   Carried so previewed plane is drawn exactly where commit will put it.
    operands*: Option[(int, int)]  ## Name handles this was derived from.
      ##   For camera framing preview to keep in view beside it.
      ##   None where there are none to name: staged edit replaces very object it would be
      ##     framed against.
    radius*: float  ## Carry drawn radius preview takes, where it is point; see `radiusAt`.
      ##   Staged session's own, so editing moon previews moon-sized.
      ##   Derived preview takes `RADIUS_OBJECT_DEFAULT`, what commit gives it.

  ObjectSaved* = object
    ## Define one object exactly as scene file holds it, at whatever version wrote file.
    ##   Kind reading works in, and thing `upgradedFrom<n>` carries between versions.
    ##   Distinct from `Object`: value read off bytes that may not describe anything this
    ##   build can make yet.
    ink_ordinal*: int  ## Give palette index, as writing version's `Ink` numbered it.
    is_visible*: bool  ## Tell whether object was visible when saved.
    label*: string  ## Give display label, decoded from file's UTF-8 bytes.
    geometry*: Multivector  ## Hold object itself, one coefficient per basis term.
    radius*: float  ## Carry drawn radius, in world units.
      ##   `RADIUS_OBJECT_DEFAULT` before version 4.

  OperationMemory* = object  ## Define memory of operation last applied, one per arity.
    ##   Picker opens on what reader last reached for.
    ##     Reader applying five wedges in row picks operation once.
    ##   Per arity because two pickers offer disjoint lists.
    ##   Plain value type with no refs, like `Selection`, so GUI holds one by value.
    unary: Operation
    binary: Operation
    is_started: bool  ## Tell whether two above have been set; false leaves defaults below.



#[ Operation Catalogue ]#

const LUT_ARITY_BY_OPERATION*: array[Operation, Arity] = [
  Operation.Attitude: Arity.One,
  Operation.Support: Arity.One,
  Operation.SupportAnti: Arity.One,
  Operation.Bulk: Arity.One,
  Operation.Weight: Arity.One,
  Operation.Unitize: Arity.One,
  Operation.ComplementLeft: Arity.One,
  Operation.ComplementRight: Arity.One,
  Operation.DualBulk: Arity.One,
  Operation.DualWeight: Arity.One,
  Operation.Reverse: Arity.One,
  Operation.ReverseAnti: Arity.One,
  Operation.Negate: Arity.One,
  Operation.Add: Arity.Two,
  Operation.Subtract: Arity.Two,
  Operation.Wedge: Arity.Two,
  Operation.WedgeAnti: Arity.Two,
  Operation.WedgeDot: Arity.Two,
  Operation.WedgeDotAnti: Arity.Two,
  Operation.Dot: Arity.Two,
  Operation.DotAnti: Arity.Two,
  Operation.ExpandBulk: Arity.Two,
  Operation.ExpandWeight: Arity.Two,
  Operation.ContractBulk: Arity.Two,
  Operation.ContractWeight: Arity.Two,
  Operation.ProjectCentral: Arity.Two,
  Operation.ProjectOrthogonal: Arity.Two,
]  ## Map operation to number of operands it consumes.


const LUT_OFFERED_BY_OPERATION = [
  Operation.Attitude: (symbols: "𝐦⊖", name: TermOperationAttitude),
  Operation.Support: (symbols: "𝐦∩", name: TermOperationSupport),
  Operation.SupportAnti: (symbols: "𝐦∪", name: TermOperationSupportAnti),
  Operation.Bulk: (symbols: "𝐦∙", name: TermOperationBulk),
  Operation.Weight: (symbols: "𝐦∘", name: TermOperationWeight),
  Operation.Unitize: (symbols: "𝐦ˆ", name: TermOperationUnitize),
  Operation.ComplementLeft: (symbols: "𝐦ˍ", name: TermOperationComplementLeft),
  Operation.ComplementRight: (symbols: "𝐦¯", name: TermOperationComplementRight),
  Operation.DualBulk: (symbols: "𝐦★", name: TermOperationDualBulk),
  Operation.DualWeight: (symbols: "𝐦☆", name: TermOperationDualWeight),
  Operation.Reverse: (symbols: "𝐦˜", name: TermOperationReverse),
  Operation.ReverseAnti: (symbols: "𝐦˷", name: TermOperationReverseAnti),
  Operation.Negate: (symbols: "−𝐦", name: TermOperationNegate),
  Operation.Add: (symbols: "𝐦 + 𝐧", name: TermOperationAdd),
  Operation.Subtract: (symbols: "𝐦 - 𝐧", name: TermOperationSubtract),
  Operation.Wedge: (symbols: "𝐦 ∧ 𝐧", name: TermOperationWedge),
  Operation.WedgeAnti: (symbols: "𝐦 ∨ 𝐧", name: TermOperationWedgeAnti),
  Operation.WedgeDot: (symbols: "𝐦 ⟑ 𝐧", name: TermOperationWedgeDot),
  Operation.WedgeDotAnti: (symbols: "𝐦 ⟇ 𝐧", name: TermOperationWedgeDotAnti),
  Operation.Dot: (symbols: "𝐦 ∙ 𝐧", name: TermOperationDot),
  Operation.DotAnti: (symbols: "𝐦 ∘ 𝐧", name: TermOperationDotAnti),
  Operation.ExpandBulk: (symbols: "𝐦 ∧ 𝐧★", name: TermOperationExpandBulk),
  Operation.ExpandWeight: (symbols: "𝐦 ∧ 𝐧☆", name: TermOperationExpandWeight),
  Operation.ContractBulk: (symbols: "𝐦 ∨ 𝐧★", name: TermOperationContractBulk),
  Operation.ContractWeight: (symbols: "𝐦 ∨ 𝐧☆", name: TermOperationContractWeight),
  Operation.ProjectCentral: (symbols: "𝐧 ∨ (𝐦 ∧ 𝐧★)", name: TermOperationProjectCentral),
  Operation.ProjectOrthogonal: (symbols: "𝐧 ∨ (𝐦 ∧ 𝐧☆)", name: TermOperationProjectOrthogonal),
]  ## Map operation to symbols it is written with, and key of name it is offered under.
  ##   Operands in Lengyel's mathematical bold, every symbol's placement his.
  ##   Written with spacing modifier letters rather than combining marks.
  ##     Letters are `ˆ` U+02C6, `ˍ` U+02CD, `¯` U+00AF, `˜` U+02DC and `˷` U+02F7.
  ##     Combining marks need shaper Dear ImGui lacks, landing beside operand instead of over it.
  ##     Spacing modifier carries own advance, so both renderers place it same way.
  ##   Not second plain-ASCII table: atlas merges font faces carrying astral-plane glyphs (see
  ##   `visualiser.font_face_math`).
  ##   `const`, so `help.nim` can build catalogue tab from it at compile time.


const COUNT_OPERATION* = ord(Operation.high) + 1
  ## Count operations, for handing whole catalogue to picker.


func notationSymbolic*(operation: Operation): string =
  ## Report symbols operation is written with, without its name.
  ##   `𝐦 ∧ 𝐧`, not `𝐦 ∧ 𝐧  wedge (join)`.
  ##   What picker offers on both front-ends: symbols with name beside them are several times wider.
  ##     They push selection menu's popover past what hand can reach on phone.
  LUT_OFFERED_BY_OPERATION[operation].symbols


func notationNamed*(language: Language, operation: Operation): string =
  ## Report name operation is offered under, other half of `notationSymbolic`.
  ##   `wedge (join)`, not `𝐦 ∧ 𝐧`.
  ##   What help's catalogue tab reads, so tab names each row that every picker offers.
  $wordingText(language, LUT_OFFERED_BY_OPERATION[operation].name)


func toWording*(operation: Operation): Wording = LUT_OFFERED_BY_OPERATION[operation].name
  ## Find row of catalogue that names operation.


const  #  List operators as templates write them, and sign of negation.
  SYMBOLS_OPERATOR_BINARY = ["∧", "∨", "⟑", "⟇", "∙", "∘", "+", "-"]
    ## List binary operators as templates write them, one token between spaces.
  SYMBOLS_OPERATOR_ASSOCIATIVE = ["∧", "∨", "+"]
    ## List binary operators whose chain reads one way however it is bracketed.
    ##   Products are associative too, but chain of them is rare and brackets cost nothing.
  SYMBOLS_OPERATOR_POSTFIX = ["⊖", "★", "☆", "¯", "˜", "˷", "ˆ", "ˍ"]
    ## List unary operators templates write after operand, binding tighter than any binary.
  SYMBOL_NEGATE = "−"  ## Name unary operator templates write before operand, U+2212.


func operatorsOutermost(name: string): seq[string] =
  ## List operators standing at name's top level, outside every parenthesis.
  ##   Binary symbols between spaces, and negation leading name. Empty for atomic name,
  ##   and for one whose only operators are postfix, `L⊖`.
  if name.startsWith(SYMBOL_NEGATE): result.add(SYMBOL_NEGATE)
  var depth = 0
  for token in name.split(' '):
    if depth == 0 and token in SYMBOLS_OPERATOR_BINARY and token notin result:
      result.add(token)
    depth += token.count('(') - token.count(')')


func isParenthesised(name: string): bool =
  ## Report whether one pair of parentheses encloses whole name.
  if name.len < 2 or name[0] != '(' or name[^1] != ')': return false
  var depth = 0
  for i, c in name:
    if c == '(': inc depth
    elif c == ')':
      dec depth
      if depth == 0 and i < name.high: return false
  depth == 0


func nameInContext(name, operator_binding: string; is_unary: bool): string =
  ## Wrap composite operand name in parentheses where template binds it tighter.
  ##   Tighter is measured against name's own outermost operator.
  ##   Leave atomic or already wrapped name alone.
  ##   Under postfix or negation, every composite is wrapped: `(a ∧ b)★`.
  ##   Under binary operator, composite whose only outermost operator is that same one stays flat.
  ##     That holds where operator is associative, as in `a ∧ b ∧ c`.
  ##     Any other composite is wrapped, `(a ∧ b) ∨ c`, `a - (b - c)`.
  ##   Not bare substitution, which read `a ∧ b ∨ c` and named another object.
  if isParenthesised(name): return name
  let outer = operatorsOutermost(name)
  if outer.len == 0: return name
  if not is_unary and outer.len == 1 and outer[0] == operator_binding and
      operator_binding in SYMBOLS_OPERATOR_ASSOCIATIVE:
    return name
  "(" & name & ")"


func notationSubstituted*(operation: Operation; name_first, name_second: string): string =
  ## Build label text applied operation reads as, with real operand names in place.
  ##   Substitutes template's `𝐦`/`𝐧`: `Operation.Wedge` with `a`/`b` gives `a ∧ b`.
  ##   Matches bold operands, not plain ASCII `m`/`n`.
  ##     English description after symbols contains ordinary `m` and `n` constantly.
  ##   Walks template token by token.
  ##     So operand name is inserted once and never rescanned.
  ##       Name containing placeholder survives.
  ##     Template where `𝐧` appears twice (ProjectCentral/ProjectOrthogonal) substitutes both.
  ##   Each occurrence is wrapped for its own binding, `nameInContext`.
  ##     Postfix symbol right after it or negation right before it is unary.
  ##     Otherwise binary operator token beside it binds it.
  const
    operand_first = "𝐦"
    operand_second = "𝐧"
  var tokens = notationSymbolic(operation).split(' ')
  for i in 0..<tokens.len:
    let
      token = tokens[i]
      (placeholder, name) =
        if operand_first in token: (operand_first, name_first)
        elif operand_second in token: (operand_second, name_second)
        else: continue
    let
      at = token.find(placeholder)
      before = token[0..<at]
      after = token[at+placeholder.len .. ^1]
    var is_unary = before.endsWith(SYMBOL_NEGATE)
    for symbol in SYMBOLS_OPERATOR_POSTFIX:
      if after.startsWith(symbol): is_unary = true
    var binding = ""
    if not is_unary:
      if i + 1 < tokens.len and tokens[i+1] in SYMBOLS_OPERATOR_BINARY:
        binding = tokens[i+1]
      elif i > 0 and tokens[i-1] in SYMBOLS_OPERATOR_BINARY:
        binding = tokens[i-1]
    tokens[i] = before & nameInContext(name, binding, is_unary) & after
  tokens.join(" ")


const OPERATIONS_SLIDING = {
  Operation.Add, Operation.Attitude, Operation.ContractWeight, Operation.DotAnti,
  Operation.DualWeight, Operation.ExpandWeight, Operation.Negate, Operation.ProjectOrthogonal,
  Operation.Reverse, Operation.ReverseAnti, Operation.Subtract, Operation.Unitize,
  Operation.Wedge, Operation.WedgeAnti, Operation.WedgeDotAnti,
}
  ## Name operations that commute with slide.
  ##   Run about any origin, then slid back, each gives what it gives about world origin.
  ##   So `applyOperation` runs each about point near its operands.
  ##   Other twelve read origin itself, and run about world origin, which is origin they mean.
  ##     They are support, bulk, weight dot, complements, central projection.
  ##   Suite holds set to exactly operations that commute; reached there through `{.all.}`.


func operated(operation: Operation; m, n: Multivector): Multivector =
  ## Apply catalogue's operation as library names it, about origin operands stand about.
  ##   Suite reaches it through `{.all.}`, as reference `applyOperation` is held to.
  case operation
  of Operation.Attitude: attitude(m)
  of Operation.Support: support(m)
  of Operation.SupportAnti: supportAnti(m)
  of Operation.Bulk: bulk(m)
  of Operation.Weight: weight(m)
  of Operation.Unitize: unitize(m)
  of Operation.ComplementLeft: complementLeft(m)
  of Operation.ComplementRight: complementRight(m)
  of Operation.DualBulk: dualBulk(m)
  of Operation.DualWeight: dualWeight(m)
  of Operation.Reverse: reverse(m)
  of Operation.ReverseAnti: reverseAnti(m)
  of Operation.Negate: negate(m)
  of Operation.Add: add(m, n)
  of Operation.Subtract: subtract(m, n)
  of Operation.Wedge: wedge(m, n)
  of Operation.WedgeAnti: wedgeAnti(m, n)
  of Operation.WedgeDot: wedgeDot(m, n)
  of Operation.WedgeDotAnti: wedgeDotAnti(m, n)
  of Operation.Dot: dot(m, n)
  of Operation.DotAnti: dotAnti(m, n)
  of Operation.ExpandBulk: expandBulk(m, n)
  of Operation.ExpandWeight: expandWeight(m, n)
  of Operation.ContractBulk: contractBulk(m, n)
  of Operation.ContractWeight: contractWeight(m, n)
  of Operation.ProjectCentral: projectCentral(m, n)
  of Operation.ProjectOrthogonal: projectOrthogonal(m, n)


func applyOperation*(operation: Operation; m, n: Multivector): Multivector =
  ## Apply operation to operands, ignoring `n` where operation is unary.
  ##   Operation that commutes with slide (`OPERATIONS_SLIDING`) runs about its model origin.
  ##     Model origin is point of one of its operands.
  ##     Then it slides back through library's own motor.
  ##     Join of two points metre apart one unit out then holds both to micrometres.
  ##     Never about world origin.
  ##       One unit out, its moment `p × q` cancels there to about 1e-5 of itself.
  ##       Both points stand hundreds of kilometres off it.
  ##     Slide back adds `t × d` to small moment, cancelling nothing: rounding is `ε` of
  ##     distance slid.
  ##   Model origin is point operand's own place, first operand's first.
  ##     Cancellation is about point joined.
  ##   Else first finite operand's anchor, its support.
  ##   Else world origin, where no operand stands anywhere finite.
  ##   Implicit: nothing stores it.
  ##   Each slide keeps only grades its multivector occupies; see `slid`.
  ##   Result within rounding of zero, judged against operands that made it, is zero:
  ##   point lying on line joins with it to nothing, never to rounding.
  ##     `objects.classify` reads object at its own scale.
  ##       So rounding left standing reads as plane.
  ##     Every path building from catalogue builds through here.
  ##     Judged on operands as slid, against scale of point they were slid from.
  ##       Each carries rounding of where it stood, so far out rounding still reads as zero.
  ##   Sum is judged against its larger operand, as it rounds to that.
  ##   Result is held in range, as `objects.coefficientsHeld` holds each object.
  ##   Every other operation is homogeneous in each operand.
  ##     So it runs again on `scaleFree` copies, giving positive multiple of result.
  ##     Rounding is at `TOLERANCE_ROUNDING` of one, whatever degree operation has in each operand.
  ##   Cost: three slides, two antiproducts each, and second run of operation.
  ##     Cost is paid once for each preview and each build.

  func originModel(m, n: Multivector): Option[Position] =
    ## Choose model origin: point operand's own place, else finite operand's anchor.
    for operand in [m, n]:
      if classify(operand) == some(Kind.Point):
        let place = position(operand)
        if place.isSome: return place
    for operand in [m, n]:
      if classify(operand).isSome:
        let anchor = positionAnchor(operand)
        if anchor.isSome: return anchor

  func slid(m, slide: Multivector): Multivector =
    ## Carry `m` through slide, keeping only grades `m` occupies.
    ##   Slide keeps every grade, so what lands on another is sandwich's rounding.
    ##     That rounding is about `ε` of distance slid, against `m`.
    ##     Join metre across one unit out reads it as mixed.
    let moved = m.carried(slide)
    var occupied: array[0..DIMENSIONS, bool]
    for b in Basis:
      if m[b] != 0.0: occupied[int(b.grade)] = true
    for b in Basis:
      if occupied[int(b.grade)]: result[b] = moved[b]

  # Slide operands to model origin, or leave them about world origin.
  let origin =
    if operation in OPERATIONS_SLIDING: originModel(m, n)
    else: none(Position)
  var
    (m_model, n_model) = (m, n)
    scale_origin = 1.0
  if origin.isSome:
    let
      origin_point = origin.get.toMultivector
      slide = motorSliding(subtract(1.0.e4, origin_point))
    m_model = slid(m, slide)
    n_model = slid(n, slide)
    scale_origin = origin_point.coefficientLargest
  result = operated(operation, m_model, n_model)

  # Answer zero where that is rounding of zero.
  let is_rounding =
    case operation
    of Operation.Add, Operation.Subtract:
      result.isRounding(
        max(m_model.coefficientLargest, n_model.coefficientLargest) * scale_origin,
      )
    else:
      operated(operation, m_model.scaleFree, n_model.scaleFree).isRounding(scale_origin)
  if is_rounding: return Multivector()

  # Slide result back to world origin.
  if origin.isSome:
    let back = motorSliding(subtract(origin.get.toMultivector, 1.0.e4))
    result = slid(result, back)

  # Hold object in range, and mark value that left range of doubles as not finite.
  #   Scene holds each object in range, so answer of two objects never leaves range of doubles.
  #     Value that names none keeps its size there, as scalar of 1e300, and its product can leave.
  result = result.coefficientsHeld


func creationAnchor*(operation: Operation; m, n, derived: Multivector): Option[Position] =
  ## Resolve point freshly derived plane's circle should centre on, from how it was built.
  ##   Rather than from closest-to-origin support, so it reads as centred where
  ##   construction happened.
  ##   Computed through same operators construction used.
  ##   None for operation or operand kind not recognised here; caller falls back to
  ##   plane's support (`objects.positionAnchor`).
  case operation
  of Operation.Wedge:
    # Centre between point and line's closest approach to it.
    #   Line wedged with point gives plane line lies within, meeting at no single point.
    #   Both unitized first, so sum's weight is exactly two and position read back is
    #   plain midpoint.
    let (line, point) =
      if classify(m) == some(Kind.Line) and classify(n) == some(Kind.Point): (m, n)
      elif classify(n) == some(Kind.Line) and classify(m) == some(Kind.Point): (n, m)
      else: return none(Position)
    position(add(unitize(point), unitize(projectOrthogonal(point, line))))

  of Operation.ExpandWeight:
    # Meet line with plane built perpendicular to it, which crosses at exactly one point.
    let line =
      if classify(m) == some(Kind.Line): m
      elif classify(n) == some(Kind.Line): n
      else: return none(Position)
    position(wedgeAnti(line, derived))

  else: none(Position)



#[ Multivector Formatting ]#

#  Name each basis element as library's `$` names it.
#    `𝟏` for scalar, `𝟙` for antiscalar, bold `𝐞` carrying subscript digits for rest.
#    Exported so both GUIs label coefficient with its basis element.
#      Label reads same as multivector text beside them.
#    Derived rather than transcribed, so build of another dimension names own elements.
#      Rule is second copy of one inside `pga/multivectors.nim`'s `$`, which does not expose it.
#        Check that one whenever this is touched.
const LUT_NAME_BY_BASIS* = block:
  const
    name_scalar = "\u{1D7CF}"  # Mathematical bold digit one.
    name_scalar_anti = "\u{1D7D9}"  # Mathematical double-struck digit one.
    name_vector = "\u{1D41E}"  # Mathematical bold small e.
    codepoint_subscript_zero = 0x2080
  var lut: array[Basis, string]
  for b in Basis:
    lut[b] =
      case b
      of Basis.scalar: name_scalar
      of Basis.scalarAnti: name_scalar_anti
      else:
        # Read index list behind `E` in enum's name, one digit per factor.
        var name = name_vector
        for digit in ($b)[1 .. ^1]:
          name &= $Rune(codepoint_subscript_zero + ord(digit) - ord('0'))
        name
  lut


func basisSaid*(language: Language, b: Basis): string =
  ## Name basis element for screen reader: `e 4 1`, since bold letter and small digits are not read.
  ##   Digits stand apart, since two together would be read as one number.
  case b
  of Basis.scalar: $wordingText(language, TermKindScalar)
  of Basis.scalarAnti: $wordingText(language, TermKindScalarAnti)
  else:
    var said = "e"
    for digit in ($b)[1 .. ^1]: said &= " " & digit
    said


const  #  Bound printed term and printed multivector, in bytes.
  WIDTH_TERM = 32
    ## Bound one printed term in bytes.
    ##   Separator, magnitude at `DIGITS_SIGNIFICANT` with sign and exponent, space, and basis name.
    ##     Basis name is in mathematical bold with subscripts, at up to 13 bytes.
    ##   Bytes, since that is what buffer holds.
  WIDTH_MULTIVECTOR* = (ord(Basis.high) + 1) * WIDTH_TERM + 1
    ## Bound one printed multivector: every basis term at `WIDTH_TERM`, plus terminator.
    ##   Derived from `Basis`, so build of another dimension sizes own buffers.


func coefficientLargestFinite(m: Multivector): float =
  ## Read magnitude of largest finite coefficient; zero where none is.
  ##   `coefficientLargest` already skips NaN, as `max` does, and reads infinity.
  for b in Basis:
    if abs(m[b]) < Inf: result = max(result, abs(m[b]))


func formatMultivector*(m: Multivector, storage: var openArray[char], cursor: var int) =
  ## Print multivector into fixed storage, in same shape library's `$` uses.
  ##   Basis elements named exactly as library names them.
  ##   Both GUIs carry font faces covering those codepoints.
  ##   Magnitudes stay project's four significant digits.
  ##   Appends from `cursor` rather than returning `string`.
  ##     So redrawing every visible object's coefficients every frame never touches heap.
  ##   Term prints where it stands over billionth of largest, as `objects.classify` reads it.
  ##     Never against library's absolute tolerance, as `$` judges.
  ##       Line metre long one unit out carries coefficients near 1e-12, which that prints as zero.
  ##     Largest is read off finite coefficients alone.
  ##       So each coefficient not finite prints, and so does each term beside it.
  ##       Infinite largest would floor each term.
  var floor = TOLERANCE_ABS * m.coefficientLargest
  if floor == Inf: floor = TOLERANCE_ABS * m.coefficientLargestFinite
  var has_written = false
  for b in Basis:
    if abs(m[b]) <= floor: continue
    if m[b] < 0: appendChars(storage, cursor, if has_written: " - " else: "- ")
    elif has_written: appendChars(storage, cursor, " + ")
    appendMagnitude(storage, cursor, abs(m[b]))
    appendChars(storage, cursor, " ")
    appendChars(storage, cursor, LUT_NAME_BY_BASIS[b])
    has_written = true
  if not has_written:
    appendChars(storage, cursor, "0 ")
    appendChars(storage, cursor, LUT_NAME_BY_BASIS[Basis.scalar])


const WIDTH_KIND_WORD* = block:
  ## Bound kind word alone, in bytes with its terminator, as longest language writes it.
  ##   Longest says that value draws nothing, as `horizon plane, nothing to draw` does.
  var
    line: array[256, char]
    longest = 0
  for language in Language:
    for kind in TermKindPoint..TermKindNotFinite:
      var cursor = 0
      appendUndrawn(line, cursor, language, kind)
      longest = max(longest, cursor)
  longest + 1


const SCALE_SUBNORMAL = powerOfTwo(600)
  ## Lift subnormal value into normal range, exactly, for reading its grade alone.
  ##   Takes largest coefficient under `2^-1022` to under `2^-422`, and least `2^-1074` to `2^-474`.
  ##     `scaleFree` then reads it, and nothing overflows.
  ##   Power of two, so lifted copy carries every bit value carried.


func wordingKind(kind: Kind, m: Multivector): Wording =
  ## Name kind `m` stands for, with horizon read off `m`.
  case kind
  of Kind.Point: (if m.isHorizon: TermKindPointHorizon else: TermKindPoint)
  of Kind.Line: (if m.isHorizon: TermKindLineHorizon else: TermKindLine)
  of Kind.Plane: (if m.isHorizon: TermKindPlaneHorizon else: TermKindPlane)


func describeKind*(
  m: Multivector, storage: var openArray[char], cursor: var int, language: Language
) =
  ## Name geometry multivector stands for into fixed storage, for reporting to user.
  ##   Appends from `cursor` onward; see `formatMultivector`.
  ##   Value with NaN or infinite coefficient reads "not finite", before `classify`, which
  ##     can name kind for it.
  ##   Value of no kind is named for what it is: zero, scalar, antiscalar, or mixed grade.
  ##     Grade is read off one `scaleFree` copy, as `kindInto` reads it.
  ##       So rounding under billionth of largest coefficient reads as zero.
  ##     Subnormal value is read off copy `SCALE_SUBNORMAL` lifts, since `scaleFree` gives zero
  ##         for it.
  ##       Object read so names its kind, and says it draws nothing.
  ##       `classify`, which drawing reads, still names no kind for it.
  if not m.isFinite:
    appendUndrawn(storage, cursor, language, TermKindNotFinite)
    return
  let kind = classify(m)
  if kind.isSome:
    appendWording(storage, cursor, language, wordingKind(kind.get, m))
    return
  let
    subnormal = m.coefficientLargest.classify == fcSubnormal
    lifted = if subnormal: SCALE_SUBNORMAL * m else: m
  if subnormal:
    let kind_lifted = classify(lifted)
    if kind_lifted.isSome:
      appendUndrawn(storage, cursor, language, wordingKind(kind_lifted.get, lifted))
      return
  let free = lifted.scaleFree
  appendUndrawn(
    storage,
    cursor,
    language,
    if free.coefficientLargest == 0.0: TermKindZero
    else:
      let read = free.grade
      if read == some(Grade(0)): TermKindScalar
      elif read == some(Grade(4)): TermKindScalarAnti
      else: TermKindMixed,
  )


func multivectorText*(m: Multivector): string =
  ## Print `m` as string, for caller with nowhere fixed to put it.
  ##   Wraps `formatMultivector`, so same object reads same in both front-ends.
  var
    storage: array[WIDTH_MULTIVECTOR, char]
    cursor = 0
  formatMultivector(m, storage, cursor)
  finishChars(storage, cursor)
  storage.toText


func kindText*(language: Language, m: Multivector): string =
  ## Name geometry `m` stands for, as string, for caller with nowhere fixed to put it.
  ##   Wraps `describeKind` rather than restating words, so status line, panel row and
  ##   browser object list cannot drift.
  ##   Allocating is affordable here: called on user action, not per visible object per
  ##   frame.
  var
    storage: array[WIDTH_KIND_WORD, char]
    cursor = 0
  describeKind(m, storage, cursor, language)
  finishChars(storage, cursor)
  storage.toText



#[ Label Storage ]#

const ELLIPSIS_LABEL = "…"
  ## Mark label that did not fit, so shortened name says it was shortened.
  ##   Three bytes of buffer it warns about.
  ##   Derived names compound, so few steps in every name is long enough to cut.
  ##     One ending mid-word reads as name someone chose.

func toChars*(text: string, storage: var openArray[char]) =
  ## Copy text into fixed char storage, marking it with `…` where it will not fit.
  ##   Truncation is deliberate: storage is display only, and GUI must never overrun it.
  ##   Room for mark is measured by `lengthFitting` against smaller capacity.
  ##     It is not measured by backing up over what was written.
  ##     So rewind never lands inside character.
  let capacity = len(storage) - 1
  var cursor = 0
  if lengthFitting(text, capacity) == len(text):
    appendChars(storage, cursor, text)
  else:
    let kept = lengthFitting(text, capacity - len(ELLIPSIS_LABEL))
    if kept > 0: appendChars(storage, cursor, text.toOpenArray(0, kept - 1))
    appendChars(storage, cursor, ELLIPSIS_LABEL)
  finishChars(storage, cursor)


when not defined(js):
  template toCstring*(storage: untyped): cstring = cast[cstring](unsafeAddr storage[0])
    ## Refer to fixed char storage, for handing to GUI as pointer C expects.
    ##   Template rather than function, so address is taken of caller's own storage.
    ##   Desktop-only, guarded rather than policed by comment.
    ##     Address is meaningless on JS backend, so shared module reading storage as text
    ##     wants `toText`.



#[ Scene Editing ]#

func initScene*(): Scene =
  ## Construct empty scene, threading every handle onto free list ahead of first use.
  for handle in 0 ..< OBJECTS_MAX - 1:
    result.next_free[handle] = some(handle + 1)
  result.handle_free_first = some(0)


func len*(scene: Scene): int = scene.count_live
  ## Count live objects held by scene.


func bound*(scene: Scene): int = scene.handle_live_last
  ## Report one past highest handle this scene has ever occupied.
  ##   What walk over "every handle" runs to.
  ##     Handles are stable addresses, so by-handle reader sweeps range rather than dense list.
  ##       At capacity that means testing every handle per frame to draw few.
  ##   High-water mark rather than live count.
  ##     Freed handle in middle leaves ones above occupied.
  ##   Only ever rises.
  ##   Three walks stay at capacity, each saying so where it stands.
  ##     They are free list `initScene` threads, and two object-pool strips.
  ##     Subject of those strips is how much room is left.
  ##   Not `len`: living are not packed at bottom.


func revision*(scene: Scene): int = scene.count_edits
  ## Report how many times scene's drawn content has changed.
  ##   Named apart from field, as `len` and `bound` are.
  ##     Reader named for field it reads recurses under this module's scoping.
  ##   For reader holding something derived from scene between frames, nothing else.
  ##     Object-pool strip and objects list's text, and placements edit between two frames
  ##     moves past; see `bridge.placeEdited`. Frame itself places and builds whole scene.
  ##     Reader compares against what it saw, equality only, and derives again where it
  ##     differs.
  ##     Not version number user sees, not saved.
  ##   Everything changing what is drawn bumps it, and ways to do that are closed.
  ##     Geometry through `setGeometryAt`, ink through `setInk`, visibility through `setVisible`.
  ##     Existence through `addObject`/`removeObject`, birth stamps through `replayFrom`.
  ##     All here, since fields are private.
  ##     Label is not among them: labels are never tessellated.
  ##   Never assign whole scene over live one; go through `restoreFrom`.
  ##     Assignment restores snapshot's own revision.
  ##       Bump after it lands on number already seen, i.e. edit being undone.
  ##       Reader keyed on that number reads undone scene as current.

func markEdited*(scene: var Scene) =
  ## Say that scene's drawn content just changed; see `revision`.
  ##   Called by every writer in this module.
  ##   Caller wanting this for anything else is writing to scene by route that ought to be
  ##   proc here.
  inc scene.count_edits


func restoreFrom*(scene: var Scene, snapshot: Scene) =
  ## Replace scene's whole content with snapshot, at revision no earlier state carried.
  ##   Every whole-scene replacement, i.e. undo, redo, clear, load, comes through here.
  ##     Revision only ever rises and no two states front-end has drawn share one.
  ##   Every live handle is stamped as re-placed.
  ##     Any of them may differ from placements standing for revision before.
  let revision_live = scene.count_edits
  scene = snapshot
  scene.count_edits = max(revision_live, snapshot.count_edits) + 1
  for handle in 0..<scene.bound:
    if scene.are_alive[handle]: scene.revisions_placing[handle] = scene.count_edits


func revisionPlacingAt*(scene: Scene, handle: int): int =
  ## Report revision at which handle's placing inputs last changed.
  ##   Reader between two frames re-places only handles stamped past frame's placements.
  ##     One handle per edit, every handle after `restoreFrom`; see `bridge.placeEdited`.
  ##   Frame build itself places every handle.
  scene.revisions_placing[handle]


func isFull*(scene: Scene): bool = scene.count_live >= OBJECTS_MAX
  ## Report whether scene has no room for another object.


func isAlive*(scene: Scene, handle: int): bool =
  ## Report whether handle currently holds live object.
  ##   For handle read back across frame boundary, e.g. operand picked earlier.
  ##   Two comparisons, not `handle in 0 ..< OBJECTS_MAX`.
  ##     JS backend builds slice object per call, and every by-handle reader asserts through here.
  ##       So one moving frame at capacity allocated one per handle.
  handle >= 0 and handle < OBJECTS_MAX and scene.are_alive[handle]


func handleStepped*(scene: Scene, handle: Option[int], step: int): Option[int] =
  ## Walk to next live handle `step` places on from `handle`, wrapping past both ends.
  ##   None where scene holds nothing; first live handle from start where `handle` is none.
  ##   Handles are sparse, so this searches rather than computes; `OBJECTS_MAX` bounds search.
  ##   Wraps deliberately: drives keyboard traversal.
  ##     Walk stopping dead leaves reader pressing key that silently stopped working.
  if scene.len == 0: return none(int)
  doAssert step != 0, &"Step must be non-zero, or search runs forever; got `{step}`."
  let start = if handle.isSome: handle.get else: -1
  for offset in 1..OBJECTS_MAX:
    let candidate = floorMod(start + step * offset, OBJECTS_MAX)
    if scene.isAlive(candidate): return some(candidate)
  none(int)


func `[]`*(scene: Scene, handle: int): Object =
  ## Read object by handle: handle onto `scene`'s storage, not copy of it.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  when defined(js):
    Object(scene: scene, handle: handle)
  else:
    Object(scene: unsafeAddr scene, handle: handle)


func geometry*(one: Object): lent Multivector = one.scene.geometries[one.handle]
  ## Read object's geometry, straight out of scene handle points at.


func label*(one: Object): lent Label = one.scene.labels[one.handle]
  ## Read object's label, straight out of scene handle points at.


func ink*(one: Object): Ink = one.scene.inks[one.handle]
  ## Read object's palette index, straight out of scene handle points at.


func isVisible*(one: Object): bool = one.scene.are_visible[one.handle]
  ## Read object's visibility, straight out of scene handle points at.


func radius*(one: Object): float = one.scene.radii[one.handle]
  ## Read object's drawn radius, straight out of scene handle points at; see `radiusAt`.


func born*(one: Object): float = one.scene.borns[one.handle]
  ## Read object's `born` reading, straight out of scene handle points at.


func anchorOverride*(one: Object): Option[Position] = one.scene.anchor_overrides[one.handle]
  ## Read where object's circle should centre, if construction fixed that.
  ##   See `creationAnchor`.


when defined(js):
  template geometryAt*(scene: Scene, handle: int): Multivector =
    ## Read object's geometry in place, by handle, without mutable scene.
    ##   Template on JS backend: `lent` func there builds its default result first.
    ##     Result is fresh `Multivector` in 128-byte array V8 backs off its heap.
    ##     Only then does it return slot over it.
    ##     Placing reads every object each frame, so that was one build per object.
    ##     `noinit` leaves that build in place, as library's own `+` shows.
    ##   Expansion ends in `block`, so it is value rather than location.
    ##     Write through it fails to compile, as through C's `lent`; see `test_scene`.
    ##     JS hands slot on uncopied; `let` of it copies, from unchanged parameter too (read in JS).
    ##       `lent` func would alias there, but builds as much at each call (read in JS).
    ##   Borrow lives only while scene is unchanged; do not hold one across edit.
    ##   Message concatenated: `fmt` macro cannot see template's own `let`.
    let handle_read = handle
    doAssert scene.isAlive(handle_read),
      "Object handle must be alive; got `" & $handle_read & "`."
    (block: scene.geometries[handle_read])
else:
  func geometryAt*(scene: Scene, handle: int): lent Multivector =
    ## Read object's geometry in place, by handle, without mutable scene.
    ##   `lent`, not `var`: borrow cannot be written through.
    ##   Func on C backend, where `lent` is pointer and builds nothing.
    ##     JS template's `block` would copy twice here, into temporary and out.
    ##   `lent` pays only where result is never bound: binding result to `let` copies.
    ##     So caller wanting saving uses call inline.
    ##   Borrow lives only while scene is unchanged; do not hold one across edit.
    doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
    scene.geometries[handle]


func setGeometryAt*(scene: var Scene, handle: int, geometry: Multivector) =
  ## Write object's geometry, by handle, only way live object's geometry changes.
  ##   Setter rather than `var Multivector`, for reason `geometryAt` gives and second.
  ##     Every write passes one door; see `revision`.
  ##       Only so can front-end holding last frame's meshes know scene changed.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.geometries[handle] = geometry.coefficientsHeld
  scene.markEdited()
  scene.revisions_placing[handle] = scene.count_edits


func labelAt*(scene: var Scene, handle: int): var Label =
  ## Reach object's label for editing, by handle.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.labels[handle]


func isVisible*(scene: Scene, handle: int): bool =
  ## Read object's visibility by value, by handle rather than through `Object`; see `inkAt`.
  ##   Read and written through plain accessor pair, never `var bool`-returning one.
  ##     Proc handing back `var bool` over `array[N, bool]` miscompiles under JS backend.
  ##       It reads `undefined` and writes to dropped copy.
  ##     `setVisible` is writer.
  scene.are_visible[handle]


func inkAt*(scene: Scene, handle: int): Ink =
  ## Read object's palette index, by handle rather than through `Object`.
  ##   Beside `Object.ink` for caller reading many objects per frame.
  ##     Under JS backend `Object` holds `Scene` by value.
  ##       So constructing one to read single field copies whole scene.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.inks[handle]


func radiusAt*(scene: Scene, handle: int): float =
  ## Read object's drawn radius, in world units, by handle rather than through `Object`.
  ##   Beside `Object.radius` for same reason `inkAt` sits beside `Object.ink`.
  ##   World units rather than pixels.
  ##     So object shrinks with distance as everything else drawn at position does.
  ##   Front-end holds least on-screen size, not this.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.radii[handle]


func bornAt*(scene: Scene, handle: int): float =
  ## Read moment object arrived, by handle rather than through `Object`; see `inkAt`.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.borns[handle]


func orderAt*(scene: Scene, handle: int): uint32 =
  ## Read where object stands in order this scene's objects were created, by handle.
  ##   Comparable only within one scene: counts additions to this arena.
  ##     Says nothing about wall-clock time or another scene's ordinals.
  ##   Steps of one undo timeline count as one scene: each restores count beside its objects.
  ##     Edit after undo truncates future that held any ordinal it reuses.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.orders[handle]


func siftDown(scene: Scene; handles: var array[OBJECTS_MAX, int]; root, count: int) =
  ## Sift handle at `root` down until neither child carries later ordinal, over first `count`.
  var parent = root
  while true:
    var child = 2 * parent + 1
    if child >= count: return
    if child + 1 < count and scene.orders[handles[child+1]] > scene.orders[handles[child]]:
      inc child
    if scene.orders[handles[parent]] >= scene.orders[handles[child]]: return
    swap(handles[parent], handles[child])
    parent = child


func handlesCreated*(scene: Scene, handles: var array[OBJECTS_MAX, int]): int =
  ## Fill `handles` with every live handle, oldest creation first; report how many were filled.
  ##   Caller's own array rather than `seq`, so no allocation on either backend.
  ##   Heapsort on `orders`, in place, O(n log n).
  ##     Runs per drawer refresh on browser and per edit on desktop, not once per save.
  ##     Quadratic sort here was most of desktop frame at capacity; figures in `PROVENANCE.md`.
  ##   To `bound`, by handle: no handle above watermark has ever held anything.
  for handle in 0..<scene.bound:
    if not scene.are_alive[handle]: continue
    handles[result] = handle
    inc result
  for root in countdown(result div 2 - 1, 0): siftDown(scene, handles, root, result)
  for last in countdown(result - 1, 1):
    swap(handles[0], handles[last])
    siftDown(scene, handles, 0, last)


when defined(js):
  template anchorOverrideAt*(scene: Scene, handle: int): Option[Position] =
    ## Read where object's circle should centre, by handle rather than through `Object`.
    ##   See `inkAt`.
    ##   Template on JS backend, as `geometryAt` is: `lent` func there builds its default result.
    ##     Default is `Option` and its `Position`, two objects for each call (read in JS).
    ##     Placing whole scene reads it for each live handle, each frame.
    ##   Expansion ends in `block`, so write through it fails to compile; see `test_scene`.
    ##   Message concatenated: `fmt` macro cannot see template's own `let`.
    let handle_read = handle
    doAssert scene.isAlive(handle_read),
      "Object handle must be alive; got `" & $handle_read & "`."
    (block: scene.anchor_overrides[handle_read])
else:
  func anchorOverrideAt*(scene: Scene, handle: int): lent Option[Position] =
    ## Read where object's circle should centre, by handle rather than through `Object`.
    ##   See `inkAt`.
    ##   `lent` on C backend, as `geometryAt` is: pointer, and builds nothing.
    ##     Placing whole scene reads it for each live handle, each frame.
    doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
    scene.anchor_overrides[handle]



#[ Searching Objects ]#

const BLANKS_SEARCH = {' ', '\t'}  ## Name characters parting one word of search from next.


func isSearching*(query: openArray[char]): bool =
  ## Report whether `query` holds any word, rather than nothing or blanks alone.
  ##   Blank query narrows nothing, so front-end shows no count and no `select all` for it.
  ##   Reads to terminator or to end, as `isMatchingSearch` does.
  for ch in query:
    if ch == '\0': return false
    if ch notin BLANKS_SEARCH: return true
  false


func isMatchingSearch*(
  scene: Scene, handle: int, query: openArray[char], language: Language
): bool =
  ## Report whether object answers `query`: each word of it stands in label or kind word.
  ##   Kind word is one `language` shows, since reader types what they see beside object.
  ##   Word matches anywhere, ASCII case folded.
  ##     So `jup` finds `Jupiter`, and `horizon` finds every horizon object, whatever it is called.
  ##   Every word must stand, each in either place: `horizon m1` is horizon object whose label
  ##   holds `m1`.
  ##   Blank query answers every object, since list with nothing typed is whole list.
  ##   Reads to terminator or to end, so fixed buffer desktop types into and string page sends
  ##   read same.
  ##   Kind word is described only where label misses word, since it is dearer of two reads.
  ##   Cost: fold is ASCII alone, so non-ASCII byte matches only itself; `é` does not find `É`.

  func lengthTerminated(text: openArray[char]): int =
    ## Count characters ahead of terminator, or all of them where none stands.
    while result < text.len and text[result] != '\0': inc result

  func isHoldingWord(text, query: openArray[char]; start, stop: int): bool =
    ## Report whether `query[start ..< stop]` stands in `text` ahead of its terminator, folded.
    let
      length_text = lengthTerminated(text)
      length_word = stop - start
    for at in 0 .. length_text - length_word:
      var offset = 0
      while offset < length_word and
          text[at+offset].toLowerAscii == query[start+offset].toLowerAscii:
        inc offset
      if offset == length_word: return true
    false

  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  var
    kind: array[WIDTH_KIND_WORD, char]
    is_kind_described = false
    start = 0
  let length_query = lengthTerminated(query)
  while start < length_query:
    if query[start] in BLANKS_SEARCH:
      inc start
      continue
    var stop = start
    while stop < length_query and query[stop] notin BLANKS_SEARCH: inc stop
    if not isHoldingWord(scene.labels[handle], query, start, stop):
      if not is_kind_described:
        var cursor = 0
        describeKind(scene.geometries[handle], kind, cursor, language)
        finishChars(kind, cursor)
        is_kind_described = true
      if not isHoldingWord(kind, query, start, stop): return false
    start = stop
  true


func handlesMatching*(
  scene: Scene,
  query: openArray[char],
  language: Language,
  handles: var array[OBJECTS_MAX, int],
  kept: openArray[int],
): tuple[count_shown, count_matched: int] =
  ## Fill `handles` with every live handle `query` matches or `kept` names, oldest creation first.
  ##   Report how many were filled, and how many of those `query` matches.
  ##   `kept` stays whatever query says.
  ##     Selection, and row open for edit, never leave list under reader searching past them.
  ##   Kept handle sits in creation order among matches, where it sits without search.
  ##   Count matched is what query alone lists.
  ##     So front-end can say that nothing matched while kept rows still stand.
  ##   Filters `handlesCreated` in place, so order is creation order.
  ##     Marks kept handles once, rather than scanning `kept` per handle.
  ##       Whole selection can be kept.
  ##       Scan per handle costs 25 million comparisons at capacity.
  var is_kept: array[OBJECTS_MAX, bool]
  for handle in kept:
    doAssert handle in 0..<OBJECTS_MAX, &"Kept handle must be in range; got `{handle}`."
    is_kept[handle] = true
  let count = scene.handlesCreated(handles)
  for position in 0..<count:
    let
      handle = handles[position]
      is_matched = scene.isMatchingSearch(handle, query, language)
    if is_matched: inc result.count_matched
    if is_matched or is_kept[handle]:
      handles[result.count_shown] = handle
      inc result.count_shown



#[ Previewing Construction ]#

func previewApplying*(scene: Scene; operation: Operation; first, second: int): Option[Preview] =
  ## Resolve what applying `operation` to these two handles would build.
  ##   None where it would build nothing worth showing.
  ##     Either handle dead, since picker left open across delete is ordinary.
  ##     Result with no drawable kind, covering wrong grades and pair already lying on
  ##     each other.
  ##   Takes handles rather than multivectors so operands travel with answer.
  ##   Unary operation ignores `second`; pass first handle again, as every commit path does.
  if not (scene.isAlive(first) and scene.isAlive(second)): return
  let
    m = scene.geometryAt(first)
    n = scene.geometryAt(second)
    derived = applyOperation(operation, m, n)
  if classify(derived).isNone: return
  some(Preview(
    geometry: derived,
    anchor: creationAnchor(operation, m, n, derived),
    operands: some((first, second)),
    radius: RADIUS_OBJECT_DEFAULT,
  ))


func previewStaging*(geometry: Multivector, radius: float): Preview =
  ## Hold open edit session's staged geometry as preview, at session's own radius.
  ##   No anchor and no operands: neither front-end draws that preview about stored point.
  ##     Object it would be framed against is one it replaces; see `Preview`.
  ##   Radius is staged one.
  ##     Otherwise preview of moon under edit was drawn at default.
  ##     It then read as grey disc three times its size.
  Preview(
    geometry: geometry.coefficientsHeld,
    anchor: none(Position),
    operands: none((int, int)),
    radius: radius,
  )


func setInk*(scene: var Scene, handle: int, ink: Ink) =
  ## Rewrite object's palette index, by handle.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.inks[handle] = ink
  scene.markEdited()


func setRadius*(scene: var Scene, handle: int, radius: float) =
  ## Rewrite object's drawn radius, by handle, mirroring `setInk`.
  ##   Bumps `revision` only: radius is not placing input, nothing about where object
  ##   stands changes.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  doAssert radius > 0.0, &"Object radius must be positive; got `{radius}`."
  scene.radii[handle] = radius
  scene.markEdited()


func setVisible*(scene: var Scene, handle: int, is_visible: bool) =
  ## Rewrite object's visibility, by handle, mirroring `setInk`.
  ##   Only writer: `isVisibleAt(...) = visible` accessor silently lands on copied
  ##   primitive under JS backend; see `isVisible`.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.are_visible[handle] = is_visible
  scene.markEdited()


iterator items*(scene: Scene): Object =
  ## Yield each live object, in handle order.
  ##   Walks to `bound`, as sibling `pairs` does; check both when either changes.
  for handle in 0..<scene.bound:
    if scene.are_alive[handle]: yield scene[handle]


iterator pairs*(scene: Scene): (int, Object) =
  ## Yield each live object together with handle it stands at, in handle order.
  ##   Walks to `bound` rather than capacity; sibling of `objects`.
  ##     So every consumer stops sweeping empty handles at once.
  for handle in 0..<scene.bound:
    if scene.are_alive[handle]: yield (handle, scene[handle])


func addObject*(
  scene: var Scene,
  geometry: Multivector,
  label: string,
  ink: Ink,
  now = 0.0,
  anchor_override = none(Position),
  radius: float = RADIUS_OBJECT_DEFAULT,
): int {.discardable.} =
  ## Insert object into scene at first free handle, visible; report handle used.
  ##   Silently refuses nothing: caller checks `isFull` first, as scene cannot grow.
  ##   `now` is stamped as object's `born` reading.
  ##     Default reads as "born at dawn of time" and never animates.
  ##   `anchor_override` is where plane's circle should centre instead of support.
  ##     That holds where construction fixes it; see `creationAnchor`.
  ##   `radius` is how large point is drawn, in world units; see `radiusAt`.
  doAssert not scene.isFull,
    &"Scene holds at most {OBJECTS_MAX} objects, raise `--define:visualiser.objects_max`; got " &
    &"`{scene.len}`."
  result = scene.handle_free_first.get
  scene.handle_free_first = scene.next_free[result]
  scene.geometries[result] = geometry.coefficientsHeld
  toChars(label, scene.labels[result])
  scene.inks[result] = ink
  doAssert radius > 0.0, &"Object radius must be positive; got `{radius}`."
  scene.radii[result] = radius
  scene.are_visible[result] = true
  scene.are_alive[result] = true
  scene.borns[result] = now
  scene.anchor_overrides[result] = anchor_override
  # Stamp arrival relative to everything else, which handle cannot say.
  #   Refilled handle sits wherever free list put it.
  scene.orders[result] = scene.count_created
  inc scene.count_created
  inc scene.count_live
  scene.handle_live_last = max(scene.handle_live_last, result + 1)
  scene.markEdited()
  scene.revisions_placing[result] = scene.count_edits


func removeObject*(scene: var Scene, handle: int) =
  ## Drop object at handle, in constant time: handle returns to free list, nothing moves.
  doAssert scene.isAlive(handle), &"Object handle must be alive; got `{handle}`."
  scene.are_alive[handle] = false
  scene.next_free[handle] = scene.handle_free_first
  scene.handle_free_first = some(handle)
  dec scene.count_live
  scene.markEdited()



#[ Scene Persistence ]#

## Define binary format project invents for itself.
##   Every multi-byte field is little-endian, rule rather than habit.
##     Browser script writes and reads same file through `DataView`.
##       `DataView` demands explicit order and is given `true`.
##     Host-native layout leaves two agreeing only while every machine is little-endian.
##       On big-endian one desktop would write file its own browser build could not read.
##   Little-endian because it is what every file written so far contains, so rule cost no
##   format version.
##
##   |----------|--------------------------------------------------------------|
##   | Bytes    | Field                                                        |
##   |----------|--------------------------------------------------------------|
##   | 4        | Magic `PGAS` catches wrong file at glance; `RGAS` read too.  |
##   | 1        | Format version.                                              |
##   | 1        | Basis count (terms per multivector); must match this build's |
##   |          |   own count, or file was saved under different PGA dimension |
##   |          |   or metric and cannot be read here.                         |
##   | 4        | Object count, little-endian `uint32`.                          |
##   | per object | Ink (1), visibility (1), label length (1) then that many     |
##   |          |   bytes, one little-endian `float` per basis term, radius as |
##   |          |   one more little-endian `float`.                            |
##   |----------|--------------------------------------------------------------|
##
## Only live objects are written, in order created, whole of what version 3 added.
##   Handle numbers mean nothing once reloaded.
##     Sequence carries ordering, so no ordinal is written beside each object.
##   `born` is not written: clock reading meaningless across runs.
##     Loaded object is stamped by `bornReplaying`, so file plays back own construction.
##   Label is written as exactly as many bytes as it holds, not padded to `LABEL_MAX`.
## Every version ever written is still readable.
##   Scene file is reader's own work; build refusing it has destroyed it.
##
##   |---------|-------------------------------------------------------------------|
##   | Version | Read as                                                           |
##   |---------|-------------------------------------------------------------------|
##   | 7       | Exactly.                                                          |
##   | 6       | Exactly, except one byte follows each object's radius, saying     |
##   |         |   whether it shone; read and dropped; see `upgradedFrom6`.        |
##   | 5       | As 6, and palette had one more structural ink, `Algebra`, at      |
##   |         |   ordinal 7; every hue past it moves one down; see                |
##   |         |   `upgradedFrom5`.                                                |
##   | 4       | Exactly; see `upgradedFrom4`.                                     |
##   | 3       | Exactly, except every object is drawn at `RADIUS_OBJECT_DEFAULT`, size |
##   |         |   version 3 drew everything at; see `upgradedFrom3`.              |
##   | 2       | Exactly, except object sequence is handle order, so scene whose       |
##   |         |   objects were removed and re-added replays out of build order.   |
##   |         |   Byte-identical to version 3 but for version itself.             |
##   | 1       | Geometry, label and visibility exactly; colours one hue along     |
##   |         |   for three that were retired; see `upgradedFrom1`.               |
##   |---------|-------------------------------------------------------------------|
##
## Old file is upgraded to today's shape, never read in old build's dialect.
##   Reading is written once, against `VERSION_SCENE`.
##   Everything past version did differently lives in one `upgradedFrom<n>` per boundary.
##     `objectUpgraded` walks objects up chain one step at time.
##   Reader branching on version at each field spreads every past decision across whole reader.
##     Version that breaks is then one nobody has file of to notice.
##   Adding version means adding one func.

const  #  Name magic, extension and versions of scene file.
  MAGIC_SCENE* = "PGAS"  ## Open every scene file this build saves with these four bytes.
  MAGICS_SCENE_READ* = [MAGIC_SCENE, "RGAS"]
    ## Name each magic reader takes, under either extension.
    ##   `RGAS` opened each file saved before project took name PGA. Bytes after magic did
    ##   not change, so one reader serves both.
  EXTENSION_SCENE* = ".pgascene"  ## Name extension this build saves scene file under.
  EXTENSIONS_SCENE_READ* = [EXTENSION_SCENE, ".rgascene"]
    ## Name each extension page reads scene file under, from its picker or inside zip.
    ##   `.rgascene` is extension of files saved before project took name PGA.
  VERSION_SCENE* = 7'u8
    ## Stamp format version this build writes.
    ##   Every version down to `VERSION_SCENE_LEAST` is still read; see table above.
    ##   Version 2 moved every stored ink ordinal.
    ##     `Ink` then gained reserved `Invalid` handle and lost three categorical ones.
    ##   Version 3 began writing objects in creation order.
    ##     Bytes are shaped identically.
    ##       So this number alone says whether sequence is build order or handle order.
    ##   Version 4 appended one `float64` radius to each object, after its geometry.
    ##   Version 5 appended one shines byte to each object, after its radius.
    ##   Version 7 dropped it: nothing shines, every point is shaded from world's up.
  VERSION_SCENE_RADIUS* = 4'u8
    ## Record first version whose objects carry radius; see `isCarryingRadius`.
  VERSION_SCENE_SHINE* = 5'u8
  VERSION_SCENE_SHINE_LAST* = 6'u8
    ## Record first and last version whose objects carry shines byte; see `isCarryingShine`.
  VERSION_SCENE_LEAST* = 1'u8
    ## Bound oldest format version this build still reads.
    ##   One, and it stays one: version floor that rises throws reader's work away.
    ##   Reading old version costs mapping func and suite case; refusing costs scene.

const LUT_WORDING_BY_INDEX_INK: array[COUNT_INK_CATEGORICAL, Wording] = [
  TermInkRose, TermInkCopper, TermInkOlive, TermInkJade, TermInkCobalt,
]
  ## Map categorical ink, by its place in run, to key of its name.
  ##   Order is `Ink`'s own, which suite holds. Structural ink is offered nowhere, and has no name.


func nameInk*(language: Language, ink: Ink): cstring =
  ## Name categorical ink as colour pickers offer it.
  doAssert ink >= INK_CATEGORICAL_FIRST, "Ink must be categorical; got `" & $ink & "`."
  wordingText(language, LUT_WORDING_BY_INDEX_INK[ink.categoricalIndex])


func inkCycled*(index: int): Ink = inkCategorical(index mod COUNT_INK_CATEGORICAL)
  ## Choose palette index for object at given position, cycling categorical inks.
  ##   Same run colour picker offers, so nothing cycles to colour user could not have
  ##   chosen.


func inkNext*(scene: Scene): Ink = inkCycled(scene.index_ink)
  ## Read hue next object built will wear, without taking it.
  ##   What drag in flight is drawn in; see `interaction.inkOfDrag`.
  ##     So band, comet and preview show colour thing being built will be.
  ##   Peeking and taking are separate because previewing happens every frame.


func takeInk*(scene: var Scene): Ink =
  ## Read hue for object being built, and step cycle past it.
  result = scene.inkNext
  inc scene.index_ink


func skipInk*(scene: var Scene) =
  ## Step cycle without building anything.
  ##   For construction gesture that ended in no object.
  ##     Reader was shown colour for whole drag.
  ##     Offering same colour again reads as gesture not registering.
  inc scene.index_ink


func continueInks*(scene: var Scene) =
  ## Set cycle past every object that scene file brought.
  ##   Next object built then does not repeat first object's hue.
  ##   File stores no place in cycle, so count of objects gives it.
  scene.index_ink = scene.len

const  #  Record first categorical and last palette index of version-1 file.
  ORDINAL_INK_CATEGORICAL_V1* = 7
    ## Record where categorical hues began in `Ink` version-1 file was written under.
    ##   That palette ran `Backdrop, AxisX, AxisY, AxisZ, Grid, Guide, Outline` then eight
    ##   hues `Rose, Copper, Olive, Jade, Cobalt, Violet, Magenta, Cerise`.
    ##   Seven structural inks are unchanged.
    ##   Structural ink reserved after them, `Invalid`, moves hues along.
    ##     So fold reads today's start through `inkCycled`.
    ##   Recorded as number because enum it indexes no longer exists.
  ORDINAL_INK_HIGH_V1* = 14
    ## Record last palette index version-1 file could name, `Cerise`'s.
    ##   Bounded because fold would otherwise turn any number into some hue.
    ##     Quietly colouring corrupt byte is guessing format refuses everywhere else.


func isSceneMagic*(magic: string): bool =
  ## Decide whether scene file opening with these bytes is one reader takes.
  ##   Every magic is as long as `MAGIC_SCENE`, so reader reads that many bytes for any.
  static:
    for one in MAGICS_SCENE_READ: doAssert len(one) == len(MAGIC_SCENE)
  magic in MAGICS_SCENE_READ


func isSceneVersionReadable*(version: uint8): bool =
  ## Report whether this build can read scene file stamped with this version.
  version >= VERSION_SCENE_LEAST and version <= VERSION_SCENE


func isCarryingRadius*(version: uint8): bool = version >= VERSION_SCENE_RADIUS
  ## Report whether file of this version carries radius after each object's geometry.
  ##   Both readers ask this rather than compare against literal; see `nimSceneHasRadius`.


func isCarryingShine*(version: uint8): bool =
  ## Report whether file of this version carries shines byte after each object's radius.
  ##   Reader skips it: no build reads it into anything since version 7.
  ##   Asked as `isCarryingRadius` is; see `nimSceneHasShine`.
  version >= VERSION_SCENE_SHINE and version <= VERSION_SCENE_SHINE_LAST


const ORDINAL_INK_ALGEBRA_V5 = 7
  ## Record structural ink `Algebra`, debug layer's hue, held in palette up to version 5.
  ##   Sat after `Outline` and before `Invalid`, so every ink past it is one down today.
  ##   Recorded as number because enum entry it indexes no longer exists.


func upgradedFrom1(saved: ObjectSaved): Option[ObjectSaved] =
  ## Carry one object from what version 1 meant to what version 2 means.
  ##   None where version 1 could not have written it.
  ##   Only palette moved: version 1's hues began earlier and ran three longer.
  ##     Seven structural inks untouched, five surviving hues land on today's first five.
  ##     Three retired ones fold onto hues by same cycle `inkCycled` walks.
  ##   One file this gets wrong is browser's own.
  ##     It stamped version 1 onto version-2 content for while; nothing in bytes tells it apart.
  ##     Its colours come back one hue along; saving restamps it.
  ##     Treating version 1 as 2 would refuse genuine version-1 file whose `Magenta` and
  ##     `Cerise` fall past palette.
  if saved.ink_ordinal < 0 or saved.ink_ordinal > ORDINAL_INK_HIGH_V1: return none(ObjectSaved)
  var carried = saved
  if carried.ink_ordinal >= ORDINAL_INK_CATEGORICAL_V1:
    # Land in version 2's palette, not today's: hues there sat one past `Algebra`.
    #   `upgradedFrom5` takes them down, as it does for every file of versions 2 to 5.
    carried.ink_ordinal =
      ord(inkCycled(carried.ink_ordinal - ORDINAL_INK_CATEGORICAL_V1)) + 1
  some(carried)


func upgradedFrom2(saved: ObjectSaved): Option[ObjectSaved] = some(saved)
  ## Carry one object from what version 2 meant to what version 3 means, which is nothing.
  ##   Version 3 changed only what sequence promises, and object alone carries no sequence.
  ##     Version-2 file's order is taken as creation order, closest thing it has.
  ##   Kept as explicit step so chain has one entry per boundary.


func upgradedFrom3(saved: ObjectSaved): Option[ObjectSaved] =
  ## Carry one object from what version 3 meant to what version 4 means.
  ##   Version 3 wrote no radius, and drew every point at one fixed pixel size.
  ##     Reader fills `RADIUS_OBJECT_DEFAULT`, that size at opening camera, so old scene
  ##     opens looking as it was saved.
  var carried = saved
  carried.radius = RADIUS_OBJECT_DEFAULT
  some(carried)


func upgradedFrom4(saved: ObjectSaved): Option[ObjectSaved] = some(saved)
  ## Carry one object from what version 4 meant to what version 5 means, which is nothing.
  ##   Version 5 added byte saying whether point shone, which no build reads any more.
  ##   Kept as explicit step so chain has one entry per boundary.


func upgradedFrom5(saved: ObjectSaved): Option[ObjectSaved] =
  ## Carry one object from what version 5 meant to what version 6 means.
  ##   Version 6 dropped `Algebra` from palette; hues past it move one down.
  ##   None for object wearing it: structural ink no build ever assigned to object.
  ##     So byte saying so is corrupt, refused as every other unwritable byte is.
  if saved.ink_ordinal == ORDINAL_INK_ALGEBRA_V5: return none(ObjectSaved)
  var carried = saved
  if carried.ink_ordinal > ORDINAL_INK_ALGEBRA_V5: dec carried.ink_ordinal
  some(carried)


func upgradedFrom6(saved: ObjectSaved): Option[ObjectSaved] = some(saved)
  ## Carry one object from what version 6 meant to what version 7 means, which is nothing.
  ##   Version 7 dropped shines byte; reader skipped it before this step.
  ##     Object carries nothing from it.


func objectUpgraded*(saved: ObjectSaved, version: uint8): Option[ObjectSaved] =
  ## Carry object read from file of `version` up to shape this build works in.
  ##   One boundary at time; none where no version could have written it.
  ##   On success every field is at `VERSION_SCENE`'s meaning, so caller may take
  ##   `Ink(ink_ordinal)` without further check.
  ##     Last guard here buys that, checked once at end.
  if not isSceneVersionReadable(version): return none(ObjectSaved)
  var carried = saved
  for boundary in version..<VERSION_SCENE:
    let stepped =
      case boundary
      of 1'u8: carried.upgradedFrom1
      of 2'u8: carried.upgradedFrom2
      of 3'u8: carried.upgradedFrom3
      of 4'u8: carried.upgradedFrom4
      of 5'u8: carried.upgradedFrom5
      of 6'u8: carried.upgradedFrom6
      else: none(ObjectSaved)  # Unreachable: `isSceneVersionReadable` bounds walk above.
    if stepped.isNone: return none(ObjectSaved)
    carried = stepped.get
  if carried.ink_ordinal notin ord(Ink.low)..ord(Ink.high): return none(ObjectSaved)
  # Refuse radius no build could have written, as palette index is refused above.
  #   Zero or negative would draw nothing and trip `addObject`; NaN compares false to both.
  if not (carried.radius > 0.0): return none(ObjectSaved)
  # Hold radius to most that either editor gives, since builds before that bound wrote any.
  #   Infinite one left horizon and depth of whole frame without number.
  carried.radius = min(carried.radius, RADIUS_OBJECT_MOST)
  some(carried)


const  #  Schedule appearance of loaded objects, and bound whole replay.
  SECONDS_REPLAY_STEP* = 0.12
    ## Separate one loaded object's appearance from next by this beat.
    ##   Shorter than `tessellate.ANIMATION_SECONDS`.
    ##     So each object is still growing as next arrives.
    ##     Replay reads as one construction unfolding.
  SECONDS_REPLAY_WHOLE* = 2.5
    ## Bound how long whole replay may take, however many objects arrive.
    ##   Full `OBJECTS_MAX` scene at full beat would take many times longer.
    ##     Beat shortens instead, keeping order legible while bounding wait.


func bornReplaying*(index, count: int; now: float): float =
  ## Stamp `index`-th of `count` objects arriving together, one after another from `now`.
  ##   One rule both loaders use, i.e. desktop's `loadScene` and browser's `bridge.nimSceneAddRaw`.
  ##     Beat computed twice drifts.
  ##   `count` is whole arrival, so beat can be shortened to fit cap.
  ##     Caller not knowing whole passes own index plus one and gets unbounded beat.
  let step =
    if count <= 1: SECONDS_REPLAY_STEP
    else: min(SECONDS_REPLAY_STEP, SECONDS_REPLAY_WHOLE / float(count - 1))
  now + float(index) * step


func replayFrom*(scene: var Scene, now: float) =
  ## Stamp every live object to arrive one after another from `now`, oldest creation first.
  ##   Scene assembled at once then plays back as construction it is.
  ##   For arrivals reader did not build and is about to be shown whole.
  ##     Such arrivals are opening scene and demo preset.
  ##     Scene built by hand never wants this.
  ##   `loadScene` and `nimSceneAddRaw` stamp as they add instead; this is same rule
  ##   applied after fact.
  var handles: array[OBJECTS_MAX, int]
  let count = scene.handlesCreated(handles)
  for position in 0..<count:
    scene.borns[handles[position]] = bornReplaying(position, count, now)
  scene.markEdited()


## Keep constants above outside desktop-only guard below, exported.
##   They describe format rather than file handling.
##     Browser build gets them via `bridge.nimSceneMagic`/`nimSceneVersion`.
##     It holds no literals of own.
##   Derived value behind export cannot drift.
##     Literal in other language did, stamping version 1 on version-2 content.
##     It also refused every desktop file.

when not defined(js):
  # Import filesystem here, under guard excluding save and load.
  #   JS build then never warns about imports nothing on its path uses.
  #   `endians` joins them because byte order is property of file.
  import std/[endians, os, syncio]
  import ./saving

  proc writeLittle[T](file: File, value: T) =
    ## Write one multi-byte field in file's little-endian order.
    ##   Through staging array: `littleEndian32`/`64` write into destination.
    ##     Handing caller's variable would byte-swap live value on big-endian host.
    ##   Sized off `T`, so field can never be written at width its type lacks.
    var bytes: array[sizeof(T), byte]
    when sizeof(T) == 4: littleEndian32(addr bytes[0], unsafeAddr value)
    elif sizeof(T) == 8: littleEndian64(addr bytes[0], unsafeAddr value)
    else: {.error: "Scene fields are written as 4- or 8-byte little-endian values only.".}
    discard file.writeBuffer(addr bytes[0], sizeof(T))


  proc readLittle[T](file: File, value: var T): bool =
    ## Read one multi-byte little-endian field into host order.
    ##   Reports whether file held that many bytes, so caller can name truncation.
    var bytes: array[sizeof(T), byte]
    if file.readBuffer(addr bytes[0], sizeof(T)) != sizeof(T): return false
    when sizeof(T) == 4: littleEndian32(addr value, addr bytes[0])
    elif sizeof(T) == 8: littleEndian64(addr value, addr bytes[0])
    else: {.error: "Scene fields are read as 4- or 8-byte little-endian values only.".}
    true


  proc writeScene(file: File, scene: Scene) =
    ## Write every live object to `file`, in format documented above.
    discard file.writeChars(MAGIC_SCENE, 0, len(MAGIC_SCENE))
    file.write char(VERSION_SCENE)
    file.write char(ord(Basis.high) + 1)
    file.writeLittle uint32(scene.len)

    # Write in creation order, whole of what sequence means from version 3 on.
    var handles: array[OBJECTS_MAX, int]
    let count = scene.handlesCreated(handles)
    for position in 0..<count:
      let one = scene[handles[position]]
      file.write char(ord(one.ink))
      file.write char(ord(one.isVisible))
      let
        text = one.label.toText
        geometry = one.geometry
      file.write char(len(text))
      discard file.writeChars(text, 0, len(text))
      for b in Basis: file.writeLittle(geometry[b])
      file.writeLittle(one.radius)


  proc saveScene*(scene: Scene, path: string, language: Language): string =
    ## Write every live object to `path`, in format documented above; report outcome.
    ##   Save that fails says so, and leaves file that stood there; see `saving.saveWhole`.
    if len(path) == 0: return $wordingText(language, NoteSavePathEmpty)
    let is_saved = path.saveWhole(file): file.writeScene(scene)
    if is_saved: sceneSavedMessage(language, path, scene.len)
    else: fileUnwrittenMessage(language, path)


  proc readScene(
    scene: var Scene; file: File; path: string; language: Language; now: float
  ): string =
    ## Replace scene's contents with what `file` holds; report outcome for display.
    ##   Parses into scene of own and replaces caller's only on complete success.
    ##     So bad or foreign file leaves scene untouched rather than half-overwritten.
    ##   `now` is clock arrival is staggered from (see `bornReplaying`).
    ##     Default lands every object long in past, fully grown.
    ##   Reads every version down to `VERSION_SCENE_LEAST`; see format table.
    ##   Exceeds 60-line default: format is strict sequence of fixed-size fields.
    ##     Each field needs own guard against truncated or foreign file.
    var magic = newString(len(MAGIC_SCENE))
    if file.readChars(magic) != len(MAGIC_SCENE) or not isSceneMagic(magic):
      return fileForeignMessage(language, path)

    var version_byte: array[1, char]
    if file.readChars(version_byte) != 1 or not isSceneVersionReadable(uint8(version_byte[0])):
      return fileVersionMessage(language, path)
    let version = uint8(version_byte[0])

    let basis_count_here = ord(Basis.high) + 1
    var basis_count: array[1, char]
    if file.readChars(basis_count) != 1 or int(uint8(basis_count[0])) != basis_count_here:
      return fileBasisMessage(language, path, basis_count_here)

    var count: uint32
    if not file.readLittle(count):
      return fileCutMessage(language, path, 0, FilePart.Count)
    if int(count) > OBJECTS_MAX: return fileFullMessage(language, path, int(count), OBJECTS_MAX)

    var staging = initScene()
    for index in 0..<int(count):
      var ink_byte, visible_byte, length_byte: array[1, char]
      if file.readChars(ink_byte) != 1 or file.readChars(visible_byte) != 1 or
          file.readChars(length_byte) != 1:
        return fileCutMessage(language, path, index, FilePart.Object)

      let length = int(uint8(length_byte[0]))
      var label = newString(length)
      if length > 0 and file.readChars(label) != length:
        return fileCutMessage(language, path, index, FilePart.Label)

      var geometry: Multivector
      for b in Basis:
        var coefficient: float
        if not file.readLittle(coefficient):
          return fileCutMessage(language, path, index, FilePart.Geometry)
        geometry[b] = coefficient

      # Read radius only where file has one; earlier versions take it from upgrade.
      var radius = RADIUS_OBJECT_DEFAULT
      if isCarryingRadius(version) and not file.readLittle(radius):
        return fileCutMessage(language, path, index, FilePart.Radius)

      # Skip shines byte where file has one; nothing reads it since version 7.
      if isCarryingShine(version):
        var shine_byte: array[1, char]
        if file.readChars(shine_byte) != 1:
          return fileCutMessage(language, path, index, FilePart.Shine)

      # Read at file's version, then carry up to this build's.
      #   Every field below means what `VERSION_SCENE` says.
      let carried = objectUpgraded(
        ObjectSaved(
          ink_ordinal: int(uint8(ink_byte[0])),
          is_visible: uint8(visible_byte[0]) != 0,
          label: label,
          geometry: geometry,
          radius: radius,
        ),
        version,
      )
      if carried.isNone:
        return fileInkMessage(language, path, index)

      # Add in file order, so staging scene's ordinals come out as file's sequence.
      let handle = staging.addObject(
        carried.get.geometry,
        carried.get.label,
        Ink(carried.get.ink_ordinal),
        bornReplaying(index, int(count), now),
        radius = carried.get.radius,
      )
      staging.setVisible(handle, carried.get.is_visible)

    staging.continueInks()
    scene.restoreFrom staging
    fileLoadedMessage(language, path, int(count))


  proc loadScene*(scene: var Scene, path: string, language: Language, now = 0.0): string =
    ## Replace scene's contents with file at `path`; report outcome for display.
    ##   File that is refused, or cannot be read, leaves scene untouched; see `readScene`.
    if len(path) == 0: return $wordingText(language, NoteLoadPathEmpty)
    if not fileExists(path): return fileAbsentMessage(language, path)
    var file: File
    if not file.open(path, fmRead): return fileUnreadMessage(language, path)
    defer: file.close
    try: scene.readScene(file, path, language, now)
    except IOError: fileUnreadMessage(language, path)


const  #  Open each picker on its first operation.
  OPERATION_FIRST_UNARY* = Operation.Attitude
    ## Open one-operand picker on this until something else is applied.
    ##   One unary operation whose result is drawn somewhere new rather than on top of own
    ##   operand.
  OPERATION_FIRST_BINARY* = Operation.Wedge
    ## Open two-operand picker on this until something else is applied.
    ##   Join, what two objects picked in order most often mean.


func operationLast*(memory: OperationMemory, arity: Arity): Operation =
  ## Read operation picker of this arity should open on.
  if not memory.is_started:
    return if arity == Arity.One: OPERATION_FIRST_UNARY else: OPERATION_FIRST_BINARY
  if arity == Arity.One: memory.unary else: memory.binary


func remember*(memory: var OperationMemory, operation: Operation) =
  ## Note operation as one its arity should open on next.
  ##   Call from every path applying one, drag menu's `more…` handover included.
  ##     Otherwise picker forgets what was reached for by another route.
  if not memory.is_started:
    memory.unary = OPERATION_FIRST_UNARY
    memory.binary = OPERATION_FIRST_BINARY
    memory.is_started = true
  if LUT_ARITY_BY_OPERATION[operation] == Arity.One: memory.unary = operation
  else: memory.binary = operation
