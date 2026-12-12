## Test that picture of frame says what frame is, at any size.
##
## Every view is built on this drawing, and most of them draw it small: as
## node on map, as header on matrix, as card in atlas.  What
## picture says has to survive being shrunk, because reader who cannot read it
## cannot read anything else on page.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strformat, strutils, unittest]

import ../../src/dance_ontology


func drawn(picture, tag: string): seq[string] =
  ## Collect each element of one kind that picture draws, whole.
  var at = picture.find(tag)
  while at >= 0:
    let shut = picture.find('>', at)
    doAssert shut > at, "Element should close; got `" & picture[at .. ^1] & "`."
    result.add picture[at..shut]
    at = picture.find(tag, shut)


func number(element, name: string): Option[float] =
  ## Read one attribute of drawn element as number, where element carries it.
  let
    key = " " & name & "=\""
    at = element.find(key)
  if at >= 0:
    let shut = element.find('"', at + key.len)
    doAssert shut >= 0, "Attribute should close its quote; got `" & element & "`."
    result = some(parseFloat(element[at+key.len..<shut]))

func inksFixed(picture: string): seq[string] =
  ## List each ink picture fixes itself: custom property with no fallback, then colour outside one.
  var
    at = 0
    outside = ""
  while at < picture.len:
    let opens = picture.find("var(--", at)
    if opens < 0:
      outside.add picture[at..^1]
      break
    outside.add picture[at..<opens]
    let
      shuts = picture.find(')', opens)
      property = (if shuts < 0: picture[opens..^1] else: picture[opens..shuts])
    if ",#" notin property.replace(" ", ""): result.add property
    at = (if shuts < 0: picture.len else: shuts + 1)
  var hash = outside.find('#')
  while hash >= 0:
    result.add outside[hash..min(hash + 6, outside.high)]
    hash = outside.find('#', hash + 1)



