## Bind part of LibTorch that teaches: arrays of numbers that remember how each was made.
##   So library gives slope of loss by each weight, and nothing here derives one.
##   Library is external concern (Article II.8), which driver of project unpacks.
##     Rejected: slopes by hand in Nim, whose products would lack threads and tuned kernels.
##     Cost: module builds by `nim cpp` alone, so nothing that listens imports it.
##   `Tensor` holds one reference that library counts, and its hooks keep that count.
##   Library raises C++ exception where shapes disagree, which ends program with its message.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

from std/hashes import hash
from std/os import parentDir


const HEADER = "tensors.hpp"  ## Name header that each declaration below imports through.

# Name hash of header in command of compiler, so changed header builds each file of C++ again.
#   Trap: `nim cpp` reads that command and its own files, and never header that they include.
#   No suite reaches it, since each program that takes this module needs library.
{.passC: "-std=c++20 -DHASH_TENSORS=" & $staticRead(HEADER).hash & " -I" &
  currentSourcePath.parentDir.}

type  #  Define arrays of library, and what crosses to it.
  Element* {.pure.} = enum  ## Define kinds of number that networks hold, by their codes in library.
    Integer = 4  ## Name whole number of 64 bits.
    Real = 6  ## Name floating number of 32 bits.
    Truth = 11

  Tensor* = object  ## Define array of any count of dimensions, or of nothing.
    raw: pointer

  Lent*[T] = object  ## Define list that library reads while one call lasts.
    first: pointer
    count: int


proc release(raw: pointer) {.header: HEADER, importcpp: "give(#)".}
  ## Give back one reference.

proc retain(raw: pointer) {.header: HEADER, importcpp: "take(#)".}
  ## Take one more reference.


proc `=destroy`*(a: Tensor) =
  ## Give back reference, where one is held.
  if a.raw != nil: a.raw.release


proc `=wasMoved`*(a: var Tensor) = a.raw = nil
  ## Forget reference that moved.


proc `=copy`*(target: var Tensor, a: Tensor) =
  ## Take one more reference to same numbers, and copy none of them.
  if target.raw == a.raw: return
  `=destroy`(target)
  target.raw = a.raw
  if a.raw != nil: a.raw.retain


proc `=dup`*(a: Tensor): Tensor =
  ## Take one more reference to same numbers.
  result.raw = a.raw
  if a.raw != nil: a.raw.retain


func lend*[T: int | Tensor](list: openArray[T]): Lent[T] =
  ## Lend list to library for one call.
  if list.len > 0: result = Lent[T](first: addr list[0], count: list.len)



#[ Making and Reading ]#

func copied(first: pointer, shape: Lent[int], element: Element): Tensor
  {.header: HEADER, importcpp: "hold(at::from_blob(#, list(#), (at::ScalarType)#).clone())".}
  ## Copy numbers at place into array of shape.


func toTensor*[T: int | float32](numbers: openArray[T], shape: openArray[int]): Tensor =
  ## Copy numbers into array of shape, or into single number where shape is empty.
  let element = when T is int: Element.Integer else: Element.Real
  doAssert numbers.len > 0, "Array should hold numbers; got none."
  copied(addr numbers[0], shape.lend, element)


func zeros*(shape: Lent[int]): Tensor
  {.header: HEADER, importcpp: "hold(at::zeros(list(#), at::kFloat))".}
  ## Make array of zeros.


func isEmpty*(a: Tensor): bool = a.raw == nil
  ## Say whether array is of nothing.

func isReal*(a: Tensor): bool {.header: HEADER, importcpp: "lend(#).is_floating_point()".}
  ## Say whether numbers are floating.

func dimensions*(a: Tensor): int {.header: HEADER, importcpp: "lend(#).dim()".}
  ## Count dimensions.

func len*(a: Tensor): int {.header: HEADER, importcpp: "lend(#).numel()".}
  ## Count numbers.

func size*(a: Tensor, dimension: int): int {.header: HEADER, importcpp: "lend(#).size(#)".}
  ## Give length along dimension, counted from last one where negative.


func shape*(a: Tensor): seq[int] =
  ## Give length along each dimension.
  for dimension in 0..<a.dimensions: result.add a.size(dimension)


