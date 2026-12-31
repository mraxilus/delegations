## Turn object into bytes by its type alone, and bytes back into it.
##
##   |---------|-----------------------------------------------------------------------|
##   | Code    | Meaning                                                               |
##   |---------|-----------------------------------------------------------------------|
##   | wire    | form in which field stands on wire                                     |
##   | put     | field or whole object on end of message                                |
##   | take    | next field, or whole object, off message                               |
##   | toForm  | object as bytes                                                       |
##   | toThing | object of those bytes, or none where they are of no such object        |
##   |---------|-----------------------------------------------------------------------|
##
##   Type is its own form on wire: field of it has number of its place in type.
##     So one writer and one reader serve each type, and no table stands beside them.
##     Cost: field joins at end of its type alone, and none may leave.
##   Form is that of Protocol Buffers, so reader of other maker reads it by schema.
##   Field that holds nought is not written, and field that reader lacks is stepped over.
##   Page compiles this to JavaScript, and phone to C, so both read what other wrote.

{.experimental: "strictFuncs".}

import std/options

import ./wires


type
  Whole* = uint32 | uint64 | int | enum | bool  ## Define numbers that go seven bits to byte.
  Listed* = uint32 | float32  ## Define numbers that stand in list, which says its length.


func wire*[T](field: T): Wire =
  ## Get form in which field stands on wire.
  when T is Whole: Wire.Varint
  elif T is float32: Wire.Fixed32
  elif T is float: Wire.Fixed64
  else: Wire.Length



#[ Writer ]#

func put*(message: var seq[byte]; value: Whole) =
  ## Put number on end.
  for value in uint64(ord(value)).sevens: message.add value

func put*(message: var seq[byte]; value: float32) =
  ## Put number on end, lowest byte first.
  for shift in countup(0, 24, 8): message.add byte((cast[uint32](value) shr shift) and 0xFF)

func put*(message: var seq[byte]; value: float) =
  ## Put number on end, lowest byte first.
  for shift in countup(0, 56, 8): message.add byte((cast[uint64](value) shr shift) and 0xFF)


func putInner*(message: var seq[byte]; number: int; inner: openArray[byte]) =
  ## Put bytes on end as field of this number, with their length before them.
  message.put uint64(number shl 3 or ord(Wire.Length))
  message.put uint64(inner.len)
  message.add inner


func toForm*[T: object](thing: T): seq[byte]
  ## Write object as bytes.


func put[T: object](message: var seq[byte]; thing: T) =
  ## Put each field on end, under its number, but one that holds nought.
  var number = 0
  for field in thing.fields:
    inc number
    if field != default(typeof(field)):  # Loop over fields takes no `continue`.
      when field is string: message.putInner number, field.toOpenArrayByte(0, field.high)
      elif field is seq[byte]: message.putInner number, field
      elif field is seq:
        when typeof(field[0]) is object:
          for other in field: message.putInner number, other.toForm
        else:
          var inner: seq[byte]
          for value in field: inner.put value
          message.putInner number, inner
      elif field is object: message.putInner number, field.toForm
      else:
        message.put uint64(number shl 3 or ord(field.wire))
        message.put field


func toForm*[T: object](thing: T): seq[byte] = result.put thing



#[ Reader ]#

func takeFixed(cursor: var Cursor; bytes: openArray[byte]; count: int): uint64 =
  ## Take number of so many bytes, lowest first.
  for i in 0..<count: result = result or (uint64(cursor.take(bytes)) shl (8 * i))


func take*[T: Whole](cursor: var Cursor; bytes: openArray[byte]; value: var T) =
  ## Take number, or say that its type holds no such one.
  let number = cursor.takeNumber(bytes)
  const most = when T is int: uint64(int32.high) else: uint64(ord(T.high))
  if number > most: cursor.is_wrong = true else: value = T(number)

func take*(cursor: var Cursor; bytes: openArray[byte]; value: var float32) =
  ## Take number of four bytes.
  value = cast[float32](uint32(cursor.takeFixed(bytes, 4)))

func take*(cursor: var Cursor; bytes: openArray[byte]; value: var float) =
  ## Take number of eight bytes.
  value = cast[float](cursor.takeFixed(bytes, 8))

func take*(cursor: var Cursor; bytes: openArray[byte]; text: var string) =
  ## Take text as its bytes are.
  var inner = cursor.takeLength(bytes)
  text.setLen 0
  while inner.isOpen: text.add char(inner.take(bytes))

func take*(cursor: var Cursor; bytes: openArray[byte]; packet: var seq[byte]) =
  ## Take bytes as they are.
  let inner = cursor.takeLength(bytes)
  if not cursor.is_wrong: packet = @(bytes.toOpenArray(inner.at, inner.stop - 1))

func take*[T: Listed](cursor: var Cursor; bytes: openArray[byte]; list: var seq[T]) =
  ## Take list of numbers.
  var inner = cursor.takeLength(bytes)
  while inner.isOpen:
    var value: T
    inner.take bytes, value
    list.add value
  if inner.is_wrong: cursor.is_wrong = true


func takeAll*[T: object](cursor: var Cursor; bytes: openArray[byte]; thing: var T) =
  ## Take each field of object, up to end of bytes.
  while cursor.isOpen:
    let head = cursor.takeNumber(bytes)
    var
      number = 0'u64
      is_known = false
    for field in thing.fields:
      inc number
      if head shr 3 == number:
        is_known = true
        # Refuse known field in other form, since no writer writes it so.
        if head != (number shl 3 or uint64(ord(field.wire))): cursor.is_wrong = true
        else: cursor.take bytes, field
    if not is_known: cursor.skip(bytes, int(head and 7))


func take*[T: object](cursor: var Cursor; bytes: openArray[byte]; thing: var T) =
  ## Take one object, which says its length.
  var inner = cursor.takeLength(bytes)
  inner.takeAll bytes, thing
  if inner.is_wrong: cursor.is_wrong = true

func take*[T: object](cursor: var Cursor; bytes: openArray[byte]; list: var seq[T]) =
  ## Take one object, and put it on end of its kind.
  var thing: T
  cursor.take bytes, thing
  if not cursor.is_wrong: list.add thing


func toThing*[T: object](bytes: openArray[byte]; kind: typedesc[T]): Option[T] =
  ## Read object that `toForm` wrote, or none where bytes are of no such object.
  var
    cursor = bytes.initCursor
    thing: T
  cursor.takeAll bytes, thing
  if not cursor.is_wrong: result = some(thing)
