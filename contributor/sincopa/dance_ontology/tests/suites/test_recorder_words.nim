## Hold words of recorder to what they say: each count, each limb, and each name of file.

{.experimental: "strictFuncs".}

import std/[strutils, unittest]

import ../../capture/bands
import ../../recorder/[places, words]


func say(message: Message): string = LUT_WORDS_BY_MESSAGE[message][Language.English]
  ## Get words of message.


suite "Internal: Words of the recorder":
  test "message that counts reads right at none, one and more":
    check Language.English.lostShown(0) == "nothing lost"
    check Language.English.lostShown(1) == "1 packet lost"
    check Language.English.lostShown(2) == "2 packets lost"
    check Language.English.readingsShown(0) == "0 readings a second"
    check Language.English.readingsShown(1) == "1 reading a second"
    check Language.English.readingsShown(2) == "2 readings a second"
    check Language.English.behindShown(0.04) == "0.0 s behind"
    check Language.English.behindShown(12.25) in ["12.2 s behind", "12.3 s behind"]
    check Language.English.elapsedShown(59) == "0:59"
    check Language.English.elapsedShown(240) == "4:00"


  test "each limb is named by its dancer, its side and its place, and has light of its own":
    var names, lights: seq[string]
    for limb in Limb.LeadWristLeft..Limb.FollowAnkleRight:
      let name = LUT_MESSAGE_BY_LIMB[limb].say
      for (word, part) in [("Lead", "Lead"), ("Follow", "Follow"), ("left", "Left"),
          ("right", "Right"), ("wrist", "Wrist"), ("ankle", "Ankle")]:
        check (word in name) == (part in $limb)
      check name notin names and limb.light notin lights
      names.add name
      lights.add limb.light


  test "each choice stands for four limbs, left before right, and none of them twice":
    for wearing in Wearing:
      var limbs: set[Limb]
      for place in Place:
        let limb = LUT_LIMBS_BY_WEARING[wearing][place]
        check limb != Limb.None and limb notin limbs
        check ("Left" in $limb) == (ord(place) mod 2 == 0)
        limbs.incl limb


  test "name of file sorts by time, and holds nothing that system refuses":
    let name = Language.English.fileShown(2026, 1, 2, 3, 4, 5)
    check name == "dance 2026-01-02 03.04.05.bands"
    check name < Language.English.fileShown(2026, 1, 2, 13, 4, 5)
    for letter in ":/\\?*\"<>|": check letter notin name