func whole(a: Tensor, place: int): int
  {.header: HEADER, importcpp: "lend(#).reshape(-1)[#].item<int64_t>()".}
  ## Read one whole number.


func toWholes*(a: Tensor): seq[int] =
  ## Read each whole number, or truth value as 0 or 1.
  for place in 0..<a.len: result.add a.whole(place)


func place*(a: Tensor): ptr UncheckedArray[float32]
  {.header: HEADER, importcpp: "(float*)lend(#).data_ptr()".}
  ## Give place of floating numbers, which stand in one run, as those of weight and slope do.

template toOpenArray*(a: Tensor): openArray[float32] =
  ## Give floating numbers of weight or slope as list, with no copy.
  a.place.toOpenArray(0, a.len - 1)

func to*(a: Tensor, element: Element): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).to((at::ScalarType)#))".}
  ## Convert each number to other kind.



#[ Operations on Each Number ]#

func `-`*(a: Tensor): Tensor {.header: HEADER, importcpp: "hold(-lend(#))".}
  ## Turn sign.

func magnitude*(a: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#).abs())".}
  ## Drop sign.

func exponential*(a: Tensor): Tensor
  {.header: HEADER, importcpp: "hold(Exponential::apply(lend(#)))".}
  ## Raise e to number, with slope 0 where power overflows.
  ##   Network throws such power away, while slope that library gives is then no number.

func logarithm*(a: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#).log())".}
  ## Take natural logarithm.

func sigmoid*(a: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#).sigmoid())".}
  ## Bring number to between 0 and 1.

func tangentHyperbolic*(a: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#).tanh())".}
  ## Bring number to between -1 and 1.

func atLeast*(a: Tensor, bound: float): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).clamp_min(#))".}
  ## Raise number to bound where it is below.

func `*`*(a: Tensor, scale: float): Tensor {.header: HEADER, importcpp: "hold(lend(#) * #)".}
  ## Multiply each number by same one.

func `+`*(a, b: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#) + lend(#))".}
  ## Add numbers; shapes broadcast here, and in each operation on two arrays.

func `-`*(a, b: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#) - lend(#))".}
  ## Take number of `b` from that of `a`.

func `*`*(a, b: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#) * lend(#))".}
  ## Multiply numbers.

func `/`*(a, b: Tensor): Tensor
  {.header: HEADER, importcpp: "hold(tensors::divide(lend(#), lend(#)))".}
  ## Divide numbers, and round toward zero where they are whole, as ONNX does.

func `^`*(a, b: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#).pow(lend(#)))".}
  ## Raise number to power.

func greater*(a, b: Tensor): Tensor
  {.header: HEADER, importcpp: "hold(at::maximum(lend(#), lend(#)))".}
  ## Keep greater number.

func isEqual*(a, b: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#).eq(lend(#)))".}
  ## Say where numbers are equal.

func isAtLeast*(a, b: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#).ge(lend(#)))".}
  ## Say where number of `a` reaches that of `b`.

func choose*(truths, a, b: Tensor): Tensor
  {.header: HEADER, importcpp: "hold(at::where(lend(#), lend(#), lend(#)))".}
  ## Take number of `a` where truth holds, and that of `b` elsewhere.



#[ Operations along Dimensions ]#

func wrap*(a: Tensor, length: int): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).remainder(#))".}
  ## Count negative place from end of dimension of length.

func multiplyMatrix*(a, b: Tensor): Tensor
  {.header: HEADER, importcpp: "hold(at::matmul(lend(#), lend(#)))".}
  ## Multiply matrices over last two dimensions.

func convolve*(a, kernel, bias: Tensor; strides, spread: Lent[int]; groups: int): Tensor {.
    header: HEADER,
    importcpp: "hold(tensors::convolve(lend(#), lend(#), lend(#), list(#), list(#), #))".}
  ## Slide kernel over last dimensions, one or two of them; bias may be empty.

func softmax*(a: Tensor, dimension: int): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).softmax(#))".}
  ## Turn scores into chances along dimension.

func softmaxLogarithm*(a: Tensor, dimension: int): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).log_softmax(#))".}
  ## Turn scores into logarithm of chances along dimension.

func sum*(a: Tensor, dimensions: Lent[int], should_keep: bool): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).sum(list(#), #))".}
  ## Add numbers along dimensions, each of which stays with length 1 where asked.

func mean*(a: Tensor, dimensions: Lent[int], should_keep: bool): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).mean(list(#), #))".}
  ## Average numbers along dimensions, which stay as `sum` says.

func greatest*(a: Tensor, dimensions: Lent[int], should_keep: bool): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).amax(list(#), #))".}
  ## Give greatest number along dimensions, which stay as `sum` says.



#[ Order and Shape ]#

func reshape*(a: Tensor, shape: Lent[int]): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).reshape(list(#)))".}
  ## Lay same numbers in other shape, where one length may be -1, i.e. what is left.

func permute*(a: Tensor, order: Lent[int]): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).permute(list(#)))".}
  ## Put dimensions in other order.

func expand*(a: Tensor, shape: Lent[int]): Tensor
  {.header: HEADER, importcpp: "hold(at::broadcast_tensors({lend(#), at::empty(list(#))})[0])".}
  ## Repeat numbers along each dimension of length 1, on either side, with no copy.

func repeat*(a: Tensor, times: Lent[int]): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).repeat(list(#)))".}
  ## Copy numbers so many times along each dimension.

func pad*(a: Tensor, sides: Lent[int]): Tensor
  {.header: HEADER, importcpp: "hold(at::constant_pad_nd(lend(#), list(#)))".}
  ## Add zeros before and after each dimension, last dimension first.

func unsqueeze*(a: Tensor, dimension: int): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).unsqueeze(#))".}
  ## Add dimension of length 1.

func squeeze*(a: Tensor, dimension: int): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).squeeze(#))".}
  ## Drop dimension of length 1.

func select*(a: Tensor; dimension, place: int): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).select(#, #))".}
  ## Take one place along dimension, which then goes.

func narrow*(a: Tensor; dimension, start, length: int): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).narrow(#, #, #))".}
  ## Take run of places along dimension.

func selectEach*(a: Tensor, dimension: int, places: Tensor): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).index_select(#, lend(#)))".}
  ## Take each listed place along dimension.

func gather*(a: Tensor, dimension: int, places: Tensor): Tensor
  {.header: HEADER, importcpp: "hold(lend(#).gather(#, lend(#)))".}
  ## Take number at place that each element of `places` names along dimension.

func join*(tensors: Lent[Tensor], dimension: int): Tensor
  {.header: HEADER, importcpp: "hold(tensors::join(#, #))".}
  ## Lay arrays one after other along dimension.



#[ Losses and Slopes ]#

func lossAlignment*(scores, sounds: Tensor; steps, counts: Lent[int]): Tensor
  {.header: HEADER, importcpp: "hold(tensors::align(lend(#), lend(#), list(#), list(#)))".}
  ## Give minus logarithm of chance that scores say sounds in their order, over each alignment.
  ##   It is loss of connectionist temporal classification, whose silent class is first.
  ##   Scores are logarithms of chances, by step, then speech, then class.
  ##   Sounds of all speeches stand in one run, of which `counts` gives length of each.

proc learn*(a: Tensor) {.header: HEADER, importcpp: "lend(#).requires_grad_(true)", sideEffect.}
  ## Keep slope of each later loss by these numbers.

proc trace*(loss: Tensor) {.header: HEADER, importcpp: "lend(#).backward()", sideEffect.}
  ## Add slope of loss to that kept for each array that learns.

func slope*(a: Tensor): Tensor {.header: HEADER, importcpp: "hold(lend(#).grad())".}
  ## Give slope kept so far; empty where no loss reached array.

proc forget*(a: Tensor) {.header: HEADER, importcpp: "lend(#).mutable_grad().reset()", sideEffect.}
  ## Drop slope kept.

proc trackSlopes*(is_on: bool)
  {.header: HEADER, importcpp: "at::GradMode::set_enabled(#)", sideEffect.}
  ## Say whether library remembers how arrays are made, which costs memory of each step.

proc setThreads*(count: cint) {.header: HEADER, importcpp: "at::set_num_threads(#)", sideEffect.}
  ## Fix threads that one operation takes.

func number*(a: Tensor): float {.header: HEADER, importcpp: "lend(#).item<double>()".}
  ## Read single number, as loss is.
