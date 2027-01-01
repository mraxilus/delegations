## Keep what page of Chromium 159 on Linux left after each act on its two fields, 2027-01-01.
##   Page holds 600 by 400 pixels, which `suite_fields.nim` lays out alike:
##     `f` and `g` are `<input>`, 200 by 28 pixels each, with padding of 8 on either side and no
##         border, in Noto Sans of 16 pixels. They stand 20 pixels from left, 20 and 80 from top.
##     Clipboard holds `zz` as run opens, and `pp` was marked last.
##   Acts are random, with Playwright as hand.
##     Each line gives act, and then state after it.
##       First comes field that has keyboard, then where its marks began and where its caret stands,
##           in letters of 16 bits.
##       Then comes how far text of each field slid, and which fields told of `change`.
##     Text of field follows on line of its own where act changed it.
##   Press comes later than 0.5 seconds after one before it, so no two of them pair.
##     `press` gives place and count of presses there. `drag` marks by letters, `words` by words,
##         and `extend` presses with Shift.
##     `write`, `focus`, `select` and `blur` are acts of script.
##   Letter outside ASCII comes as input method gives it, and page begins step of undo after it.
##   Left out: run in which page and fields part, which `PROVENANCE.md` names one by one; each was
##       one of 4, out of 400.

{.experimental: "strictFuncs".}


