## Replicate sounds of CLL chapter 3, section by section.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils, unittest]

import ../../src/tsicrepu


const  #  Hold lists of CLL as it prints them, apart from sounds declared in library.
  ALPHABET = "',.abcdefgijklmnoprstuvxyz"  ## Hold letters and symbols of 3.1, in its order.
  DIPHTHONGS_CLL = "ai ei oi au ia ie ii io iu ua ue ui uo uu iy uy"  ## Hold table of 3.4.


suite "Chapter 3":
  test "Section 3.1":
    let letters = toSeq(Sound).filterIt(it notin DIPHTHONGS).mapIt($it)
    check letters.allIt(it.len == 1)  # 3.1
    check letters.deduplicate.len == letters.len  # 3.1
    for letter in ALPHABET:
      check ($letter in letters) == (letter != ',')  # 3.1, 3.2
    check letters.len == ALPHABET.len - 1  # 3.1


  test "Section 3.4":
    check VOWELS.toSeq.mapIt($it) == @["a", "e", "i", "o", "u", "y"]  # 3.4
    check DIPHTHONGS.toSeq.mapIt($it) == DIPHTHONGS_CLL.split  # 3.4
    check DIPHTHONGS.card == 16  # 3.4
    for sound in DIPHTHONGS:
      check ($sound).allIt(it in "aeiouy")  # 3.4
      check 'i' in $sound or 'u' in $sound  # 3.4


  test "Section 3.6":
    check CONSONANTS.card == 17  # 3.6
    check Sound.Apostrophe notin CONSONANTS  # 3.6


  test "Sets part sounds, so each sound is in one alone":
    for sound in Sound:
      let homes = [
        sound == Sound.Pause, sound == Sound.Apostrophe, sound in VOWELS, sound in DIPHTHONGS,
        sound in CONSONANTS
      ]
      check homes.countIt(it) == 1  # 3.2, 3.4, 3.6