suite "Internal: The picture":
  test "the lead's hands are squares and the follow's are circles":
    # Which hand is whose was said only by captions over and under
    # picture, and those are first thing to go when it is drawn small --
    # they are gone from this drawing entirely.  Shape survives any size, so
    # picture says whose hand it is as vocabulary does: by
    # mark itself, not by word beside it.  Nothing else in drawing may
    # be rect or circle, which is why count is exact -- bodies are
    # arcs and chevrons are polylines.
    #   Owner read off each shape twice, as picture says it: lead stands below middle in deep
    #     shade, follow above it in plain.  Count alone held with shapes swapped, read
    #     2026-12-07.
    for target in FRAMES:
      let
        picture = renderFrame(target)
        squares = picture.drawn("<rect")
        circles = picture.drawn("<circle")
      check squares.len == 2 and circles.len == 2
      for square in squares:
        let y = square.number("y")
        check y.isSome and y.get > 0 and "-deep" in square
      for circle in circles:
        let y = circle.number("cy")
        check y.isSome and y.get < 0 and "-deep" notin circle


  test "a free hand fades and a held one does not":
    # Fill cannot say this any more, and should not: fill says *level*
    # hand is held at -- solid low, dotted high, hatched above -- and frame
    # knows no level, so every hand here is hollow outline that means none
    # was said.  Claiming level to mean "held" would be drawing something
    # model does not know.  Half strength says it instead, and connection
    # running out of hand says it again.
    for target in FRAMES:
      # Two hands to connection, one of lead's and one of follow's.
      check renderFrame(target).count("opacity=\"0.5\"") ==
          4 - 2 * target.countHolds


  test "every frame is drawn in the one space, whatever it holds":
    # Coordinate has to mean same place in every frame, because views
    # put frames side by side and read one against another.
    var spaces: seq[string] = @[]
    for target in FRAMES:
      let
        picture = renderFrame(target)
        start = picture.find("viewBox=\"")
      check start >= 0
      let space = picture[start..picture.find('"', start+9)]
      if space notin spaces:
        spaces.add space
    check spaces.len == 1


  test "a picture names the frame it draws, for a reader who cannot see it":
    for target in FRAMES:
      check renderFrame(target).contains("<title>" & target.describe & "</title>")


  test "turned back to front, the follow's hands change sides":
    # Picture's half of `siteCrossed`.  At half turn hand that was
    # across couple's midline is near one, and drawing that left
    # follow's hands where they were would contradict one place
    # hand-to-hand model reads rotation.  Follow's whole body turns now,
    # and their hands ride round on it.
    for target in FRAMES:
      if target.countHolds == 0:
        continue
      let facing = renderFrame(target, 0'ht)
      check renderFrame(target, 2'ht) == facing
      check renderFrame(target, -2'ht) == facing
      check renderFrame(target, 1'ht) != facing
      # Half turn each way lands follow in same place, so two pictures
      # agree wherever nothing crosses.  Frame holding both hands and
      # saying nothing about over and under is one case they cannot:
      # turning makes its two connections cross, and which of them ends
      # up over is exactly what direction of that turn leaves behind.
      let is_undecided = target.countHolds == 2 and target.over.isNone
      check (renderFrame(target, 1'ht) != renderFrame(target, -1'ht)) == is_undecided


  test "a connection is drawn in its two hands' own colours":
    # So line itself says which named hands are joined -- `Left to right`
    # runs blue into orange along its whole length -- instead of leaving it to
    # two marks that vanish at node size.  Deep half is lead's, which
    # is what still says whose end is whose when both hands share hue, as
    # they do in `Left to left`.
    for target in FRAMES:
      var inks: seq[string] = @[]
      for piece in renderFrame(target).split("<path "):
        # Connection is one thing drawn at connection's own width;
        # rims that make up body are thinner.
        if not piece.contains("stroke-width=\"3.4\""):
          continue
        let at = piece.find("stroke=\"") + 8
        inks.add piece[at..<piece.find('"', at)]
      # Two halves to every connection, and no half of any other colour.
      check inks.len == 2 * target.countHolds
      check inks.countIt(it.contains("-deep")) == target.countHolds
      for side in Side:
        if target.hold[side].isNone:
          continue
        let
          near = if side == Side.Left: "--left-deep" else: "--right-deep"
          far = if target.hold[side].get == Site.LeftHand: "--left,"
                else: "--right,"
        check inks.anyIt(it.contains(near))
        check inks.anyIt(it.contains(far))


  test "both dancers say which way they face, in every picture":
    # This used to be mark that appeared only when follow had turned, on
    # reasoning that mark on every picture is furniture.  There are
    # bodies in picture now, and body always faces somewhere -- so
    # chevron is not furniture, it is one part of dancer that carries
    # their orientation, and what varies is where it points rather than
    # whether it is there.  Both dancers get one, always.
    for target in FRAMES:
      for twist in -3'ht..3'ht:
        check renderFrame(target, twist).count("<polyline") == 2
      # And turning shows, in every frame -- including `free`, which
      # old drawing could not tell apart from itself turned.
      check renderFrame(target, 1'ht) != renderFrame(target, 0'ht)


  test "the pictures fix no colour of their own":
    # Explorer and Reference theme every picture, light and dark, so every ink is
    # custom property with fallback and no ink is written down on its own.
    for target in FRAMES:
      let picture = renderFrame(target)
      checkpoint &"Inks fixed in `{target.key}`: `{picture.inksFixed}`."
      check picture.inksFixed.len == 0
      check picture.count('#') == picture.count("var(--")
      check picture.count('#') > 0


  test "a colour written bare, or a property with no fallback, is an ink fixed":
    # Count of `#` against count of `var(--` passes one of each side by side, which this reads.
    check "fill=\"#123456\" stroke=\"var(--x)\"".inksFixed == @["var(--x)", "#123456"]
    check "fill=\"var(--x, #123456)\" stroke=\"var(--y,#abcdef)\"".inksFixed.len == 0