#!fix off
const ACTS_FIELDS* = """
#
drag 94 34 67 | f 10,5 0 0 -
key Control+Delete | f 5,5 0 0 -
  f "Point and c"
key Control+Backspace | f 0,0 0 0 -
  f " and c"
key ArrowRight | f 1,1 0 0 -
press 76 34 1 | f 6,6 0 0 -
key Shift+Backspace | f 5,5 0 0 -
  f " and "
type .5 | f 7,7 0 0 -
  f " and .5"
key Control+Shift+ArrowRight | f 7,7 0 0 -
middle 211 94 211 | g 29,29 0 37 f
  g "The quick brown fox, jum a, bped over 3.14 lazy dogs"
key Control+z | g 24,24 0 37 -
  g "The quick brown fox, jumped over 3.14 lazy dogs"
key Backspace | g 23,23 0 37 -
  g "The quick brown fox, juped over 3.14 lazy dogs"
right 169 34 | f 7,7 0 0 g
press 84 94 1 | g 7,7 0 0 -
key Control+v | g 9,9 0 0 -
  g "The quizzck brown fox, juped over 3.14 lazy dogs"
key Shift+ArrowDown | g 9,48 0 181 -
key Control+z | g 7,7 0 166 -
  g "The quick brown fox, juped over 3.14 lazy dogs"
type b | g 8,8 0 65 -
  g "The quibck brown fox, juped over 3.14 lazy dogs"
focus g | g 8,8 0 65 -
key End | g 47,47 0 175 -
key Control+Home | g 0,0 0 0 -
key Shift+ArrowLeft | g 0,0 0 0 -
#
select f | f 0,16 0 0 -
focus f | f 0,16 0 0 -
right 82 34 | f 0,16 0 0 -
type é | f 1,1 0 0 -
  f "é"
key ArrowUp | f 0,0 0 0 -
type é | f 1,1 0 0 -
  f "éé"
key Control+End | f 2,2 0 0 -
key Control+v | f 4,4 0 0 -
  f "éézz"
key Control+y | f 4,4 0 0 -
key Control+x | f 4,4 0 0 -
key Control+Shift+ArrowRight | f 4,4 0 0 -
words 92 94 93 | g 4,9 0 0 f
press 79 34 1 | f 4,4 0 0 -
key Shift+Home | f 4,0 0 0 -
type .5 | f 2,2 0 0 -
  f ".5"
press 67 34 1 | f 2,2 0 0 -
key Control+z | f 4,0 0 0 -
  f "éézz"
write g new | f 4,0 0 0 -
  g "new"
key Control+Shift+ArrowDown | f 4,4 0 0 -
key Shift+ArrowRight | f 4,4 0 0 -
write g new | f 4,4 0 0 -
key Control+x | f 4,4 0 0 -
#
drag 118 34 50 | f 13,3 0 0 -
press 190 34 2 | f 15,16 0 0 -
press 165 94 1 | g 17,17 0 0 -
key Insert | g 17,17 0 0 -
key Shift+Insert | g 19,19 0 0 -
  g "The quick brown fzzox, jumped over 3.14 lazy dogs"
key ArrowDown | g 49,49 0 196 -
key Control+c | g 49,49 0 196 -
type word | g 53,53 0 234 -
  g "The quick brown fzzox, jumped over 3.14 lazy dogsword"
extend 55 94 | g 53,33 0 234 -
key Control+Backspace | g 33,33 0 80 -
  g "The quick brown fzzox, jumped ove"
press 173 94 1 | g 28,28 0 80 -
type a | g 29,29 0 80 -
  g "The quick brown fzzox, jumpead ove"
blur | - - 0 0 g
words 112 34 63 | f 14,0 0 0 -
type 3 | f 1,1 0 0 -
  f "3 c"
press 93 94 1 | g 8,8 0 0 f
key Control+ArrowRight | g 9,9 0 0 -
key ArrowLeft | g 8,8 0 0 -
key Shift+Delete | g 8,8 0 0 -
key Insert | g 8,8 0 0 -
#
press 171 94 1 | g 18,18 0 0 -
key Control+y | g 18,18 0 0 -
key Control+Shift+a | g 18,18 0 0 -
words 60 34 160 | f 0,16 0 0 -
press 110 34 1 | f 12,12 0 0 -
key Control+End | f 16,16 0 0 -
key Control+a | f 0,16 0 0 -
key Control+Shift+ArrowLeft | f 0,15 0 0 -
press 137 34 2 | f 15,16 0 0 -
middle 194 34 194 | f 17,17 0 0 -
  f "Point a, b and cc"
key Enter | f 17,17 0 0 f
focus g | g 18,18 0 0 -
key Control+y | g 18,18 0 0 -
key Control+Shift+Delete | g 18,18 0 0 -
key Control+z | f 16,16 0 0 -
  f "Point a, b and c"
key Control+Delete | f 16,16 0 0 -
type word | f 20,20 0 0 -
  f "Point a, b and cword"
key Home | f 0,0 0 0 -
key Control+Shift+End | f 0,20 0 0 -
press 220 94 1 | - - 0 0 f
#
middle 142 34 142 | f 18,18 0 0 -
  f "Point a, b and cpp"
key Control+ArrowLeft | f 15,15 0 0 -
press 183 34 1 | f 18,18 0 0 -
press 194 34 1 | f 18,18 0 0 -
key Control+z | f 16,16 0 0 -
  f "Point a, b and c"
press 168 34 2 | f 15,16 0 0 -
key Tab | g 0,47 0 0 -
type _ | g 1,1 0 0 -
  g "_"
key Control+c | g 1,1 0 0 -
key ArrowUp | g 0,0 0 0 -
key ArrowRight | g 1,1 0 0 -
key Control+Shift+Backspace | g 0,0 0 0 -
  g ""
drag 109 94 151 | g 0,0 0 0 -
type ß | g 1,1 0 0 -
  g "ß"
press 199 94 1 | g 1,1 0 0 -
key Delete | g 1,1 0 0 -
key Shift+ArrowDown | g 1,1 0 0 -
key Shift+End | g 1,1 0 0 -
press 131 34 1 | f 14,14 0 0 g
key Shift+Home | f 14,0 0 0 -
type "ậ b" | f 5,5 0 0 -
  f "ậ b c"
#
right 217 34 | f 16,16 0 0 -
type a | f 17,17 0 0 -
  f "Point a, b and ca"
key Control+Insert | f 17,17 0 0 -
press 139 94 2 | g 10,15 0 0 f
key Control+Shift+End | g 10,47 0 181 -
press 103 34 1 | f 11,11 0 0 -
key Delete | f 11,11 0 0 -
  f "Point a, b nd ca"
right 129 94 | g 13,13 0 0 f
type b | g 14,14 0 0 -
  g "The quick brobwn fox, jumped over 3.14 lazy dogs"
press 135 34 1 | f 15,15 0 0 g
key Control+Shift+v | f 17,17 0 0 -
  f "Point a, b nd czza"
key ArrowUp | f 0,0 0 0 -
key Control+ArrowUp | f 0,0 0 0 -
key Home | f 0,0 0 0 -
press 185 34 1 | f 18,18 0 0 -
key ArrowLeft | f 17,17 0 0 -
key Shift+ArrowUp | f 17,0 0 0 -
key Delete | f 0,0 0 0 -
  f "a"
key Control+c | f 0,0 0 0 -
type "the end" | f 7,7 0 0 -
  f "the enda"
type "ậ b" | f 12,12 0 0 -
  f "the endậ ba"
#
press 125 34 1 | f 13,13 0 0 -
press 189 94 2 | g 21,27 0 0 -
press 179 34 2 | f 15,16 0 0 -
key Control+Shift+z | f 15,16 0 0 -
key Control+Delete | f 15,15 0 0 -
  f "Point a, b and "
key Control+Shift+Delete | f 15,15 0 0 -
key Control+Backspace | f 11,11 0 0 -
  f "Point a, b "
press 76 34 1 | f 7,7 0 0 -
key ArrowLeft | f 6,6 0 0 -
key Delete | f 6,6 0 0 -
  f "Point , b "
type "the end" | f 13,13 0 0 -
  f "Point the end, b "
press 167 94 3 | g 0,47 0 0 f
key Shift+ArrowDown | g 0,47 0 0 -
key Shift+ArrowRight | g 0,47 0 0 -
key Shift+Tab | f 0,17 0 0 -
key Control+a | f 0,17 0 0 -
type "the end" | f 7,7 0 0 -
  f "the end"
extend 136 34 | f 7,7 0 0 -
press 169 34 2 | f 4,7 0 0 -
middle 15 34 15 | - - 0 0 f
drag 139 34 63 | f 7,5 0 0 -
#
press 104 34 2 | f 11,14 0 0 -
key Tab | g 0,47 0 0 -
key Control+Shift+Home | g 0,0 0 0 -
type .5 | g 2,2 0 0 -
  g ".5The quick brown fox, jumped over 3.14 lazy dogs"
key Control+z | g 0,0 0 0 -
  g "The quick brown fox, jumped over 3.14 lazy dogs"
key Control+Backspace | g 0,0 0 0 -
key End | g 47,47 0 181 -
type 3 | g 48,48 0 190 -
  g "The quick brown fox, jumped over 3.14 lazy dogs3"
type ǘ | g 50,50 0 200 -
  g "The quick brown fox, jumped over 3.14 lazy dogs3ǘ"
key Control+ArrowRight | g 50,50 0 200 -
extend 112 94 | g 50,36 0 200 -
key Control+Shift+v | g 38,38 0 113 -
  g "The quick brown fox, jumped over 3.1zz"
key Control+Shift+ArrowRight | g 38,38 0 113 -
press 114 34 1 | f 12,12 0 0 g
key Control+Shift+ArrowLeft | f 12,11 0 0 -
key Shift+ArrowLeft | f 12,10 0 0 -
middle 63 34 63 | f 6,6 0 0 -
  f "Poin at a, b and c"
words 178 94 184 | g 19,21 0 0 f
press 79 34 2 | f 7,8 0 0 -
key Enter | f 7,8 0 0 -
key End | f 18,18 0 0 -
press 153 34 2 | f 17,18 0 0 -
#
press 46 94 2 | g 0,3 0 0 -
key Backspace | g 0,0 0 0 -
  g " quick brown fox, jumped over 3.14 lazy dogs"
key Enter | g 0,0 0 0 g
key Control+Shift+ArrowLeft | g 0,0 0 0 -
key Shift+ArrowRight | g 0,1 0 0 -
key Shift+Insert | g 2,2 0 0 -
  g "zzquick brown fox, jumped over 3.14 lazy dogs"
press 26 34 1 | f 0,0 0 0 g
right 34 34 | f 1,1 0 0 -
write f new | f 3,3 0 0 -
  f "new"
key Shift+End | f 3,3 0 0 -
press 99 94 2 | g 8,13 0 0 -
type é | g 10,10 0 0 -
  g "zzquick é fox, jumped over 3.14 lazy dogs"
key Shift+End | g 10,42 0 125 -
key Backspace | g 10,10 0 0 -
  g "zzquick é"
extend 49 94 | g 10,3 0 0 -
key Control+Home | g 0,0 0 0 -
key Control+ArrowLeft | g 0,0 0 0 -
press 163 34 1 | f 3,3 0 0 g
key Backspace | f 2,2 0 0 -
  f "ne"
key ArrowDown | f 2,2 0 0 -
write f new | f 3,3 0 0 -
  f "new"
key ArrowRight | f 3,3 0 0 -
#
press 152 94 1 | g 15,15 0 0 -
key Control+Shift+End | g 15,47 0 181 -
key Control+Home | g 0,0 0 0 -
press 69 34 1 | f 5,5 0 0 -
type "the end" | f 12,12 0 0 -
  f "Pointthe end a, b and c"
blur | - - 0 0 f
press 65 34 1 | f 5,5 0 0 -
select f | f 0,23 0 0 -
press 103 94 1 | g 10,10 0 0 -
blur | - - 0 0 -
press 161 94 1 | g 17,17 0 0 -
focus f | f 0,23 0 0 -
key Control+Shift+Delete | f 0,23 0 0 -
key Shift+Backspace | f 0,0 0 0 -
  f ""
key Control+Backspace | f 0,0 0 0 -
middle 210 34 210 | f 32,32 56 0 -
  f " fox, jumped over 3.14 lazy dogs"
key Control+Insert | f 32,32 56 0 -
key Control+x | f 32,32 56 0 -
#
select f | f 0,16 0 0 -
key Control+End | f 16,16 0 0 -
drag 148 34 186 | f 16,16 0 0 -
type "ậ b" | f 21,21 0 0 -
  f "Point a, b and cậ b"
press 168 94 1 | g 18,18 0 0 f
type "the end" | g 25,25 0 18 -
  g "The quick brown fothe endx, jumped over 3.14 lazy dogs"
press 104 94 1 | g 12,12 0 18 -
key Shift+ArrowUp | g 12,0 0 0 -
type _ | g 1,1 0 0 -
  g "_own fothe endx, jumped over 3.14 lazy dogs"
key Control+z | g 12,0 0 0 -
  g "The quick brown fothe endx, jumped over 3.14 lazy dogs"
key ArrowDown | g 54,54 0 239 -
key Backspace | g 53,53 0 231 -
  g "The quick brown fothe endx, jumped over 3.14 lazy dog"
key ArrowUp | g 0,0 0 0 -
key Control+Shift+a | g 0,0 0 0 -
key Control+z | g 54,54 0 0 -
  g "The quick brown fothe endx, jumped over 3.14 lazy dogs"
key Enter | g 54,54 0 0 g
right 129 34 | f 14,14 0 0 -
key Backspace | f 13,13 0 0 -
  f "Point a, b an cậ b"
type "the end" | f 20,20 0 0 -
  f "Point a, b anthe end cậ b"
key Control+Shift+Home | f 20,0 0 0 -
focus f | f 20,0 0 0 -
#
select g | g 0,47 0 181 -
key Shift+ArrowDown | g 0,47 0 181 -
key Control+a | g 0,47 0 181 -
press 144 34 2 | f 15,16 0 0 -
type é | f 16,16 0 0 -
  f "Point a, b and é"
key Control+Home | f 0,0 0 0 -
press 221 34 1 | - - 0 0 f
press 142 34 3 | f 0,16 0 0 -
key Shift+ArrowRight | f 0,16 0 0 -
press 174 34 1 | f 16,16 0 0 -
key Control+Shift+z | f 16,16 0 0 -
key Insert | f 16,16 0 0 -
key End | f 16,16 0 0 -
key Backspace | f 15,15 0 0 -
  f "Point a, b and "
type 3 | f 16,16 0 0 -
  f "Point a, b and 3"
key Control+End | f 16,16 0 0 -
key Control+ArrowRight | f 16,16 0 0 -
key Control+v | f 18,18 0 0 -
  f "Point a, b and 3zz"
key Backspace | f 17,17 0 0 -
  f "Point a, b and 3z"
press 156 94 2 | g 16,19 0 0 f
middle 175 34 175 | f 20,20 0 0 -
  f "Point a, b and 3zfox"
key Home | f 0,0 0 0 -
#
press 63 34 1 | f 4,4 0 0 -
key ArrowLeft | f 3,3 0 0 -
type ǘ | f 5,5 0 0 -
  f "Poiǘnt a, b and c"
key Shift+End | f 5,18 0 0 -
middle 61 34 61 | f 18,18 0 0 -
  f "Poiǘnt a, b and cnt a, b and c"
type "ậ b" | f 23,23 0 0 -
  f "Poiǘnt a, b and cậ bnt a, b and c"
key Control+ArrowLeft | f 22,22 0 0 -
key Control+c | f 22,22 0 0 -
type _ | f 23,23 0 0 -
  f "Poiǘnt a, b and cậ _bnt a, b and c"
key Control+Shift+ArrowDown | f 23,37 63 0 -
key Control+Shift+ArrowRight | f 23,37 63 0 -
key Backspace | f 23,23 0 0 -
  f "Poiǘnt a, b and cậ _"
key Control+ArrowUp | f 0,0 0 0 -
key Shift+ArrowDown | f 0,23 0 0 -
type b | f 1,1 0 0 -
  f "b"
select f | f 0,1 0 0 -
type b | f 1,1 0 0 -
right 145 34 | f 1,1 0 0 -
type b | f 2,2 0 0 -
  f "bb"
type "the end" | f 9,9 0 0 -
  f "bbthe end"
key End | f 9,9 0 0 -
key Control+Shift+ArrowLeft | f 9,6 0 0 -
#
right 207 34 | f 16,16 0 0 -
press 84 94 1 | g 7,7 0 0 -
press 45 34 2 | f 0,5 0 0 -
words 86 94 142 | g 4,15 0 0 -
key Shift+Backspace | g 4,4 0 0 -
  g "The  fox, jumped over 3.14 lazy dogs"
key ArrowUp | g 0,0 0 0 -
key ArrowDown | g 36,36 0 88 -
key ArrowRight | g 36,36 0 88 -
key Shift+Home | g 36,0 0 0 -
type b | g 1,1 0 0 -
  g "b"
key Control+Delete | g 1,1 0 0 -
type é | g 2,2 0 0 -
  g "bé"
key Control+ArrowRight | g 2,2 0 0 -
type a | g 3,3 0 0 -
  g "béa"
extend 119 94 | g 3,3 0 0 -
write g new | g 3,3 0 0 -
  g "new"
key Enter | g 3,3 0 0 g
write f new | g 3,3 0 0 -
  f "new"
key Shift+Delete | g 3,3 0 0 -
write f new | g 3,3 0 0 -
press 121 94 1 | g 3,3 0 0 -
press 132 94 2 | g 0,3 0 0 -
#
press 67 34 1 | f 5,5 0 0 -
key Control+Shift+Backspace | f 0,0 0 0 -
  f " a, b and c"
key Home | f 0,0 0 0 -
key Control+a | f 0,11 0 0 -
key Backspace | f 0,0 0 0 -
  f ""
key Backspace | f 0,0 0 0 -
key Delete | f 0,0 0 0 -
middle 172 34 172 | f 11,11 0 0 -
  f " a, b and c"
key Shift+End | f 11,11 0 0 -
key Control+y | f 11,11 0 0 -
type .5 | f 13,13 0 0 -
  f " a, b and c.5"
key Control+End | f 13,13 0 0 -
drag 182 34 76 | f 13,7 0 0 -
type .5 | f 9,9 0 0 -
  f " a, b a.5"
key Shift+End | f 9,9 0 0 -
key Control+Shift+v | f 11,11 0 0 -
  f " a, b a.5zz"
press 173 94 1 | g 18,18 0 0 f
press 32 94 1 | g 0,0 0 0 -
type ǘ | g 2,2 0 0 -
  g "ǘThe quick brown fox, jumped over 3.14 lazy dogs"
key ArrowRight | g 3,3 0 0 -
key Backspace | g 2,2 0 0 -
  g "ǘhe quick brown fox, jumped over 3.14 lazy dogs"
key Shift+Insert | g 4,4 0 0 -
  g "ǘzzhe quick brown fox, jumped over 3.14 lazy dogs"
#
middle 18 34 18 | - - 0 0 -
press 26 94 1 | g 0,0 0 0 -
words 55 94 135 | g 3,15 0 0 -
key Delete | g 3,3 0 0 -
  g "The fox, jumped over 3.14 lazy dogs"
words 176 34 103 | f 16,11 0 0 g
key Control+Insert | f 16,11 0 0 -
press 184 94 1 | g 20,20 0 0 -
key Shift+Tab | f 0,16 0 0 -
type é | f 1,1 0 0 -
  f "é"
focus g | g 20,20 0 0 f
key Control+ArrowRight | g 25,25 0 11 -
press 198 34 1 | f 1,1 0 0 -
key Shift+ArrowLeft | f 1,0 0 0 -
key Control+Delete | f 0,0 0 0 -
  f ""
key Control+Shift+z | f 0,0 0 0 -
press 105 34 1 | f 0,0 0 0 -
key Control+z | f 1,0 0 0 -
  f "é"
press 101 94 2 | g 9,15 0 0 -
#
press 30 94 1 | g 0,0 0 0 -
key Shift+End | g 0,47 0 181 -
key Backspace | g 0,0 0 0 -
  g ""
key Control+ArrowUp | g 0,0 0 0 -
key Control+Backspace | g 0,0 0 0 -
key Control+Home | g 0,0 0 0 -
key Control+Delete | g 0,0 0 0 -
type .5 | g 2,2 0 0 -
  g ".5"
key Control+x | g 2,2 0 0 -
drag 107 34 175 | f 11,16 0 0 g
key Control+Shift+Backspace | f 11,11 0 0 -
  f "Point a, b "
key Control+Delete | f 11,11 0 0 -
type "ậ b" | f 16,16 0 0 -
  f "Point a, b ậ b"
key Shift+Home | f 16,0 0 0 -
press 28 34 3 | f 0,16 0 0 -
right 194 94 | g 2,2 0 0 f
write f  | g 2,2 0 0 -
  f ""
key Control+Home | g 0,0 0 0 -
press 218 34 1 | f 0,0 0 0 -
type ǘ | f 2,2 0 0 -
  f "ǘ"
key End | f 2,2 0 0 -
key Control+c | f 2,2 0 0 -
#
press 18 34 1 | - - 0 0 -
press 50 94 1 | g 2,2 0 0 -
press 199 34 1 | f 16,16 0 0 -
press 59 34 1 | f 4,4 0 0 -
key Control+Shift+Home | f 4,0 0 0 -
key Backspace | f 0,0 0 0 -
  f "t a, b and c"
write g  | f 0,0 0 0 -
  g ""
type ǘ | f 2,2 0 0 -
  f "ǘt a, b and c"
press 66 94 3 | g 0,0 0 0 f
key Control+Shift+ArrowLeft | g 0,0 0 0 -
key Shift+End | g 0,0 0 0 -
words 191 94 191 | g 0,0 0 0 -
key Delete | g 0,0 0 0 -
words 57 94 179 | g 0,0 0 0 -
right 31 34 | f 0,0 0 0 -
key Control+Shift+ArrowDown | f 0,14 0 0 -
key End | f 14,14 0 0 -
press 38 34 1 | f 2,2 0 0 -
key Shift+Insert | f 4,4 0 0 -
  f "ǘzzt a, b and c"
key Control+End | f 16,16 0 0 -
key Shift+Delete | f 16,16 0 0 -
#
press 202 94 1 | g 23,23 0 0 -
key Shift+End | g 23,47 0 181 -
key Shift+ArrowLeft | g 23,46 0 181 -
key Control+a | g 0,47 0 181 -
type 3 | g 1,1 0 0 -
  g "3"
key Shift+Home | g 1,0 0 0 -
key Control+Shift+End | g 1,1 0 0 -
drag 75 94 125 | g 1,1 0 0 -
key Shift+ArrowDown | g 1,1 0 0 -
key Home | g 0,0 0 0 -
key Control+v | g 2,2 0 0 -
  g "zz3"
type .5 | g 4,4 0 0 -
  g "zz.53"
key Enter | g 4,4 0 0 g
key Control+Shift+End | g 4,5 0 0 -
key Control+Shift+a | g 4,5 0 0 -
press 137 94 2 | g 3,5 0 0 -
#
press 68 94 1 | g 5,5 0 0 -
key Control+Shift+z | g 5,5 0 0 -
drag 56 94 168 | g 3,18 0 0 -
words 187 34 46 | f 16,0 0 0 -
key ArrowUp | f 0,0 0 0 -
key Control+Shift+ArrowLeft | f 0,0 0 0 -
key Control+Backspace | f 0,0 0 0 -
type .5 | f 2,2 0 0 -
  f ".5Point a, b and c"
key Shift+ArrowUp | f 2,0 0 0 -
key ArrowUp | f 0,0 0 0 -
press 85 34 1 | f 8,8 0 0 -
key Control+ArrowLeft | f 1,1 0 0 -
press 78 94 1 | g 6,6 0 0 f
type b | g 7,7 0 0 -
  g "The qubick brown fox, jumped over 3.14 lazy dogs"
type "the end" | g 14,14 0 0 -
  g "The qubthe endick brown fox, jumped over 3.14 lazy dogs"
extend 181 94 | g 14,19 0 0 -
focus f | f 1,1 0 0 g
key Control+x | f 1,1 0 0 -
write f new | f 3,3 0 0 -
  f "new"
press 54 34 1 | f 3,3 0 0 -
key Shift+Insert | f 5,5 0 0 -
  f "newzz"
#
middle 145 34 145 | f 18,18 0 0 -
  f "Point a, b and cpp"
blur | - - 0 0 f
press 161 94 1 | g 17,17 0 0 -
press 40 94 3 | g 0,47 0 0 -
key Control+Delete | g 0,0 0 0 -
  g ""
key Insert | g 0,0 0 0 -
right 31 94 | g 0,0 0 0 -
key Control+Delete | g 0,0 0 0 -
key Shift+Tab | f 0,18 0 0 g
key Shift+ArrowLeft | f 0,17 0 0 -
words 84 94 126 | g 0,0 0 0 -
key Control+Insert | g 0,0 0 0 -
key ArrowRight | g 0,0 0 0 -
type a | g 1,1 0 0 -
  g "a"
press 46 34 1 | f 2,2 0 0 g
key Control+Delete | f 2,2 0 0 -
  f "Po a, b and cpp"
press 17 94 1 | - - 0 0 f
press 35 94 1 | g 1,1 0 0 -
key Control+End | g 1,1 0 0 -
#
press 60 94 2 | g 4,9 0 0 -
write f  | g 4,9 0 0 -
  f ""
key Control+Shift+ArrowLeft | g 4,4 0 0 -
key Control+Shift+Home | g 4,0 0 0 -
key Shift+Home | g 4,0 0 0 -
key Shift+ArrowLeft | g 4,0 0 0 -
blur | - - 0 0 -
press 124 34 1 | f 0,0 0 0 -
key Control+Backspace | f 0,0 0 0 -
drag 84 94 138 | g 7,14 0 0 -
key ArrowDown | g 47,47 0 181 -
right 181 94 | g 44,44 0 181 -
key Shift+Home | g 44,0 0 0 -
select f | f 0,0 0 0 -
press 192 34 1 | f 0,0 0 0 -
type a | f 1,1 0 0 -
  f "a"
key Backspace | f 0,0 0 0 -
  f ""
write g  | f 0,0 0 0 -
  g ""
type "ậ b" | f 5,5 0 0 -
  f "ậ b"
key ArrowUp | f 0,0 0 0 -
key Shift+ArrowLeft | f 0,0 0 0 -
key ArrowLeft | f 0,0 0 0 -
#
drag 53 94 111 | g 3,11 0 0 -
write g  | g 0,0 0 0 -
  g ""
key Delete | g 0,0 0 0 -
key End | g 0,0 0 0 -
words 88 34 82 | f 10,7 0 0 -
focus f | f 10,7 0 0 -
type a | f 8,8 0 0 -
  f "Point aa and c"
key Control+Backspace | f 6,6 0 0 -
  f "Point  and c"
key Control+ArrowLeft | f 0,0 0 0 -
press 153 34 1 | f 12,12 0 0 -
key Shift+ArrowUp | f 12,0 0 0 -
key Control+Home | f 0,0 0 0 -
press 176 34 1 | f 12,12 0 0 -
key Control+Backspace | f 11,11 0 0 -
  f "Point  and "
key Control+Shift+a | f 11,11 0 0 -
key Control+Shift+v | f 13,13 0 0 -
  f "Point  and zz"
type ß | f 14,14 0 0 -
  f "Point  and zzß"
type .5 | f 16,16 0 0 -
  f "Point  and zzß.5"
press 102 94 1 | g 0,0 0 0 f
type " " | g 1,1 0 0 -
  g " "
drag 172 94 192 | g 1,1 0 0 -
press 44 94 3 | g 0,1 0 0 -
#
drag 152 94 96 | g 15,9 0 0 -
key Control+z | g 15,9 0 0 -
middle 49 34 49 | f 8,8 0 0 -
  f "Po brownint a, b and c"
key Control+c | f 8,8 0 0 -
key Control+ArrowRight | f 11,11 0 0 -
key Home | f 0,0 0 0 -
press 217 34 1 | f 22,22 0 0 -
key Control+y | f 22,22 0 0 -
drag 48 94 112 | g 2,11 0 0 f
words 72 34 110 | f 3,11 0 0 -
key Control+v | f 5,5 0 0 -
  f "Po zz a, b and c"
select g | g 0,47 0 0 f
press 15 94 1 | - - 0 0 -
write g  | - - 0 0 -
  g ""
press 50 94 1 | g 0,0 0 0 -
key Shift+ArrowLeft | g 0,0 0 0 -
key Control+Shift+Backspace | g 0,0 0 0 -
#
press 185 94 1 | g 20,20 0 0 -
key ArrowUp | g 0,0 0 0 -
press 183 94 1 | g 20,20 0 0 -
key Control+Delete | g 20,20 0 0 -
  g "The quick brown fox, over 3.14 lazy dogs"
press 28 34 1 | f 0,0 0 0 g
type ǘ | f 2,2 0 0 -
  f "ǘPoint a, b and c"
focus f | f 2,2 0 0 -
type 3 | f 3,3 0 0 -
  f "ǘ3Point a, b and c"
key ArrowLeft | f 2,2 0 0 -
press 83 34 2 | f 0,8 0 0 -
press 183 94 2 | g 20,21 0 0 f
key Shift+ArrowRight | g 20,22 0 0 -
key Control+x | g 20,20 0 0 -
  g "The quick brown fox,ver 3.14 lazy dogs"
press 220 34 1 | - - 0 0 g
blur | - - 0 0 -
write f "a much longer text than its field can show" | - - 0 0 -
  f "a much longer text than its field can show"
press 105 34 1 | f 9,9 0 0 -
type b | f 10,10 0 0 -
  f "a much lobnger text than its field can show"
words 184 34 108 | f 24,7 0 0 -
key Shift+ArrowLeft | f 24,6 0 0 -
key Tab | g 0,38 0 0 f
#
press 50 34 1 | f 3,3 0 0 -
key Control+Shift+ArrowLeft | f 3,0 0 0 -
write f "a much longer text than its field can show" | f 42,42 0 0 -
  f "a much longer text than its field can show"
press 204 94 1 | g 23,23 0 0 -
key Shift+End | g 23,47 0 181 -
key ArrowRight | g 47,47 0 181 -
key Control+v | g 49,49 0 196 -
  g "The quick brown fox, jumped over 3.14 lazy dogszz"
press 179 34 2 | f 19,23 0 0 g
key Control+Shift+ArrowRight | f 19,27 19 0 -
right 43 34 | f 4,4 19 0 -
type é | f 6,6 19 0 -
  f "a muéch longer text than its field can show"
key Control+End | f 44,44 138 0 -
key End | f 44,44 138 0 -
key Shift+ArrowRight | f 44,44 138 0 -
right 84 34 | f 26,26 138 0 -
key Control+Shift+End | f 26,44 138 0 -
key ArrowLeft | f 26,26 138 0 -
key Delete | f 26,26 134 0 -
  f "a muéch longer text than ts field can show"
drag 194 34 188 | f 41,41 134 0 -
words 153 34 111 | f 38,29 134 0 -
write f new | f 3,3 0 0 -
  f "new"
key Delete | f 3,3 0 0 -
#
drag 90 94 87 | g 8,7 0 0 -
write g "a much longer text than its field can show" | g 42,42 0 0 -
  g "a much longer text than its field can show"
type "the end" | g 49,49 0 186 -
  g "a much longer text than its field can showthe end"
type é | g 51,51 0 195 -
  g "a much longer text than its field can showthe endé"
key Enter | g 51,51 0 195 g
key Insert | g 51,51 0 195 -
press 123 34 2 | f 11,14 0 0 -
write g new | f 11,14 0 0 -
  g "new"
key Delete | f 11,11 0 0 -
  f "Point a, b  c"
press 183 94 3 | g 0,3 0 0 f
press 93 34 1 | f 9,9 0 0 -
key Shift+Backspace | f 8,8 0 0 -
  f "Point a,b  c"
middle 125 94 125 | g 6,6 0 0 f
  g "newnew"
type é | g 8,8 0 0 -
  g "newnewé"
key ArrowLeft | g 6,6 0 0 -
key Shift+Insert | g 8,8 0 0 -
  g "newnewzzé"
press 76 34 2 | f 7,8 0 0 g
press 205 34 1 | f 12,12 0 0 -
key Control+ArrowRight | f 12,12 0 0 -
key Enter | f 12,12 0 0 -
key Control+Shift+End | f 12,12 0 0 -
#
middle 95 34 95 | f 12,12 0 0 -
  f "Point a, bpp and c"
press 32 94 1 | g 0,0 0 0 f
press 100 94 1 | g 9,9 0 0 -
key Control+Home | g 0,0 0 0 -
drag 95 34 192 | f 10,18 0 0 -
focus g | g 0,0 0 0 -
key Control+z | f 10,10 0 0 -
  f "Point a, b and c"
write g new | f 10,10 0 0 -
  g "new"
type word | f 14,14 0 0 -
  f "Point a, bword and c"
key Control+ArrowLeft | f 9,9 0 0 -
key Control+Shift+ArrowLeft | f 9,7 0 0 -
type .5 | f 9,9 0 0 -
  f "Point a.5bword and c"
middle 73 94 73 | g 5,5 0 0 f
  g "new, "
key Control+End | g 5,5 0 0 -
key Control+End | g 5,5 0 0 -
type "ậ b" | g 10,10 0 0 -
  g "new, ậ b"
key Control+Shift+ArrowLeft | g 10,9 0 0 -
type ß | g 10,10 0 0 -
  g "new, ậ ß"
key Control+ArrowUp | g 0,0 0 0 -
press 71 94 1 | g 5,5 0 0 -
key Control+Shift+Delete | g 5,5 0 0 -
press 141 34 1 | f 14,14 0 0 g
#
drag 131 34 71 | f 14,6 0 0 -
right 116 94 | g 11,11 0 0 -
extend 169 94 | g 11,18 0 0 -
key Shift+ArrowUp | g 11,0 0 0 -
key Delete | g 0,0 0 0 -
  g "rown fox, jumped over 3.14 lazy dogs"
key Control+x | g 0,0 0 0 -
press 115 34 1 | f 12,12 0 0 g
middle 180 34 180 | f 27,27 17 0 -
  f "Point a, b and cThe quick b"
key ArrowRight | f 27,27 17 0 -
right 104 34 | f 13,13 17 0 -
press 86 34 1 | f 11,11 17 0 -
key Shift+ArrowDown | f 11,27 17 0 -
focus g | g 0,0 0 0 f
key Control+Shift+Backspace | g 0,0 0 0 -
type é | g 1,1 0 0 -
  g "érown fox, jumped over 3.14 lazy dogs"
words 85 94 118 | g 6,17 0 0 -
key ArrowRight | g 17,17 0 0 -
key Control+z | g 0,0 0 0 -
  g "rown fox, jumped over 3.14 lazy dogs"
extend 89 94 | g 0,7 0 0 -
type a | g 1,1 0 0 -
  g "ax, jumped over 3.14 lazy dogs"
key End | g 30,30 0 46 -
press 118 34 1 | f 13,13 0 0 g
#
middle 161 94 161 | g 19,19 0 0 -
  g "The quick brown fppox, jumped over 3.14 lazy dogs"
type 3 | g 20,20 0 0 -
  g "The quick brown fpp3ox, jumped over 3.14 lazy dogs"
press 41 34 1 | f 1,1 0 0 g
key Control+End | f 16,16 0 0 -
key Control+v | f 18,18 0 0 -
  f "Point a, b and czz"
key End | f 18,18 0 0 -
words 64 94 151 | g 4,16 0 0 f
press 151 34 2 | f 15,18 0 0 -
type word | f 19,19 0 0 -
  f "Point a, b and word"
key Control+v | f 21,21 0 0 -
  f "Point a, b and wordzz"
press 124 34 2 | f 11,14 0 0 -
key Shift+ArrowDown | f 11,21 0 0 -
key Shift+ArrowLeft | f 11,20 0 0 -
key Shift+ArrowRight | f 11,21 0 0 -
type " " | f 12,12 0 0 -
  f "Point a, b  "
key Control+Shift+v | f 14,14 0 0 -
  f "Point a, b  zz"
key Control+End | f 14,14 0 0 -
press 78 34 2 | f 7,8 0 0 -
key Control+c | f 7,8 0 0 -
key Shift+Insert | f 8,8 0 0 -
key Control+End | f 14,14 0 0 -
select f | f 0,14 0 0 -
#
blur | - - 0 0 -
drag 116 94 121 | g 11,12 0 0 -
key Control+Delete | g 11,11 0 0 -
  g "The quick bown fox, jumped over 3.14 lazy dogs"
key Control+z | g 11,12 0 0 -
  g "The quick brown fox, jumped over 3.14 lazy dogs"
type a | g 12,12 0 0 -
  g "The quick baown fox, jumped over 3.14 lazy dogs"
focus g | g 12,12 0 0 -
key Control+a | g 0,47 0 0 -
type "the end" | g 7,7 0 0 -
  g "the end"
key ArrowDown | g 7,7 0 0 -
press 173 94 1 | g 7,7 0 0 -
key Control+ArrowRight | g 7,7 0 0 -
key Control+Shift+Home | g 7,0 0 0 -
key Backspace | g 0,0 0 0 -
  g ""
press 42 94 1 | g 0,0 0 0 -
press 117 34 1 | f 13,13 0 0 g
key Shift+End | f 13,16 0 0 -
key Control+ArrowRight | f 16,16 0 0 -
key Control+Shift+Home | f 16,0 0 0 -
key Control+Shift+End | f 16,16 0 0 -
#
drag 48 94 127 | g 2,13 0 0 -
middle 215 34 215 | f 27,27 14 0 -
  f "Point a, b and ce quick bro"
press 45 94 1 | g 2,2 0 0 f
right 131 94 | g 13,13 0 0 -
write f new | g 13,13 0 0 -
  f "new"
middle 212 94 212 | g 35,35 0 89 -
  g "The quick brown fox, jume quick broped over 3.14 lazy dogs"
drag 164 34 188 | f 3,3 0 0 g
key Shift+ArrowDown | f 3,3 0 0 -
key Control+ArrowLeft | f 0,0 0 0 -
key Shift+End | f 0,3 0 0 -
key Shift+End | f 0,3 0 0 -
drag 52 94 138 | g 3,14 0 0 -
focus g | g 3,14 0 0 -
press 173 34 2 | f 0,3 0 0 -
press 156 34 1 | f 3,3 0 0 -
type .5 | f 5,5 0 0 -
  f "new.5"
key Home | f 0,0 0 0 -
key Shift+Home | f 0,0 0 0 -
key Control+x | f 0,0 0 0 -
key Shift+Delete | f 0,0 0 0 -
type é | f 2,2 0 0 -
  f "énew.5"
#
drag 51 94 48 | g 2,2 0 0 -
words 185 94 89 | g 21,4 0 0 -
key Delete | g 4,4 0 0 -
  g "The jumped over 3.14 lazy dogs"
press 205 94 1 | g 23,23 0 0 -
press 72 34 2 | f 6,7 0 0 g
key Control+z | g 21,4 0 0 -
  g "The quick brown fox, jumped over 3.14 lazy dogs"
type word | g 8,8 0 0 -
  g "The wordjumped over 3.14 lazy dogs"
press 109 34 1 | f 12,12 0 0 g
right 116 34 | f 12,12 0 0 -
key Shift+ArrowLeft | f 12,11 0 0 -
key Delete | f 11,11 0 0 -
  f "Point a, b nd c"
key Control+ArrowLeft | f 9,9 0 0 -
extend 184 34 | f 9,15 0 0 -
key Control+Delete | f 9,9 0 0 -
  f "Point a, "
type "the end" | f 16,16 0 0 -
  f "Point a, the end"
key Control+Shift+z | f 16,16 0 0 -
press 212 94 1 | g 22,22 0 0 f
type a | g 23,23 0 8 -
  g "The wordjumped over 3.a14 lazy dogs"
write g new | g 3,3 0 0 -
  g "new"
key Control+c | g 3,3 0 0 -
key Control+ArrowUp | g 0,0 0 0 -
key Control+ArrowLeft | g 0,0 0 0 -
#
press 200 34 1 | f 16,16 0 0 -
type "the end" | f 23,23 0 0 -
  f "Point a, b and cthe end"
type é | f 24,24 0 0 -
  f "Point a, b and cthe endé"
key Delete | f 24,24 0 0 -
press 208 94 2 | g 21,27 0 0 f
words 140 34 146 | f 15,19 0 0 -
key Tab | g 0,47 0 0 -
write f new | g 0,47 0 0 -
  f "new"
words 98 34 143 | f 0,3 0 0 -
key Backspace | f 0,0 0 0 -
  f ""
press 178 34 1 | f 0,0 0 0 -
type _ | f 1,1 0 0 -
  f "_"
write g "a much longer text than its field can show" | f 1,1 0 0 -
  g "a much longer text than its field can show"
drag 80 94 82 | g 6,6 0 0 f
key Shift+Backspace | g 5,5 0 0 -
  g "a muc longer text than its field can show"
press 132 34 1 | f 1,1 0 0 g
key Shift+ArrowRight | f 1,1 0 0 -
words 141 94 68 | g 17,2 0 0 -
words 177 34 97 | f 0,1 0 0 -
right 214 34 | f 0,1 0 0 -
key ArrowDown | f 1,1 0 0 -
#
middle 224 34 224 | - - 0 0 -
press 129 94 2 | g 10,15 0 0 -
key Control+ArrowLeft | g 10,10 0 0 -
key End | g 47,47 0 181 -
type b | g 48,48 0 190 -
  g "The quick brown fox, jumped over 3.14 lazy dogsb"
press 59 94 2 | g 28,32 0 190 -
key ArrowRight | g 32,32 0 190 -
type b | g 33,33 0 190 -
  g "The quick brown fox, jumped overb 3.14 lazy dogsb"
right 42 94 | g 26,26 0 190 -
press 200 34 2 | f 15,16 0 0 g
key Backspace | f 15,15 0 0 -
  f "Point a, b and "
key Shift+ArrowDown | f 15,15 0 0 -
type b | f 16,16 0 0 -
  f "Point a, b and b"
key Control+Shift+ArrowDown | f 16,16 0 0 -
type "ậ b" | f 21,21 0 0 -
  f "Point a, b and bậ b"
key Insert | f 21,21 0 0 -
key Control+Backspace | f 20,20 0 0 -
  f "Point a, b and bậ "
press 212 34 1 | f 20,20 0 0 -
press 217 34 1 | f 20,20 0 0 -
key Delete | f 20,20 0 0 -
#
press 24 34 1 | f 0,0 0 0 -
key Control+Shift+Home | f 0,0 0 0 -
key Control+Delete | f 0,0 0 0 -
  f " a, b and c"
right 21 94 | g 0,0 0 0 f
right 202 34 | f 11,11 0 0 -
key Control+z | f 0,0 0 0 -
  f "Point a, b and c"
key ArrowUp | f 0,0 0 0 -
type _ | f 1,1 0 0 -
  f "_Point a, b and c"
write f new | f 3,3 0 0 -
  f "new"
key Enter | f 3,3 0 0 f
right 208 94 | g 23,23 0 0 -
press 40 34 1 | f 1,1 0 0 -
key Shift+End | f 1,3 0 0 -
press 146 94 1 | g 14,14 0 0 -
select f | f 0,3 0 0 -
key Control+Shift+End | f 0,3 0 0 -
type 3 | f 1,1 0 0 -
  f "3"
middle 39 34 39 | f 3,3 0 0 -
  f "3ew"
key Control+Shift+ArrowRight | f 3,3 0 0 -
key Shift+ArrowUp | f 3,0 0 0 -
#
focus g | g 47,47 0 181 -
type ǘ | g 49,49 0 190 -
  g "The quick brown fox, jumped over 3.14 lazy dogsǘ"
key Shift+ArrowRight | g 49,49 0 190 -
press 199 94 1 | g 46,46 0 190 -
type .5 | g 48,48 0 190 -
  g "The quick brown fox, jumped over 3.14 lazy dog.5sǘ"
type b | g 49,49 0 197 -
  g "The quick brown fox, jumped over 3.14 lazy dog.5bsǘ"
key Shift+Tab | f 0,16 0 0 g
key Control+Delete | f 0,0 0 0 -
  f ""
write g "a much longer text than its field can show" | f 0,0 0 0 -
  g "a much longer text than its field can show"
type é | f 1,1 0 0 -
  f "é"
type .5 | f 3,3 0 0 -
  f "é.5"
press 141 94 1 | g 14,14 0 0 f
select f | f 0,3 0 0 -
key Shift+Home | f 0,0 0 0 -
key Control+ArrowLeft | f 0,0 0 0 -
type 3 | f 1,1 0 0 -
  f "3é.5"
right 90 34 | f 4,4 0 0 -
key Control+End | f 4,4 0 0 -
focus g | g 14,14 0 0 f
key Control+Shift+ArrowLeft | g 14,7 0 0 -
type ß | g 8,8 0 0 -
  g "a much ßtext than its field can show"
#
press 115 94 1 | g 11,11 0 0 -
key Backspace | g 10,10 0 0 -
  g "The quick rown fox, jumped over 3.14 lazy dogs"
type é | g 11,11 0 0 -
  g "The quick érown fox, jumped over 3.14 lazy dogs"
press 216 34 1 | f 16,16 0 0 g
type é | f 18,18 0 0 -
  f "Point a, b and cé"
key Control+x | f 18,18 0 0 -
middle 92 34 92 | f 11,11 0 0 -
  f "Point a, ppb and cé"
key Control+Shift+v | f 13,13 0 0 -
  f "Point a, ppzzb and cé"
type "ậ b" | f 18,18 0 0 -
  f "Point a, ppzzậ bb and cé"
key End | f 27,27 0 0 -
key Control+z | f 16,16 0 0 -
  f "Point a, ppzzậb and cé"
key ArrowLeft | f 13,13 0 0 -
key Control+Home | f 0,0 0 0 -
press 169 94 1 | g 18,18 0 0 f
press 135 94 1 | g 13,13 0 0 -
key Control+Shift+ArrowLeft | g 13,10 0 0 -
press 184 34 1 | f 23,23 0 0 -
type "the end" | f 30,30 33 0 -
  f "Point a, ppzzậb and cthe endé"
key Control+y | f 30,30 33 0 -
type ǘ | f 32,32 43 0 -
  f "Point a, ppzzậb and cthe endǘé"
blur | - - 0 0 f
#
middle 119 94 119 | g 14,14 0 0 -
  g "The quick brppown fox, jumped over 3.14 lazy dogs"
type 3 | g 15,15 0 0 -
  g "The quick brpp3own fox, jumped over 3.14 lazy dogs"
right 109 94 | g 10,10 0 0 -
key Shift+Home | g 10,0 0 0 -
key Control+c | g 10,0 0 0 -
key Delete | g 0,0 0 0 -
  g "brpp3own fox, jumped over 3.14 lazy dogs"
press 100 34 1 | f 10,10 0 0 g
press 125 94 1 | g 11,11 0 0 -
key Control+Shift+ArrowLeft | g 11,9 0 0 -
press 115 94 1 | g 10,10 0 0 -
key Control+a | g 0,40 0 0 -
press 218 94 1 | g 23,23 0 0 -
press 76 34 1 | f 7,7 0 0 -
key Control+Shift+Backspace | f 0,0 0 0 -
  f ", b and c"
drag 161 34 89 | f 9,9 0 0 -
key Delete | f 9,9 0 0 -
press 131 94 2 | g 12,13 0 0 f
key Control+ArrowLeft | g 12,12 0 0 -
key Control+Shift+ArrowRight | g 12,13 0 0 -
select f | f 0,9 0 0 -
write f  | f 0,0 0 0 -
  f ""
#
drag 181 34 105 | f 16,11 0 0 -
key Shift+Home | f 16,0 0 0 -
key Control+Insert | f 16,0 0 0 -
press 174 94 1 | g 18,18 0 0 -
key Backspace | g 17,17 0 0 -
  g "The quick brown fx, jumped over 3.14 lazy dogs"
type _ | g 18,18 0 0 -
  g "The quick brown f_x, jumped over 3.14 lazy dogs"
type "the end" | g 25,25 0 15 -
  g "The quick brown f_the endx, jumped over 3.14 lazy dogs"
right 108 34 | f 12,12 0 0 g
key Control+z | g 18,18 0 0 -
  g "The quick brown fox, jumped over 3.14 lazy dogs"
select f | f 0,16 0 0 g
press 93 94 3 | g 0,47 0 0 -
press 30 94 2 | g 0,3 0 0 -
press 63 34 1 | f 4,4 0 0 -
key Control+z | f 4,4 0 0 -
press 146 34 1 | f 16,16 0 0 -
key Backspace | f 15,15 0 0 -
  f "Point a, b and "
key Control+Shift+Delete | f 15,15 0 0 -
key Backspace | f 14,14 0 0 -
  f "Point a, b and"
key ArrowUp | f 0,0 0 0 -
write f "a much longer text than its field can show" | f 42,42 0 0 -
  f "a much longer text than its field can show"
type b | f 43,43 139 0 -
  f "a much longer text than its field can showb"
press 197 94 1 | g 22,22 0 0 f
#
focus g | g 47,47 0 181 -
key Control+Shift+z | g 47,47 0 181 -
key Control+Delete | g 47,47 0 181 -
press 154 94 2 | g 38,42 0 181 -
type é | g 40,40 0 161 -
  g "The quick brown fox, jumped over 3.14 é dogs"
extend 80 94 | g 40,27 0 161 -
key Control+ArrowLeft | g 21,21 0 160 -
focus g | g 21,21 0 160 -
type ß | g 22,22 0 160 -
  g "The quick brown fox, ßjumped over 3.14 é dogs"
key Home | g 0,0 0 0 -
write g "a much longer text than its field can show" | g 42,42 0 0 -
  g "a much longer text than its field can show"
key Delete | g 42,42 0 129 -
key Control+ArrowRight | g 42,42 0 129 -
key End | g 42,42 0 129 -
press 66 94 1 | g 22,22 0 129 -
key Control+v | g 24,24 0 129 -
  g "a much longer text thazzn its field can show"
key Backspace | g 23,23 0 129 -
  g "a much longer text thazn its field can show"
key Control+Backspace | g 19,19 0 105 -
  g "a much longer text n its field can show"
#
write f new | - - 0 0 -
  f "new"
middle 20 94 20 | g 2,2 0 0 -
  g "ppThe quick brown fox, jumped over 3.14 lazy dogs"
key Control+v | g 4,4 0 0 -
  g "ppzzThe quick brown fox, jumped over 3.14 lazy dogs"
key Delete | g 4,4 0 0 -
  g "ppzzhe quick brown fox, jumped over 3.14 lazy dogs"
type a | g 5,5 0 0 -
  g "ppzzahe quick brown fox, jumped over 3.14 lazy dogs"
press 174 34 1 | f 3,3 0 0 g
words 56 34 109 | f 0,3 0 0 -
key Shift+Home | f 0,0 0 0 -
write g  | f 0,0 0 0 -
  g ""
press 28 34 1 | f 0,0 0 0 -
press 140 94 2 | g 0,0 0 0 -
key Shift+Backspace | g 0,0 0 0 -
key Delete | g 0,0 0 0 -
blur | - - 0 0 -
press 133 34 1 | f 3,3 0 0 -
type é | f 5,5 0 0 -
  f "newé"
type ß | f 6,6 0 0 -
  f "newéß"
key Control+Shift+ArrowRight | f 6,6 0 0 -
key Control+End | f 6,6 0 0 -
key ArrowUp | f 0,0 0 0 -
key ArrowLeft | f 0,0 0 0 -
#
press 90 34 1 | f 9,9 0 0 -
key Control+Shift+a | f 9,9 0 0 -
key Delete | f 9,9 0 0 -
  f "Point a,  and c"
key Control+ArrowRight | f 13,13 0 0 -
key Home | f 0,0 0 0 -
press 83 34 1 | f 8,8 0 0 -
key Backspace | f 7,7 0 0 -
  f "Point a  and c"
press 169 34 1 | f 14,14 0 0 -
key Control+Home | f 0,0 0 0 -
key ArrowLeft | f 0,0 0 0 -
key Control+ArrowRight | f 5,5 0 0 -
drag 106 94 103 | g 10,10 0 0 f
focus f | f 5,5 0 0 -
key Control+Shift+ArrowLeft | f 5,0 0 0 -
key ArrowLeft | f 0,0 0 0 -
press 107 34 2 | f 9,12 0 0 -
select g | g 0,47 0 0 -
press 25 94 1 | g 0,0 0 0 -
drag 76 94 145 | g 6,14 0 0 -
drag 150 94 145 | g 15,14 0 0 -
key ArrowLeft | g 14,14 0 0 -
#
press 121 34 1 | f 13,13 0 0 -
key Shift+End | f 13,16 0 0 -
key Control+v | f 15,15 0 0 -
  f "Point a, b anzz"
key Control+z | f 13,16 0 0 -
  f "Point a, b and c"
press 134 94 1 | g 13,13 0 0 -
press 22 94 1 | g 0,0 0 0 -
type " " | g 1,1 0 0 -
  g " The quick brown fox, jumped over 3.14 lazy dogs"
key Delete | g 1,1 0 0 -
  g " he quick brown fox, jumped over 3.14 lazy dogs"
key Control+v | g 3,3 0 0 -
  g " zzhe quick brown fox, jumped over 3.14 lazy dogs"
type word | g 7,7 0 0 -
  g " zzwordhe quick brown fox, jumped over 3.14 lazy dogs"
key Control+x | g 7,7 0 0 -
press 71 94 3 | g 0,53 0 0 -
press 146 94 3 | g 0,53 0 0 -
key Control+Shift+z | g 0,53 0 0 -
key Control+Delete | g 0,0 0 0 -
  g ""
words 148 94 171 | g 0,0 0 0 -
press 111 34 1 | f 12,12 0 0 g
drag 129 34 165 | f 14,16 0 0 -
press 23 34 1 | f 0,0 0 0 -
press 177 34 1 | f 16,16 0 0 -
key Shift+Delete | f 16,16 0 0 -
type " " | f 17,17 0 0 -
  f "Point a, b and c "
#
press 74 94 1 | g 5,5 0 0 -
key Control+a | g 0,47 0 0 -
key Control+Backspace | g 0,0 0 0 -
  g ""
key Control+z | g 0,47 0 0 -
  g "The quick brown fox, jumped over 3.14 lazy dogs"
key Control+z | g 0,47 0 0 -
type .5 | g 2,2 0 0 -
  g ".5"
key ArrowDown | g 2,2 0 0 -
key Control+a | g 0,2 0 0 -
key Shift+ArrowLeft | g 0,1 0 0 -
key Control+Delete | g 0,0 0 0 -
  g "5"
press 153 34 1 | f 16,16 0 0 g
key Control+Shift+End | f 16,16 0 0 -
key Shift+ArrowRight | f 16,16 0 0 -
press 43 34 1 | f 2,2 0 0 -
type a | f 3,3 0 0 -
  f "Poaint a, b and c"
key Shift+Home | f 3,0 0 0 -
key Control+Shift+Home | f 3,0 0 0 -
right 167 34 | f 17,17 0 0 -
key Control+z | f 2,2 0 0 -
  f "Point a, b and c"
#
drag 47 94 101 | g 2,9 0 0 -
key Control+Home | g 0,0 0 0 -
key Control+z | g 0,0 0 0 -
key Control+Shift+ArrowRight | g 0,3 0 0 -
key Control+x | g 0,0 0 0 -
  g " quick brown fox, jumped over 3.14 lazy dogs"
key Control+z | g 0,3 0 0 -
  g "The quick brown fox, jumped over 3.14 lazy dogs"
type "the end" | g 7,7 0 0 -
  g "the end quick brown fox, jumped over 3.14 lazy dogs"
press 76 34 1 | f 7,7 0 0 g
key Control+Shift+v | f 10,10 0 0 -
  f "Point aThe, b and c"
key Control+y | f 10,10 0 0 -
focus f | f 10,10 0 0 -
press 97 34 1 | f 9,9 0 0 -
press 156 94 2 | g 14,19 0 0 f
key Control+y | g 14,19 0 0 -
drag 65 94 154 | g 5,16 0 0 -
key Control+Home | g 0,0 0 0 -
key ArrowDown | g 51,51 0 210 -
press 21 34 1 | f 0,0 0 0 -
type é | f 1,1 0 0 -
  f "éPoint aThe, b and c"
drag 177 94 91 | g 18,8 0 0 f
#
select f | f 0,16 0 0 -
type .5 | f 2,2 0 0 -
  f ".5"
press 147 34 1 | f 2,2 0 0 -
right 193 34 | f 2,2 0 0 -
key Control+Delete | f 2,2 0 0 -
press 48 34 1 | f 2,2 0 0 -
key Control+Insert | f 2,2 0 0 -
press 220 94 1 | - - 0 0 f
press 146 34 2 | f 1,2 0 0 -
press 193 34 1 | f 2,2 0 0 -
type " " | f 3,3 0 0 -
  f ".5 "
key Delete | f 3,3 0 0 -
press 21 94 1 | g 0,0 0 0 f
key Shift+ArrowRight | g 0,1 0 0 -
press 59 94 1 | g 4,4 0 0 -
right 190 94 | g 21,21 0 0 -
key Control+Shift+ArrowDown | g 21,47 0 181 -
#
press 144 34 1 | f 16,16 0 0 -
press 217 94 2 | g 21,27 0 0 -
type é | g 22,22 0 0 -
  g "The quick brown fox, é over 3.14 lazy dogs"
type ß | g 23,23 0 0 -
  g "The quick brown fox, éß over 3.14 lazy dogs"
write f "a much longer text than its field can show" | g 23,23 0 0 -
  f "a much longer text than its field can show"
key Delete | g 23,23 0 0 -
  g "The quick brown fox, éßover 3.14 lazy dogs"
key Control+v | g 25,25 0 11 -
  g "The quick brown fox, éßzzover 3.14 lazy dogs"
extend 160 94 | g 25,18 0 11 -
key Delete | g 18,18 0 11 -
  g "The quick brown foover 3.14 lazy dogs"
middle 121 34 121 | f 18,18 0 0 g
  f "a much longx, éßzzer text than its field can show"
key Backspace | f 17,17 0 0 -
  f "a much longx, éßzer text than its field can show"
press 147 94 1 | g 14,14 0 0 f
key Backspace | g 13,13 0 0 -
  g "The quick bron foover 3.14 lazy dogs"
press 192 94 2 | g 21,22 0 0 -
key Control+ArrowUp | g 0,0 0 0 -
key End | g 36,36 0 90 -
key ArrowDown | g 36,36 0 90 -
type word | g 40,40 0 128 -
  g "The quick bron foover 3.14 lazy dogsword"
key Enter | g 40,40 0 128 g
blur | - - 0 0 -
press 155 94 2 | g 15,21 0 0 -
#
select f | f 0,16 0 0 -
key Control+Shift+ArrowLeft | f 0,15 0 0 -
key Control+c | f 0,15 0 0 -
press 199 34 3 | f 0,16 0 0 -
drag 75 94 113 | g 6,11 0 0 -
press 150 94 1 | g 15,15 0 0 -
key Control+Shift+a | g 15,15 0 0 -
key End | g 47,47 0 181 -
write f  | g 47,47 0 181 -
  f ""
write g  | g 0,0 0 0 -
  g ""
key Enter | g 0,0 0 0 -
key Backspace | g 0,0 0 0 -
drag 174 94 161 | g 0,0 0 0 -
drag 66 94 190 | g 0,0 0 0 -
key Shift+Home | g 0,0 0 0 -
key Shift+End | g 0,0 0 0 -
words 116 94 124 | g 0,0 0 0 -
key Delete | g 0,0 0 0 -
key Control+Delete | g 0,0 0 0 -
press 224 94 1 | - - 0 0 -
#
focus g | g 47,47 0 181 -
key Shift+ArrowUp | g 47,0 0 0 -
key Control+ArrowRight | g 3,3 0 0 -
key Control+v | g 5,5 0 0 -
  g "Thezz quick brown fox, jumped over 3.14 lazy dogs"
key Backspace | g 4,4 0 0 -
  g "Thez quick brown fox, jumped over 3.14 lazy dogs"
press 133 34 2 | f 14,15 0 0 g
type " " | f 15,15 0 0 -
type ß | f 16,16 0 0 -
  f "Point a, b and ßc"
key Control+v | f 18,18 0 0 -
  f "Point a, b and ßzzc"
press 210 34 1 | f 19,19 0 0 -
key Control+z | f 16,16 0 0 -
  f "Point a, b and ßc"
words 112 34 144 | f 11,17 0 0 -
words 84 34 134 | f 8,17 0 0 -
key Control+c | f 8,17 0 0 -
key Control+Shift+Home | f 8,0 0 0 -
select f | f 0,17 0 0 -
key Home | f 0,0 0 0 -
press 156 34 1 | f 17,17 0 0 -
key Control+c | f 17,17 0 0 -
write g new | f 17,17 0 0 -
  g "new"
press 108 34 2 | f 11,14 0 0 -
press 20 94 1 | g 0,0 0 0 f
#
press 90 94 1 | g 8,8 0 0 -
press 75 34 2 | f 6,7 0 0 -
drag 183 94 104 | g 20,10 0 0 -
type "the end" | g 17,17 0 0 -
  g "The quick the end jumped over 3.14 lazy dogs"
press 164 34 2 | f 15,16 0 0 g
press 53 34 1 | f 3,3 0 0 -
press 188 94 1 | g 21,21 0 0 -
words 69 94 191 | g 4,24 0 0 -
key Delete | g 4,4 0 0 -
  g "The  over 3.14 lazy dogs"
key ArrowDown | g 24,24 0 0 -
key Control+Home | g 0,0 0 0 -
key Home | g 0,0 0 0 -
key Shift+Tab | f 0,16 0 0 g
key Shift+ArrowLeft | f 0,15 0 0 -
press 73 34 1 | f 6,6 0 0 -
#
select g | g 0,47 0 181 -
key Shift+Delete | g 0,0 0 0 -
  g ""
key Shift+ArrowLeft | g 0,0 0 0 -
press 35 94 1 | g 0,0 0 0 -
key Shift+Backspace | g 0,0 0 0 -
key Backspace | g 0,0 0 0 -
key ArrowUp | g 0,0 0 0 -
press 35 34 2 | f 0,5 0 0 g
select f | f 0,16 0 0 -
press 110 94 1 | g 0,0 0 0 -
press 84 34 2 | f 8,9 0 0 -
key Delete | f 8,8 0 0 -
  f "Point a,b and c"
key ArrowUp | f 0,0 0 0 -
drag 95 34 137 | f 9,15 0 0 -
press 138 94 1 | g 0,0 0 0 f
right 62 94 | g 0,0 0 0 -
right 100 94 | g 0,0 0 0 -
key End | g 0,0 0 0 -
press 170 94 1 | g 0,0 0 0 -
type a | g 1,1 0 0 -
  g "a"
press 144 94 1 | g 1,1 0 0 -
press 163 94 1 | g 1,1 0 0 -
#
press 174 34 1 | f 16,16 0 0 -
key Enter | f 16,16 0 0 -
type _ | f 17,17 0 0 -
  f "Point a, b and c_"
drag 70 94 155 | g 5,16 0 0 f
key Control+Shift+ArrowDown | g 5,47 0 181 -
press 210 94 1 | g 47,47 0 181 -
words 143 94 55 | g 42,21 0 181 -
words 77 34 67 | f 8,5 0 0 -
key Control+a | f 0,17 0 0 -
key Backspace | f 0,0 0 0 -
  f ""
words 181 34 146 | f 0,0 0 0 -
press 65 94 2 | g 4,9 0 0 f
key Control+End | g 47,47 0 181 -
key Control+Backspace | g 43,43 0 144 -
  g "The quick brown fox, jumped over 3.14 lazy "
key Control+Shift+ArrowDown | g 43,43 0 144 -
key Backspace | g 42,42 0 140 -
  g "The quick brown fox, jumped over 3.14 lazy"
key Delete | g 42,42 0 140 -
key Control+Shift+End | g 42,42 0 140 -
words 127 34 70 | f 0,0 0 0 g
write g "a much longer text than its field can show" | f 0,0 0 0 -
  g "a much longer text than its field can show"
#
press 200 34 1 | f 16,16 0 0 -
key Backspace | f 15,15 0 0 -
  f "Point a, b and "
right 141 34 | f 15,15 0 0 -
type _ | f 16,16 0 0 -
  f "Point a, b and _"
blur | - - 0 0 f
write f new | - - 0 0 -
  f "new"
press 50 34 3 | f 0,3 0 0 -
right 81 34 | f 0,3 0 0 -
key Control+ArrowRight | f 3,3 0 0 -
key Delete | f 3,3 0 0 -
key Control+ArrowLeft | f 0,0 0 0 -
key End | f 3,3 0 0 -
key Tab | g 0,47 0 0 -
"""

