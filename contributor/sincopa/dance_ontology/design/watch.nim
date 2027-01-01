## Watch stills that C cards show, which Architect left standing: report each move, judge none.
##
##   Architect approved C01 to C07 at first look, unconfirmed.
##     Architect asked that they stay as they stand (issue 611).
##     Every law of simulation holds their moments as it holds every other, with no exception.
##     Watch says only where one has moved.
##   Snapshot is every capsule end of still each watched card shows, as page shows it
##       (`design/twins.stillsShown`).
##     Each end is written to tenth of millimetre.
##     Twin card shows still it names, mirrored.
##       So which still that is comes from recording, never from here.
##     Cost: still two watched cards show is written twice, as itself and mirrored.  Accepted
##         -- card that comes to show other still then moves, and watch says so.
##   Card whose still holds no pose is written with no capsule, so verb records that too.
##   Snapshot is written by `tools/build.nim watched`, by hand.
##     It is written in pull request that moves those stills.
##     So its diff shows each end before and after.
##     Never run to quiet watch.
##     Cost: one more snapshot written by hand.
##       Accepted -- writing it again is whole answer to move.
##       So watch never blocks fix, and no move goes unseen.

{.experimental: "strictFuncs".}

import std/[json, os, strutils]

import ./twins


const  #  List cards watched, where their snapshot is kept, and how far each may move.
  WATCHED* = ["C01", "C02", "C03", "C04", "C05", "C06", "C07"]
    ## List cards watched: those Architect left standing (issue 611).
  PATH_WATCHED* = currentSourcePath().parentDir / "snapshots_watched.json"
    ## Name file where snapshot is kept, beside recording it is written from.
  MOVE_WATCHED* = 0.001
    ## Bound metres capsule end of watched still may move and pass unreported (issue 611).


proc toSnapshotsWatched*(recording: JsonNode): string =
  ## Write snapshot of still each watched card shows, from rig recording, as page shows it.
  ##   Each card goes by name, one capsule to line,
  ##       as `[who, arm, mark, a x, a y, a z, z x, z y, z z]`.
  ##   Card whose still holds no pose is written with no capsule.
  let shown = stillsShown(recording)
  var cards: seq[string]
  for card in WATCHED:
    var capsules: seq[string]
    for still in shown:
      if still["key"].getStr != card or not still.hasKey("points"): continue
      let points = still["points"][0]
      for i, tag in still["tag"].getElems:
        var figures: seq[string]
        for figure in tag: figures.add $figure.getInt
        for k in 0..5: figures.add $points[6*i+k].getFloat
        capsules.add "    [" & figures.join(", ") & "]"
    cards.add "  \"" & card & "\": [" &
        (if capsules.len == 0: "]" else: "\n" & capsules.join(",\n") & "\n  ]")
  "{\n" & cards.join(",\n") & "\n}\n"
