## Read symbols of phonetic alphabet (IPA) as sounds of lojban.
##   Authority is `The Complete Lojban Language` (CLL), 3.2, 3.3, 3.8 and 3.10.
##
##   |---------|---------------------------------------------------------|----------------|
##   | Role    | Symbols                                                 | CLL            |
##   |---------|---------------------------------------------------------|----------------|
##   | Plain   | each sound of letter that table of 3.2 lists, and more  | 3.2, 3.10      |
##   | Glide   | j ɪ as `i`, w ʊ as `u`                                  | 3.4, 3.8, 3.10 |
##   | Silent  | marks of length, of breath and of place, and no sound   | 3.2, 3.10      |
##   | Foreign | every other sound, as æ, which 3.10 names no lojban one |                |
##   |---------|---------------------------------------------------------|----------------|
##
##   Table of 3.2 describes some letters more widely than it lists symbols for them.
##     So `r` takes any other rhotic sound, and `l` any voiced lateral approximant.
##     `c` and `j` take each coronal sibilant that is not `s` or `z`.
##     Vowel takes its twin with other lips, since 3.2 asks for neither rounded nor unrounded.
##     Cost: ʌ is twin of ɔ, but speaker of English says it nearer `y` or `a`, so it is foreign.
##   ɪ and ʊ are buffer vowels that listener ignores (3.8), but glide of diphthong after vowel.
##     So `hearing.nim` tells which one it is by its neighbours.
##     ɨ and ʏ are buffer vowels too, but no glide, so they are foreign and get mark.
##   Apostrophe may be any unvoiced fricative that lojban does not use (3.3).
##     Here θ alone is one, since ç, χ, ħ and ɬ may be `x`, `c` or `s` said loosely.
##     Cost: speaker who says one of those for apostrophe gets mark.
##   3.2 permits ʂ for `c`, and 3.10 gives it to `s`; 3.2 is table of letters, so it holds here.
##     ʐ stands alike, for `j`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/strutils

import ./sounds


type  #  Define what symbols say, and chances over them.
  Role* {.pure.} = enum  ## Define what symbol is to lojban.
    Silent  ## Name symbol that is no sound of its own.
    Foreign  ## Name sound that lojban lacks.
    Glide  ## Name short `i` or `u`, which makes no syllable.
    Plain  ## Name sound of one letter.

  Foreign* {.pure.} = enum  ## Define kind of sound that lojban lacks.
    Consonant, Vowel

  Phone* = object  ## Define what one symbol says.
    case role*: Role
    of Silent: discard
    of Foreign: kind*: Foreign
    of Glide, Plain: sound*: Sound

  Shares* = object  ## Define chance of each reading over one stretch of audio.
    plain*, glide*: array[Sound, float32]
    foreign*: array[Foreign, float32]
      ## Hold chance of each kind of foreign sound.
      ##   Never `array[bool, …]`: JavaScript of Nim 2.4.4 takes boolean itself as index, so
      ##       chance becomes no number (`test_javascript.nim`).
    silent*: float32
    stress*: float32  ## Give chance of stress on vowel; says nothing where no vowel stands.

const  #  Give symbols of recogniser by what each is to lojban.
  SYMBOLS_PLAIN* = {
    Sound.Pause: "ʔ",
    Sound.Apostrophe: "h θ",
    Sound.A: "a ɑ ɒ ɶ",
    Sound.E: "ɛ e œ ø",
    Sound.I: "i y",
    Sound.O: "o ɔ ɤ",
    Sound.U: "u ɯ",
    Sound.Y: "ə ɘ ɵ",
    Sound.B: "b",
    Sound.C: "ʃ ʂ ɕ",
    Sound.D: "d",
    Sound.F: "f ɸ",
    Sound.G: "ɡ g",
    Sound.J: "ʒ ʐ ʑ",
    Sound.K: "k",
    Sound.L: "l ɭ ʎ ʟ",
    Sound.M: "m",
    Sound.N: "n ŋ",
    Sound.P: "p",
    Sound.R: "r ɹ ɾ ʀ ɻ ɽ ʁ ɺ",
    Sound.S: "s",
    Sound.T: "t",
    Sound.V: "v β",
    Sound.X: "x",
    Sound.Z: "z",
  }
    ## List symbols of each letter, first one as 3.2 prefers.
  SYMBOLS_GLIDE* = {Sound.I: "j ɪ", Sound.U: "w ʊ"}  ## List symbols of each glide.
  SYMBOLS_SILENT* = "<blk> <sos/eos> <unk> ▁ ʰ ʲ ʷ ʼ ː ˞ ˠ ˤ ̃ ̚ ̥ ̩ ̪ ̴ ̺"
    ## List symbols that are no sound: four of recogniser itself, then marks on sound before.
  SYMBOLS_VOWEL_FOREIGN* = "æ ɐ ʌ ɜ ɞ ɨ ʉ ʏ"
    ## List vowels that lojban lacks; each other foreign symbol is consonant.


func toPhone*(symbol: string): Phone =
  ## Convert one symbol to what it says; symbol of no list is foreign.
  if symbol in SYMBOLS_SILENT.splitWhitespace: return Phone(role: Role.Silent)
  for (sound, symbols) in SYMBOLS_GLIDE:
    if symbol in symbols.splitWhitespace: return Phone(role: Role.Glide, sound: sound)
  for (sound, symbols) in SYMBOLS_PLAIN:
    if symbol in symbols.splitWhitespace: return Phone(role: Role.Plain, sound: sound)
  let is_vowel = symbol in SYMBOLS_VOWEL_FOREIGN.splitWhitespace
  Phone(role: Role.Foreign, kind: if is_vowel: Foreign.Vowel else: Foreign.Consonant)


func add*(shares: var Shares, phone: Phone, share: float32) =
  ## Add chance of one symbol to what it says.
  case phone.role
  of Role.Silent: shares.silent += share
  of Role.Foreign: shares.foreign[phone.kind] += share
  of Role.Glide: shares.glide[phone.sound] += share
  of Role.Plain: shares.plain[phone.sound] += share

func share*(shares: Shares, sound: Sound): float32 = shares.plain[sound] + shares.glide[sound]
  ## Give chance of one sound, glide or not.


func best*(shares: Shares): Sound =
  ## Give likeliest sound of lojban.
  for sound in Sound:
    if shares.share(sound) > shares.share(result): result = sound