const  #  Hold what page did to one of its fields, 2027-01-01.
  RUNS*: seq[(string, string, string, string)] = @[
    ("end", "ArrowRight", "abc|", "ab|"), ("end", "Shift+ArrowRight", "abc|", "ab|"),
    ("end", "Control+ArrowRight", "abc|", "abc|"),
    ("end", "Control+Shift+ArrowRight", "abc|", "abc|"), ("end", "End", "abc|", "abc|"),
    ("end", "Shift+End", "abc|", "abc|"), ("end", "Control+End", "abc|", "abc|"),
    ("end", "ArrowDown", "abc|", "abc|"), ("end", "Shift+ArrowDown", "abc|", "abc|"),
    ("end", "ArrowLeft", "ab|c", "ab|c"), ("end", "Shift+ArrowLeft", "ab[c]", "ab[c]"),
    ("end", "Control+ArrowLeft", "|abc", "|abc"),
    ("end", "Control+Shift+ArrowLeft", "[abc]", "[abc]"), ("end", "Home", "|abc", "|abc"),
    ("end", "Shift+Home", "[abc]", "[abc]"), ("end", "ArrowUp", "|abc", "|abc"),
    ("end", "Shift+ArrowUp", "[abc]", "[abc]"), ("end", "Delete", "abc|", "ab|"),
    ("end", "Backspace", "ab|", "abc|"), ("end", "Control+Delete", "abc|", "ab|"),
    ("end", "Control+Backspace", "|", "abc|"), ("end", "Control+c", "abc|", "ab|"),
    ("end", "Control+a", "[abc]", "[abc]"), ("end", "Enter", "abc|", "ab|"),
    ("end", "PageDown", "abc|", "ab|"), ("end", "Insert", "abc|", "ab|"),
    ("end", "Control+y", "abc|", "ab|"), ("start", "ArrowRight", "a|b", "a|b"),
    ("start", "Shift+ArrowRight", "[a]b", "[a]b"), ("start", "Control+ArrowRight", "ab|", "ab|"),
    ("start", "Control+Shift+ArrowRight", "[ab]", "[ab]"), ("start", "End", "ab|", "ab|"),
    ("start", "Shift+End", "[ab]", "[ab]"), ("start", "Control+End", "ab|", "ab|"),
    ("start", "ArrowDown", "ab|", "ab|"), ("start", "Shift+ArrowDown", "[ab]", "[ab]"),
    ("start", "ArrowLeft", "|ab", "c|ab"), ("start", "Shift+ArrowLeft", "|ab", "c|ab"),
    ("start", "Control+ArrowLeft", "|ab", "|ab"),
    ("start", "Control+Shift+ArrowLeft", "|ab", "|ab"), ("start", "Home", "|ab", "|ab"),
    ("start", "Shift+Home", "|ab", "|ab"), ("start", "ArrowUp", "|ab", "|ab"),
    ("start", "Shift+ArrowUp", "|ab", "|ab"), ("start", "Delete", "|b", "c|ab"),
    ("start", "Backspace", "|ab", "c|ab"), ("start", "Control+Delete", "|", "|ab"),
    ("start", "Control+Backspace", "|ab", "c|ab"), ("start", "Control+c", "|ab", "c|ab"),
    ("start", "Control+a", "[ab]", "[ab]"), ("start", "Enter", "|ab", "c|ab"),
    ("start", "PageDown", "|ab", "c|ab"), ("start", "Insert", "|ab", "c|ab"),
    ("start", "Control+y", "|ab", "c|ab"), ("inside", "ArrowRight", "abcx|y", "abcx|y"),
    ("inside", "ArrowLeft", "ab|cxy", "ab|cxy"), ("inside", "Delete", "abc|y", "ab|xy"),
    ("inside", "Backspace", "ab|xy", "abc|xy"), ("inside", "Control+c", "abc|xy", "ab|xy"),
    ("inside", "Control+a", "[abcxy]", "[abcxy]"),
  ]
    ## Hold whether key ends run of typing: what it left, and what one undo then gives back.
    ##   Field holds `ab`, or `abxy` with caret after `b`. Person types `c`, then key, then `e`, and
    ##       undoes once. `start` has caret before all, and `c` erased again.
    ##   `|` is caret, and brackets are marks.
  SLIDES*: seq[(int, int, int, string, int)] = @[
    (38, 42, 181, "type b", 162), (38, 42, 181, "key Control+v", 167),
    (38, 42, 181, "key Backspace", 152), (38, 42, 181, "key Delete", 152),
    (38, 42, 181, "key Control+Backspace", 152), (38, 42, 181, "key Control+Delete", 152),
    (38, 42, 181, "key Control+x", 152), (29, 41, 181, "type b", 106),
    (29, 41, 181, "key Control+v", 112), (29, 41, 181, "key Backspace", 97),
    (29, 41, 181, "key Delete", 97), (29, 41, 181, "key Control+Backspace", 97),
    (29, 41, 181, "key Control+Delete", 97), (29, 41, 181, "key Control+x", 97),
    (4, 9, 35, "type b", 35), (4, 9, 35, "key Control+v", 35), (4, 9, 35, "key Backspace", 31),
    (4, 9, 35, "key Delete", 31), (4, 9, 35, "key Control+Backspace", 35),
    (4, 9, 35, "key Control+Delete", 35), (4, 9, 35, "key Control+x", 35),
    (4, 9, 60, "type b", 41), (4, 9, 60, "key Control+v", 47), (4, 9, 60, "key Backspace", 31),
    (4, 9, 60, "key Delete", 31), (4, 9, 60, "key Control+Backspace", 60),
    (4, 9, 60, "key Control+Delete", 60), (4, 9, 60, "key Control+x", 60),
    (4, 20, 100, "type b", 41), (4, 20, 100, "key Control+v", 47),
    (4, 20, 100, "key Backspace", 31), (4, 20, 100, "key Delete", 31),
    (4, 20, 100, "key Control+Backspace", 57), (4, 20, 100, "key Control+Delete", 57),
    (4, 20, 100, "key Control+x", 57), (33, 42, 181, "type b", 126),
    (33, 42, 181, "key Control+v", 131), (33, 42, 181, "key Backspace", 116),
    (33, 42, 181, "key Delete", 116), (33, 42, 181, "key Control+Backspace", 116),
    (33, 42, 181, "key Control+Delete", 116), (33, 42, 181, "key Control+x", 116),
    (0, 40, 181, "type b", 0), (0, 40, 181, "key Control+v", 0), (0, 40, 181, "key Backspace", 0),
    (0, 40, 181, "key Delete", 0), (0, 40, 181, "key Control+Backspace", 0),
    (0, 40, 181, "key Control+Delete", 0), (0, 40, 181, "key Control+x", 0),
    (20, 24, 120, "type b", 120), (20, 24, 120, "key Control+v", 120),
    (20, 24, 120, "key Backspace", 120), (20, 24, 120, "key Delete", 120),
    (20, 24, 120, "key Control+Backspace", 120), (20, 24, 120, "key Control+Delete", 120),
    (20, 24, 120, "key Control+x", 120), (3, 3, 26, "key ArrowLeft", 18),
    (3, 3, 58, "key ArrowLeft", 18), (9, 9, 70, "key ArrowLeft", 63),
    (9, 9, 102, "key ArrowLeft", 63), (14, 14, 112, "key ArrowLeft", 101),
    (14, 14, 144, "key ArrowLeft", 101), (21, 21, 158, "key ArrowLeft", 155),
    (21, 21, 181, "key ArrowLeft", 155), (3, 3, 26, "key Shift+ArrowLeft", 18),
    (3, 3, 58, "key Shift+ArrowLeft", 18), (9, 9, 70, "key Shift+ArrowLeft", 63),
    (9, 9, 102, "key Shift+ArrowLeft", 63), (14, 14, 112, "key Shift+ArrowLeft", 101),
    (14, 14, 144, "key Shift+ArrowLeft", 101), (21, 21, 158, "key Shift+ArrowLeft", 155),
    (21, 21, 181, "key Shift+ArrowLeft", 155), (3, 3, 26, "key Control+ArrowLeft", 0),
    (3, 3, 58, "key Control+ArrowLeft", 0), (9, 9, 70, "key Control+ArrowLeft", 31),
    (9, 9, 102, "key Control+ArrowLeft", 31), (14, 14, 112, "key Control+ArrowLeft", 76),
    (14, 14, 144, "key Control+ArrowLeft", 76), (21, 21, 158, "key Control+ArrowLeft", 151),
    (21, 21, 181, "key Control+ArrowLeft", 151), (3, 3, 26, "key ArrowRight", 26),
    (3, 3, 58, "key ArrowRight", 31), (9, 9, 70, "key ArrowRight", 70),
    (9, 9, 102, "key ArrowRight", 76), (14, 14, 112, "key ArrowRight", 112),
    (14, 14, 144, "key ArrowRight", 124), (21, 21, 158, "key ArrowRight", 158),
    (21, 21, 181, "key ArrowRight", 164), (3, 3, 26, "key Backspace", 18),
    (3, 3, 58, "key Backspace", 18), (9, 9, 70, "key Backspace", 63),
    (9, 9, 102, "key Backspace", 63), (14, 14, 112, "key Backspace", 102),
    (14, 14, 144, "key Backspace", 102), (21, 21, 158, "key Backspace", 155),
    (21, 21, 181, "key Backspace", 155), (3, 3, 26, "key Delete", 26),
    (3, 3, 58, "key Delete", 27), (9, 9, 70, "key Delete", 70), (9, 9, 102, "key Delete", 72),
    (14, 14, 112, "key Delete", 112), (14, 14, 144, "key Delete", 114),
    (21, 21, 158, "key Delete", 158), (21, 21, 181, "key Delete", 160),
    (3, 3, 26, "key Control+Backspace", 0), (3, 3, 58, "key Control+Backspace", 0),
    (9, 9, 70, "key Control+Backspace", 31), (9, 9, 102, "key Control+Backspace", 31),
    (14, 14, 112, "key Control+Backspace", 76), (14, 14, 144, "key Control+Backspace", 76),
    (21, 21, 158, "key Control+Backspace", 151), (21, 21, 181, "key Control+Backspace", 151),
    (3, 3, 26, "key Control+Delete", 26), (3, 3, 58, "key Control+Delete", 27),
    (9, 9, 70, "key Control+Delete", 70), (9, 9, 102, "key Control+Delete", 72),
    (14, 14, 112, "key Control+Delete", 112), (14, 14, 144, "key Control+Delete", 114),
    (21, 21, 158, "key Control+Delete", 123), (21, 21, 181, "key Control+Delete", 123),
    (3, 3, 26, "type b", 26), (3, 3, 58, "type b", 37), (9, 9, 70, "type b", 70),
    (9, 9, 102, "type b", 81), (14, 14, 112, "type b", 112), (14, 14, 144, "type b", 124),
    (21, 21, 158, "type b", 158), (21, 21, 181, "type b", 169), (3, 3, 26, "key Control+v", 26),
    (3, 3, 58, "key Control+v", 42), (9, 9, 70, "key Control+v", 70),
    (9, 9, 102, "key Control+v", 87), (14, 14, 112, "key Control+v", 112),
    (14, 14, 144, "key Control+v", 129), (21, 21, 158, "key Control+v", 158),
    (21, 21, 181, "key Control+v", 175), (3, 3, 26, "key Control+Shift+ArrowLeft", 0),
    (3, 3, 58, "key Control+Shift+ArrowLeft", 0), (9, 9, 70, "key Control+Shift+ArrowLeft", 31),
    (9, 9, 102, "key Control+Shift+ArrowLeft", 31),
    (14, 14, 112, "key Control+Shift+ArrowLeft", 76),
    (14, 14, 144, "key Control+Shift+ArrowLeft", 76),
    (21, 21, 158, "key Control+Shift+ArrowLeft", 151),
    (21, 21, 181, "key Control+Shift+ArrowLeft", 151),
    (46, 46, 181, "type nd c", 206), (23, 23, 0, "type ü\u0301", 1),
  ]
    ## Hold how far text of `g` slid after act, in pixels.
    ##   Each row gives where marks begin and end, how far text had slid, act, and how far then.
  PRESSES*: seq[(string, int, (int, int), (int, int), string)] = @[
    ("middle", 50, (0, 5), (0, 5), "PoiPP|nt a, b and c"),
    ("middle", 100, (0, 5), (10, 10), "Point a, bPP| and c"),
    ("middle", 190, (0, 5), (16, 16), "Point a, b and cPP|"),
    ("middle", 22, (0, 5), (0, 5), "PP|Point a, b and c"),
    ("middle", 190, (15, 16), (15, 16), "Point a, b and cPP|"),
    ("middle", 50, (15, 16), (3, 3), "PoiPP|nt a, b and c"),
    ("middle", 60, (0, 16), (0, 16), "PoinPP|t a, b and c"),
    ("middle", 190, (0, 16), (0, 16), "Point a, b and cPP|"),
    ("middle", 22, (0, 16), (0, 16), "PP|Point a, b and c"),
    ("middle", 190, (3, 7), (16, 16), "Point a, b and cPP|"),
    ("right", 50, (0, 5), (0, 5), "[Point] a, b and c"),
    ("right", 100, (0, 5), (10, 10), "Point a, b| and c"),
    ("right", 190, (0, 5), (16, 16), "Point a, b and c|"),
    ("right", 22, (0, 5), (0, 5), "[Point] a, b and c"),
    ("right", 190, (15, 16), (15, 16), "Point a, b and [c]"),
    ("right", 50, (15, 16), (3, 3), "Poi|nt a, b and c"),
    ("right", 60, (0, 16), (0, 16), "[Point a, b and c]"),
    ("right", 190, (0, 16), (0, 16), "[Point a, b and c]"),
    ("right", 22, (0, 16), (0, 16), "[Point a, b and c]"),
    ("right", 190, (3, 7), (16, 16), "Point a, b and c|"),
  ]
    ## Hold what middle and right button did to marks of `Point a, b and c`, with `PP` marked last.
    ##   Each row gives button, its place across, marks before, marks while it is down, and text
    ##       once it lifted.
  EDGES*: seq[(string, int)] = @[
    ("hrwvG18yOBlcMlI.bHaLt", 0),
    ("HgxAzjt9B,qG42ACbfB2z", 0),
    ("p Ifq KmAkDfB33hma,ztj", 0),
    ("jxgNCelNu7oLpe4iE1uey", 0),
    ("sDFx7sHIfNlk9Dfb8d rhy", 0),
    ("Dza7BC9nEp8ezuli7o0Gt", 0),
    ("rqKak,mBo3I8,DxE72u3s", 0),
    ("skyIw1l5wvt1xB6vNBw6j", 1),
    ("yMFxI46KKqxK5 7g jMKe", 1),
    ("8zBKmGBqdivwwLPt9Oa", 1),
    ("FO816liwLgijOxsMdz1lOl", 1),
    ("0LwCre2a7  fdKKAB.l8INj", 2),
    (",sgE2GqNlj0I9 kf9fCM1 h", 2),
  ]
    ## Hold how far text slid at End, where it ends within 2.2 pixels of edge of its field.
    ##   Field shows 184 pixels of it, and these texts take from 183.2 to 186.2.

