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


  test "message of app that counts reads right at none, one and more":
    const language = Language.English
    check language.linkShown(0, 0.0, is_live = true) == "Nothing lost, up to date"
    check language.linkShown(1, 0.2, is_live = false) == "1 packet lost, catching up"
    check language.linkShown(2, 1.25, is_live = false) in
      ["2 packets lost, 1.2 s behind", "2 packets lost, 1.3 s behind"]
    check language.filmShown(1, 0) == "film 1, 0 pictures"
    check language.filmShown(1, 1) == "film 1, 1 picture"
    check language.filmShown(2, 2) == "film 2, 2 pictures"
    check language.mutedShown(1) == "The phone muted the microphone for 1 second."
    check language.mutedShown(2) == "The phone muted the microphone for 2 seconds."
    check language.othersShown(0) == "0 other devices heard"
    check language.othersShown(1) == "1 other device heard"
    check language.othersShown(2) == "2 other devices heard"
    check language.wornShown(0, 0, 0) == "0 packets, 0 breaks, longest silence 0.0 s"
    check language.wornShown(1, 1, 1000) == "1 packet, 1 break, longest silence 1.0 s"
    check language.wornShown(2, 2, 1500) == "2 packets, 2 breaks, longest silence 1.5 s"
    check language.versionShown(14, 10) == "App 14, with band program 10"
    check language.nightShown(59) == "0:00:59" and language.nightShown(14_400) == "4:00:00"
    for (minutes, expected) in [(1, "1 minute"), (2, "2 minutes"), (60, "1 hour"),
        (90, "90 minutes"), (120, "2 hours")]:
      check language.restShown(minutes) == expected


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
