## Define each sound of lojban, spelled as its letters.
##   Authority is `The Complete Lojban Language` (CLL), chapter 3.
##   Each letter has one sound, so sound is spelled one way only (3.1).
##
##   |--------------------|-------------------|------------------|-------|
##   | Set                | Sounds            | IPA              | CLL   |
##   |--------------------|-------------------|------------------|-------|
##   | `Pause`            | .                 | ʔ, or silence    | 3.2-3 |
##   | `Apostrophe`       | '                 | h                | 3.2-3 |
##   | `SOUNDS_VOWEL`     | `a e i o u y`     | `a ɛ i o u ə`    | 3.2   |
##   | `SOUNDS_DIPHTHONG` | ai ei oi au       | aj ɛj oj aw      | 3.4   |
##   |                    | ia ie ii io iu iy | ja jɛ ji jo ju jə| 3.4   |
##   |                    | ua ue ui uo uu uy | wa wɛ wi wo wu wə| 3.4   |
##   | `SOUNDS_CONSONANT` | b c d f g j k l m | b ʃ d f ɡ ʒ k l m| 3.2   |
##   |                    | n p r s t v x z   | n p r s t v x z  | 3.2   |
##   |--------------------|-------------------|------------------|-------|
##
##   IPA column gives preferred sound of 3.2 alone, since variants there serve whatever hears.
##   Diphthong is one sound here, though 3.2 gives IPA of single letters.
##     It is one syllable (3.4), and writer needs to know where syllable ends.
##     Cost: `a` then `i` in two syllables is two sounds, which `hearing.nim` cannot tell apart.
##       It hears one diphthong wherever nothing parts them, so `a,i` of name comes out as `ai`.
##   Comma is no sound: 3.2 gives it no IPA, so `leaves.nim` puts it between two syllables.
##   Syllabic `l`, `m`, `n` and `r` are variants of plain ones (3.4), so they get no sound here.
##     Word stays same however speaker says them, so text loses nothing parser reads.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof


type  #  Define sounds that text of lojban spells.
  Sound* {.pure.} = enum  ## Define each sound of lojban, whose string is its spelling.
    Pause = "."
    Apostrophe = "'"
    A = "a"
    E = "e"
    I = "i"
    O = "o"
    U = "u"
    Y = "y"
    Ai = "ai"
    Ei = "ei"
    Oi = "oi"
    Au = "au"
    Ia = "ia"
    Ie = "ie"
    Ii = "ii"
    Io = "io"
    Iu = "iu"
    Ua = "ua"
    Ue = "ue"
    Ui = "ui"
    Uo = "uo"
    Uu = "uu"
    Iy = "iy"
    Uy = "uy"
    B = "b"
    C = "c"
    D = "d"
    F = "f"
    G = "g"
    J = "j"
    K = "k"
    L = "l"
    M = "m"
    N = "n"
    P = "p"
    R = "r"
    S = "s"
    T = "t"
    V = "v"
    X = "x"
    Z = "z"

  Sounds* = set[Sound]  ## Define group of sounds that one rule treats alike.

const  #  Group sounds by part each plays in syllable; names stay apart from letter sets of parser.
  SOUNDS_VOWEL* = {Sound.A..Sound.Y}  ## List six vowels, each of one letter (3.4).
  SOUNDS_DIPHTHONG* = {Sound.Ai..Sound.Uy}  ## List sixteen diphthongs, as 3.4 orders them.
  SOUNDS_NUCLEUS* = SOUNDS_VOWEL + SOUNDS_DIPHTHONG
    ## List sounds that make syllable alone (3.9).
  SOUNDS_WEAK* = {Sound.Iy, Sound.Uy, Sound.Y}  ## List nuclei with `y`, which take no stress (3.9).
  SOUNDS_CONSONANT* = {Sound.B..Sound.Z}  ## List seventeen consonants (3.6).