const DRAGS* = """
2 108 | 74 174 72 108 49 | 10,15 15,4 10,19 15,4 15,10 15,0
2 131 | 146 69 138 136 79 | 10,15 10,15 15,4 15,10 15,10 15,4
2 140 | 76 144 | 10,15 15,4 15,10
2 138 | 128 56 117 153 140 | 10,15 10,15 15,3 15,10 10,16 10,15
2 174 | 57 163 40 82 | 16,19 19,3 19,16 19,0 19,4
2 108 | 95 116 115 114 65 | 10,15 15,4 15,10 15,10 15,10 15,4
2 159 | 55 175 68 65 98 | 16,19 19,3 19,16 19,4 19,4 19,9
2 58 | 47 52 77 | 4,9 9,0 9,3 9,4
2 102 | 126 106 89 102 | 9,10 9,15 9,15 10,4 10,9
2 168 | 167 122 118 173 | 16,19 16,19 19,10 19,10 19,16
2 138 | 52 121 182 148 77 | 10,15 15,3 15,10 10,21 10,16 15,4
2 141 | 130 33 135 | 10,15 10,15 15,0 15,10
2 103 | 104 105 92 116 | 10,15 10,15 10,15 15,4 15,10
2 156 | 67 153 170 | 16,19 19,4 19,15 19,16
2 145 | 113 90 114 94 | 10,15 10,15 15,4 15,10 15,4
2 171 | 52 170 166 133 126 | 16,19 19,3 19,16 19,16 19,10 19,10
2 123 | 91 126 171 | 10,15 15,4 15,10 10,19
2 63 | 46 77 65 | 4,9 9,0 9,4 9,4
2 62 | 57 91 176 | 4,9 9,3 9,4 4,20
2 59 | 53 67 130 | 4,9 9,3 9,4 4,15
2 182 | 187 119 115 186 | 20,21 20,27 21,10 21,10 21,20
2 97 | 146 51 102 37 88 | 9,10 9,15 10,0 10,9 10,0 10,4
2 157 | 134 87 49 160 | 16,19 19,10 19,4 19,0 19,16
2 155 | 119 166 180 153 | 16,19 19,10 19,16 16,20 19,15
2 105 | 108 93 108 | 10,15 10,15 15,4 15,10
2 160 | 168 124 162 115 | 16,19 16,19 19,10 19,16 19,10
2 109 | 121 84 72 112 38 | 10,15 10,15 15,4 15,4 15,10 15,0
2 62 | 55 33 70 | 4,9 9,3 9,0 9,4
2 165 | 32 160 46 99 | 16,19 19,0 19,16 19,0 19,9
2 166 | 164 61 169 | 16,19 16,19 19,4 19,16
2 163 | 120 176 114 161 | 16,19 19,10 16,20 19,10 19,16
2 60 | 184 102 50 75 | 4,9 4,21 4,10 9,0 9,4
2 168 | 190 114 163 | 16,19 16,27 19,10 19,16
2 107 | 102 100 107 60 63 | 10,15 15,9 15,9 15,10 15,4 15,4
2 56 | 42 93 104 82 | 3,4 4,0 3,9 3,15 3,9
2 76 | 71 91 177 30 | 4,9 4,9 4,9 4,20 9,0
2 50 | 137 56 168 | 0,3 0,15 0,4 0,19
2 74 | 38 | 4,9 9,0
2 77 | 191 150 161 67 115 | 4,9 4,27 4,16 4,19 4,9 4,15
2 101 | 106 95 | 9,10 9,15 10,4
2 43 | 48 176 | 0,3 0,3 0,20
2 98 | 87 129 | 9,10 10,4 9,15
2 81 | 125 87 90 57 51 | 4,9 4,15 4,9 4,9 9,3 9,0
2 85 | 69 | 4,9 4,9
2 75 | 66 63 130 | 4,9 4,9 4,9 4,15
2 81 | 121 80 | 4,9 4,15 4,9
2 75 | 76 | 4,9 4,9
2 171 | 146 58 41 | 16,19 19,10 19,4 19,0
2 182 | 182 187 | 20,21 20,21 20,27
2 99 | 136 | 9,10 9,15
1 175 | 50 85 38 175 | 18,18 18,2 18,7 18,1 18,18
1 87 | 72 95 103 87 | 7,7 7,5 7,8 7,10 7,7
1 162 | 159 157 63 154 101 | 17,17 17,16 17,16 17,4 17,15 17,9
1 140 | 66 | 14,14 14,5
1 182 | 170 98 | 20,20 20,18 20,9
1 65 | 66 141 97 50 58 | 5,5 5,5 5,14 5,9 5,2 5,4
3 140 | 186 187 149 149 72 | 0,47 0,47 0,47 0,47 0,47 0,47
3 44 | 160 | 0,47 0,47
3 125 | 134 105 140 | 0,47 0,47 0,47 0,47
3 72 | 44 190 | 0,47 0,47 0,47
"""
  ## Hold what random drags marked in `g`, where pointer stops several times on its way.
  ##   Each row gives count of presses and place of first one across, then each stop.
  ##     Last comes where marks began and where caret stood, after last press and after each stop.

const PLACES*: seq[(float, float, float, int, int, int, int, int)] = @[
    (1.0, 13.0, 24.0, 37, 71, 23, 72, 41), (1.0, 13.0, 27.0, 39, 71, 25, 72, 43),
    (1.0, 13.0, 40.0, 45, 71, 31, 72, 49), (1.0, 14.0, 24.0, 37, 74, 23, 75, 42),
    (1.0, 14.0, 27.0, 38, 74, 24, 75, 43), (1.0, 14.0, 40.0, 45, 74, 31, 75, 50),
    (1.0, 16.0, 24.0, 38, 81, 21, 82, 43), (1.0, 16.0, 27.0, 40, 81, 23, 82, 45),
    (1.0, 16.0, 40.0, 46, 81, 29, 82, 51), (1.0, 18.0, 24.0, 38, 88, 20, 89, 44),
    (1.0, 18.0, 27.0, 40, 88, 22, 89, 46), (1.0, 18.0, 40.0, 46, 88, 28, 89, 52),
    (1.25, 13.0, 24.0, 46, 89, 29, 90, 51), (1.25, 13.0, 27.0, 48, 89, 31, 90, 53),
    (1.25, 13.0, 40.0, 56, 89, 39, 90, 61), (1.25, 14.0, 24.0, 46, 93, 28, 94, 52),
    (1.25, 14.0, 27.0, 48, 93, 30, 94, 54), (1.25, 14.0, 40.0, 56, 93, 38, 94, 62),
    (1.25, 16.0, 24.0, 48, 101, 27, 102, 54), (1.25, 16.0, 27.0, 49, 101, 28, 102, 55),
    (1.25, 16.0, 40.0, 58, 101, 37, 102, 64), (1.25, 18.0, 24.0, 49, 109, 25, 110, 55),
    (1.25, 18.0, 27.0, 50, 109, 26, 110, 57), (1.25, 18.0, 40.0, 59, 109, 35, 110, 66),
    (1.5, 13.0, 24.0, 56, 106, 35, 108, 62), (1.5, 13.0, 27.0, 58, 106, 37, 108, 64),
    (1.5, 13.0, 40.0, 68, 106, 47, 108, 74), (1.5, 14.0, 24.0, 55, 111, 34, 113, 62),
    (1.5, 14.0, 27.0, 57, 111, 36, 113, 64), (1.5, 14.0, 40.0, 67, 111, 46, 113, 74),
    (1.5, 16.0, 24.0, 57, 121, 32, 123, 65), (1.5, 16.0, 27.0, 59, 121, 34, 123, 67),
    (1.5, 16.0, 40.0, 69, 121, 44, 123, 77), (1.5, 18.0, 24.0, 59, 131, 30, 133, 66),
    (1.5, 18.0, 27.0, 61, 131, 32, 133, 69), (1.5, 18.0, 40.0, 71, 131, 42, 133, 79),
    (2.0, 13.0, 24.0, 74, 142, 46, 144, 82), (2.0, 13.0, 27.0, 77, 142, 49, 144, 85),
    (2.0, 13.0, 40.0, 90, 142, 62, 144, 98), (2.0, 14.0, 24.0, 74, 148, 45, 150, 83),
    (2.0, 14.0, 27.0, 77, 148, 48, 150, 86), (2.0, 14.0, 40.0, 90, 148, 61, 150, 99),
    (2.0, 16.0, 24.0, 76, 162, 43, 164, 86), (2.0, 16.0, 27.0, 79, 162, 46, 164, 89),
    (2.0, 16.0, 40.0, 92, 162, 59, 164, 102), (2.0, 18.0, 24.0, 78, 175, 40, 177, 88),
    (2.0, 18.0, 27.0, 81, 175, 43, 177, 92), (2.0, 18.0, 40.0, 94, 175, 56, 177, 105),
    (3.0, 13.0, 24.0, 111, 213, 70, 216, 123), (3.0, 13.0, 27.0, 115, 213, 74, 216, 127),
    (3.0, 13.0, 40.0, 135, 213, 94, 216, 147), (3.0, 14.0, 24.0, 112, 223, 68, 226, 125),
    (3.0, 14.0, 27.0, 116, 223, 72, 226, 129), (3.0, 14.0, 40.0, 136, 223, 92, 226, 149),
    (3.0, 16.0, 24.0, 114, 243, 64, 246, 129), (3.0, 16.0, 27.0, 118, 243, 68, 246, 133),
    (3.0, 16.0, 40.0, 138, 243, 88, 246, 153), (3.0, 18.0, 24.0, 117, 263, 60, 266, 132),
    (3.0, 18.0, 27.0, 122, 263, 64, 266, 138), (3.0, 18.0, 40.0, 141, 263, 83, 266, 157),
  ]
  ## Hold where page put text and caret of field, in pixels of screen, 2027-01-01.
  ##   Each row gives scale of screen, size of letters and height of field. Then come line that
  ##       letters stand on, and left, top, right and foot of caret before sixth letter.
  ##     Field stands 20 from left and top of page, and holds `THHHEEEHH`.
  ##   Chromium ran on screen of that scale itself, by `--force-device-scale-factor`.
#!fix on
