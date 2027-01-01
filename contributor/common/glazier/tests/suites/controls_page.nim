## Keep what page of Chromium 159 on Linux left after each act of person, 2027-01-01.
##   Page holds view of 600 by 400 pixels under these, which `test_controls.nim` lays out alike:
##     `a`, `b`, `s1`, `s2` and `p1` are buttons, `d` is grey one, `l` is link, `t` is tick.
##     `n` is name that takes clicks alone, `S` and `I` scroll, and `P` is sheet over some.
##   Acts are random, with Playwright as hand. Runs of mouse and of finger stand apart.
##     Each run opens with its hand. Each line gives act, and state once page stood still:
##         held, over, focus, ring, what act pressed, and tops of `S` and `I` in pixels.
##   Second page holds nine small controls that stand close, and `TAPS_PAGE` what finger pressed.
##     `k1` to `k3` are ticks, `l` is link, `g` is grey and `n` is name.
##     Sheet `z` covers part of button `u`.
##   Third page holds one button in part 100 pixels high, and `TOPS_PAGE` where Tab left that part.
##   Fourth page holds part that cuts its rows, and `TAPS_CUT_PAGE` what finger at edge pressed.
##   Not covered: Space held while button of mouse is down, since page presses both at once then.

#!fix off
const ACTS_PAGE* = """
# mouse
move 590 390 | - v - - - 0 0
strike Space | - v - - - 0 0
key Tab | - v v v - 0 0
lift Space | - v v v - 0 0
move 67 267 | - - v v - 0 0
key Shift+Tab | - - p1 p1 - 0 0
move 370 45 | - s1 p1 p1 - 0 0
down left | s1 s1 s1 - - 0 0
up left | - s1 s1 - s1 0 0
strike Space | s1 s1 s1 s1 - 0 0
key End | s1 - s1 s1 - 700 0
wheel -120 | s1 s2 s1 s1 - 580 0
key Enter | - s2 s1 s1 s1 580 0
lift Space | - s2 s1 s1 - 580 0
key KeyB | - s2 s1 s1 - 580 0
move 70 115 | - b s1 s1 - 580 0
disable | - b s1 s1 - 580 0
key Tab | - b I I - 10 0
move 63 162 | - d I I - 10 0
down left | d d - - - 10 0
key KeyB | d d - - - 10 0
key Enter | d d - - - 10 0
key Tab | d d l l - 10 0
key Shift+Tab | d d b b - 10 0
move 326 107 | d - b b - 10 0
move 370 45 | d s1 b b - 10 0
move 40 235 | d t b b - 10 0
key Tab | d t l l - 10 0
move 360 147 | d - l l - 10 0
key Tab | d - t t - 10 0
key End | d - t t - 10 0
key Tab | d - s1 s1 - 10 0
key Shift+Tab | d - t t - 10 0
move 262 228 | d v t t - 10 0
move 40 235 | d t t t - 10 0
key Enter | d t t t - 10 0
key Enter | d t t t - 10 0
move 449 247 | d v t t - 10 0
move 175 309 | d v t t - 10 0
down right | d v v - - 10 0
# mouse
move 590 390 | - v - - - 0 0
key Shift+Tab | - v p1 p1 - 0 0
strike Space | p1 v p1 p1 - 0 0
move 40 235 | p1 t p1 p1 - 0 0
key Enter | - t p1 p1 p1 0 0
move 74 150 | - d p1 p1 - 0 0
move 70 155 | - d p1 p1 - 0 0
key Shift+Tab | - d s2 s2 - 515 0
move 490 200 | - - s2 s2 - 515 0
move 267 317 | - v s2 s2 - 515 0
move 93 36 | - a s2 s2 - 515 0
key ArrowDown | - a s2 s2 - 555 0
wheel 240 | - a s2 s2 - 555 0
move 5 46 | - v s2 s2 - 555 0
key Shift+Tab | - v I I - 10 0
move 180 136 | - v I I - 10 0
move 174 130 | - v I I - 10 0
key Tab | - v s2 s2 - 515 0
wheel 240 | - v s2 s2 - 515 0
wheel 120 | - v s2 s2 - 515 0
remove | - v s2 s2 - 515 0
key Tab | - v p1 p1 - 515 0
key Shift | - v p1 p1 - 515 0
key Home | - v p1 p1 - 515 0
key Home | - v p1 p1 - 515 0
lift Space | - v p1 p1 - 515 0
key Tab | - v v v - 515 0
key ArrowDown | - v v v - 515 0
key Tab | - v a a - 515 0
move 368 158 | - - a a - 515 0
move 70 75 | - n a a - 515 0
wheel 120 | - n a a - 515 0
move 250 300 | - v a a - 515 0
strike Space | a v a a - 515 0
key Shift | a v a a - 515 0
lift Space | - v a a a 515 0
move 370 45 | - - a a - 515 0
down left | - - - - - 515 0
up left | - - - - - 515 0
key Shift | - - - - - 515 0
# mouse
move 590 390 | - v - - - 0 0
down left | v v v - - 0 0
move 40 195 | v l v - - 0 0
move 70 35 | v a v - - 0 0
move 99 312 | v v v - - 0 0
key ArrowDown | v v v v - 0 0
move 493 74 | v - v v - 0 0
up left | - - v v - 0 0
wheel -120 | - - v v - 0 0
key ArrowUp | - - v v - 0 0
move 40 195 | - l v v - 0 0
key Tab | - l a a - 0 0
key End | - l a a - 0 0
key Shift | - l a a - 0 0
move 433 40 | - - a a - 0 0
key Shift+Tab | - - v v - 0 0
move 70 115 | - b v v - 0 0
key ArrowUp | - b v v - 0 0
move 170 280 | - - v v - 0 0
key Shift | - - v v - 0 0
down left | - - - - - 0 0
remove | - - - - - 0 0
key Tab | - - p1 p1 - 0 0
move 71 251 | - - p1 p1 - 0 0
up left | - - p1 p1 P 0 0
restore | - - p1 p1 - 0 0
down left | - - - - - 0 0
up left | - - - - P 0 0
down left | - - - - - 0 0
move 487 310 | - v - - - 0 0
key Enter | - v - - - 0 0
wheel 120 | - v - - - 0 0
remove | - v - - - 0 0
key KeyB | - v - - - 0 0
move 70 155 | - d - - - 0 0
up left | - d - - - 0 0
restore | - d - - - 0 0
key Shift+Tab | - d s2 s2 - 515 0
move 120 215 | - p1 s2 s2 - 515 0
key Shift+Tab | - p1 I I - 10 0
# finger
strike Space | - - - - - 0 0
tap 133 12 | v v v - v 0 0
tap 368 31 | s1 s1 s1 - s1 0 0
key Shift+Tab | - s1 t t - 0 0
tap 70 35 | a a a - a 0 0
lift Space | - a a - - 0 0
tap 70 35 | a a a - a 0 0
slide 490 180 80 | - a a - - 85 0
key End | - a a a - 85 0
slide 490 180 80 | - a a a - 170 0
tap 70 75 | n n - - n 170 0
slide 490 180 80 | - n - - - 255 0
strike Space | - n - - - 255 0
key Shift+Tab | - n a a - 255 0
key ArrowUp | - n a a - 255 0
lift Space | - n a a - 255 0
key Shift+Tab | - n v v - 255 0
strike Space | - n v v - 255 0
remove | - n v v - 255 0
lift Space | - n v v - 255 0
slide 490 180 120 | - n v v - 300 0
tap 438 100 | - - - - - 300 0
restore | - - - - - 300 0
key Shift+Tab | - - t t - 300 0
slide 490 180 120 | - - t t - 345 0
tap 373 104 | - - - - - 345 0
key Tab | - - s1 s1 - 0 0
key Tab | - - I I - 0 0
tap 123 22 | v v v - v 0 0
remove | - v v - - 0 0
slide 490 180 120 | - v v - - 45 0
strike Space | - v v v - 45 0
slide 490 180 120 | - v v v - 90 0
slide 490 180 170 | - - - - - 90 0
key End | - - - - - 700 0
restore | - - - - - 700 0
slide 490 180 80 | - - - - - 700 0
tap 222 215 | v v v - v 700 0
tap 40 195 | l l l - l 700 0
tap 170 280 | - - - - P 700 0
# mouse
move 590 390 | - v - - - 0 0
key ArrowUp | - v - - - 0 0
move 170 280 | - - - - - 0 0
wheel 240 | - - - - - 0 0
remove | - - - - - 0 0
wheel 120 | - - - - - 0 0
move 170 280 | - - - - - 0 0
key Tab | - - v v - 0 0
strike Space | - - v v - 0 0
move 250 300 | - v v v - 0 0
move 459 170 | - - v v - 0 0
lift Space | - - v v - 0 0
move 164 45 | - v v v - 0 0
move 270 152 | - v v v - 0 0
key ArrowUp | - v v v - 0 0
down left | v v v v - 0 0
wheel -120 | v v v v - 0 0
down right | v v v v - 0 0
move 66 158 | - d v v - 0 0
move 70 115 | - v v v - 0 0
key Shift+Tab | - v p1 p1 - 0 0
up right | - v p1 p1 - 0 0
key End | - v p1 p1 - 0 0
wheel 120 | - v p1 p1 - 0 0
up left | - v p1 p1 - 0 0
strike Space | p1 v p1 p1 - 0 0
key Shift+Tab | - v s2 s2 - 515 0
key Tab | - v p1 p1 - 515 0
key Tab | - v v v - 515 0
move 430 130 | - - v v - 515 0
lift Space | - - v v - 515 0
move 349 8 | - v v v - 515 0
move 250 300 | - v v v - 515 0
strike Space | - v v v - 515 0
move 70 115 | - v v v - 515 0
move 70 48 | - a v v - 515 0
wheel 120 | - a v v - 515 0
move 70 75 | - n v v - 515 0
move 40 195 | - l v v - 515 0
key Enter | - l v v - 515 0
# mouse
move 590 390 | - v - - - 0 0
move 170 280 | - - - - - 0 0
down left | - - - - - 0 0
key Shift+Tab | - - s2 s2 - 515 0
up left | - - s2 s2 P 515 0
key Shift+Tab | - - I I - 10 0
down left | - - - - - 10 0
key Home | - - - - - 10 0
key Tab | - - p1 p1 - 10 0
move 66 0 | - v p1 p1 - 10 0
key Enter | - v p1 p1 p1 10 0
disable | - v p1 p1 - 10 0
key Shift+Tab | - v s2 s2 - 515 0
move 520 191 | - v s2 s2 - 515 0
up left | - v s2 s2 - 515 0
down left | v v v - - 515 0
up left | - v v - v 515 0
strike Space | - v v v - 515 0
move 471 119 | - - v v - 515 0
lift Space | - - v v - 515 0
down left | - - - - - 515 0
up left | - - - - - 515 0
key Tab | - - s1 s1 - 0 0
key Tab | - - I I - 0 0
move 120 215 | - p1 I I - 0 0
remove | - p1 I I - 0 0
move 158 71 | - v I I - 0 0
key Enter | - v I I - 0 0
down left | v v v - - 0 0
move 117 36 | v a v - - 0 0
key PageDown | v a v v - 0 0
up left | - a v v - 0 0
restore | - a v v - 0 0
key Shift+Tab | - a p1 p1 - 0 0
key Home | - a p1 p1 - 0 0
key Tab | - a v v - 0 0
key Tab | - a b b - 0 0
strike Space | b a b b - 0 0
move 7 180 | b v b b - 0 0
move 404 73 | b - b b - 0 0
# mouse
move 590 390 | - v - - - 0 0
key Enter | - v - - - 0 0
key Shift+Tab | - v p1 p1 - 0 0
strike Space | p1 v p1 p1 - 0 0
wheel 120 | p1 v p1 p1 - 0 0
key ArrowUp | p1 v p1 p1 - 0 0
move 250 300 | p1 v p1 p1 - 0 0
move 430 130 | p1 - p1 p1 - 0 0
move 33 121 | p1 b p1 p1 - 0 0
lift Space | - b p1 p1 p1 0 0
key PageDown | - b p1 p1 - 0 0
strike Space | p1 b p1 p1 - 0 0
move 271 225 | p1 v p1 p1 - 0 0
move 214 308 | p1 v p1 p1 - 0 0
wheel 240 | p1 v p1 p1 - 0 0
move 391 169 | p1 - p1 p1 - 0 0
move 190 247 | p1 v p1 p1 - 0 0
key Shift+Tab | - v s2 s2 - 515 0
key Shift+Tab | - v I I - 10 0
key Shift+Tab | - v s1 s1 - 10 0
key Tab | - v I I - 10 0
move 70 155 | - d I I - 10 0
key End | - d I I - 10 100
key ArrowDown | - d I I - 50 100
move 70 115 | - b I I - 50 100
lift Space | - b I I - 50 100
move 370 45 | - - I I - 50 100
key PageDown | - - I I - 225 100
move 281 77 | - v I I - 225 100
move 453 172 | - - I I - 225 100
disable | - - I I - 225 100
enable | - - I I - 225 100
remove | - - I I - 225 100
key Tab | - - s2 s2 - 515 100
key Tab | - - p1 p1 - 515 100
key Tab | - - v v - 515 100
key Tab | - - a a - 515 100
down left | - - - - - 515 100
key Shift+Tab | - - t t - 515 100
key Tab | - - s1 s1 - 0 100
# finger
tap 70 48 | a a a - a 0 0
tap 12 167 | v v v - v 0 0
tap 70 155 | d d - - - 0 0
key Tab | - d l l - 0 0
tap 250 300 | v v v - v 0 0
tap 70 75 | n n - - n 0 0
tap 170 280 | - - - - P 0 0
tap 174 147 | v v v - v 0 0
slide 490 180 170 | - - - - - 0 0
tap 258 134 | v v v - v 0 0
tap 70 75 | n n - - n 0 0
strike Space | - n - - - 0 0
tap 430 130 | - - - - - 0 0
key PageDown | - - - - - 0 87
tap 70 155 | d d - - - 0 87
tap 346 307 | v v v - v 0 87
slide 490 180 120 | - v v - - 45 87
key Tab | - v a a - 45 87
tap 526 221 | v v v - v 45 87
tap 418 306 | v v v - v 45 87
tap 518 305 | v v v - v 45 87
tap 70 115 | b b b - b 45 87
disable | - b b - - 45 87
key KeyB | - b b b - 45 87
slide 490 180 80 | - b b b - 130 87
tap 70 155 | d d - - - 130 87
tap 70 35 | a a - - - 130 87
slide 490 180 120 | - a - - - 175 87
tap 443 274 | v v v - v 175 87
tap 120 215 | p1 p1 p1 - p1 175 87
key Tab | - p1 v v - 175 87
slide 490 180 80 | - p1 v v - 260 87
slide 490 180 80 | - p1 v v - 345 87
tap 70 48 | a a - - - 345 87
tap 86 205 | p1 p1 p1 - p1 345 87
key Tab | - p1 v v - 345 87
key KeyB | - p1 v v - 345 87
slide 490 180 120 | - p1 v v - 390 87
tap 331 33 | - - - - - 390 87
key Shift+Tab | - - t t - 390 87
# mouse
move 590 390 | - v - - - 0 0
strike Space | - v - - - 0 0
wheel 240 | - v - - - 0 0
move 340 95 | - - - - - 0 0
move 309 196 | - - - - - 0 0
move 70 35 | - a - - - 0 0
move 478 229 | - v - - - 0 0
move 250 300 | - v - - - 0 0
key End | - v - - - 0 0
key PageDown | - v - - - 0 0
key KeyB | - v - - - 0 0
lift Space | - v - - - 0 0
move 430 130 | - - - - - 0 0
key PageDown | - - - - - 0 0
down left | - - - - - 0 0
key Tab | - - s2 s2 - 515 0
move 302 208 | - - s2 s2 - 515 0
key Tab | - - p1 p1 - 515 0
key Tab | - - v v - 515 0
move 308 294 | - v v v - 515 0
key Enter | - v v v - 515 0
remove | - v v v - 515 0
up left | - v v v - 515 0
strike Space | - v v v - 515 0
key Tab | - v a a - 515 0
disable | - v - - - 515 0
move 464 44 | - - - - - 515 0
move 133 218 | - p1 - - - 515 0
move 70 75 | - n - - - 515 0
move 40 195 | - l - - - 515 0
key Enter | - l - - - 515 0
move 490 200 | - - - - - 515 0
move 363 290 | - v - - - 515 0
move 58 230 | - t - - - 515 0
key Enter | - t - - - 515 0
lift Space | - t - - - 515 0
key Tab | - t l l - 515 0
key Enter | - t l l l 515 0
key Enter | - t l l l 515 0
down left | t t t - - 515 0
# mouse
move 590 390 | - v - - - 0 0
key Tab | - v v v - 0 0
move 7 55 | - v v v - 0 0
move 203 227 | - v v v - 0 0
move 416 72 | - - v v - 0 0
move 37 174 | - v v v - 0 0
down right | - v v v - 0 0
move 370 45 | - s1 v v - 0 0
up right | - s1 v v - 0 0
move 250 300 | - v v v - 0 0
down left | v v v v - 0 0
wheel -120 | v v v v - 0 0
remove | v v v v - 0 0
wheel -120 | v v v v - 0 0
up left | - v v v v 0 0
move 70 48 | - a v v - 0 0
down left | a a a - - 0 0
move 224 159 | a v a - - 0 0
up left | - v a - - 0 0
move 419 204 | - - a - - 0 0
strike Space | a - a a - 0 0
key Enter | - - a a a 0 0
move 399 6 | - v a a - 0 0
key Tab | - v l l - 0 0
key Tab | - v t t - 0 0
move 170 280 | - - t t - 0 0
move 70 48 | - a t t - 0 0
move 120 215 | - p1 t t - 0 0
key Tab | - p1 s1 s1 - 0 0
key Shift+Tab | - p1 t t - 0 0
move 432 55 | - - t t - 0 0
move 40 195 | - l t t - 0 0
move 304 278 | - v t t - 0 0
move 250 300 | - v t t - 0 0
key Tab | - v s1 s1 - 0 0
lift Space | - v s1 s1 - 0 0
move 370 45 | - s1 s1 s1 - 0 0
move 25 22 | - a s1 s1 - 0 0
down left | a a a - - 0 0
key Shift+Tab | - a v v - 0 0
# mouse
move 590 390 | - v - - - 0 0
move 214 71 | - v - - - 0 0
wheel 240 | - v - - - 0 0
key Shift+Tab | - v p1 p1 - 0 0
wheel 120 | - v p1 p1 - 0 0
down left | v v v - - 0 0
key PageDown | v v v v - 0 0
key Enter | v v v v - 0 0
key Enter | v v v v - 0 0
move 70 115 | v b v v - 0 0
up left | - b v v - 0 0
key Tab | - b a a - 0 0
key Shift+Tab | - b v v - 0 0
remove | - v v v - 0 0
down left | v v v v - 0 0
up left | - v v v v 0 0
down right | - v v v - 0 0
up right | - v v v - 0 0
key Tab | - v a a - 0 0
key End | - v a a - 0 0
key Tab | - v l l - 0 0
key Enter | - v l l l 0 0
move 70 75 | - n l l - 0 0
wheel 120 | - n l l - 0 0
down left | n n - - - 0 0
move 70 48 | n a - - - 0 0
move 70 48 | n a - - - 0 0
key Tab | n a l l - 0 0
move 70 75 | n n l l - 0 0
key Tab | n n t t - 0 0
wheel 120 | n n t t - 0 0
move 40 195 | n l t t - 0 0
key Shift+Tab | n l l l - 0 0
key Enter | n l l l l 0 0
move 70 75 | n n l l - 0 0
move 314 119 | n - l l - 0 0
key Home | n - l l - 0 0
key Enter | n - l l l 0 0
up left | - - l l - 0 0
key Tab | - - t t - 0 0
# finger
slide 490 180 170 | - - - - - 0 0
tap 503 264 | v v v - v 0 0
key Shift+Tab | - v p1 p1 - 0 0
tap 210 28 | v v v - v 0 0
tap 4 157 | v v v - v 0 0
tap 394 89 | - - - - - 0 0
tap 28 311 | v v v - v 0 0
tap 309 98 | - - - - - 0 0
slide 490 180 170 | - - - - - 0 0
tap 250 300 | v v v - v 0 0
strike Space | - v v v - 0 0
lift Space | - v v v - 0 0
key Enter | - v v v - 0 0
key Shift+Tab | - v p1 p1 - 0 0
tap 430 130 | - - - - - 0 0
tap 502 71 | v v v - v 0 0
key Enter | - v v v - 0 0
tap 252 37 | v v v v v 0 0
strike Space | - v v v - 0 0
tap 244 141 | v v v v v 0 0
tap 490 200 | - - - - - 0 0
tap 70 115 | b b b - b 0 0
disable | - b b - - 0 0
key PageUp | - b b b - 0 0
key Tab | - b l l - 0 0
tap 387 82 | - - - - - 0 0
lift Space | - - - - - 0 0
remove | - - - - - 0 0
tap 75 100 | v v v - v 0 0
tap 246 314 | v v v - v 0 0
tap 163 1 | v v v - v 0 0
strike Space | - v v v - 0 0
key Shift | - v v v - 0 0
lift Space | - v v v - 0 0
slide 490 180 120 | - v v v - 45 0
strike Space | - v v v - 45 0
tap 304 177 | - - - - - 45 0
tap 128 100 | v v v - v 45 0
restore | - v v - - 45 0
tap 70 115 | b b b - b 45 0
# mouse
move 590 390 | - v - - - 0 0
key Tab | - v v v - 0 0
wheel -360 | - v v v - 0 0
move 170 280 | - - v v - 0 0
move 14 131 | - v v v - 0 0
move 250 300 | - v v v - 0 0
down left | v v v v - 0 0
key ArrowUp | v v v v - 0 0
move 40 195 | v l v v - 0 0
disable | v l v v - 0 0
key ArrowDown | v l v v - 0 0
key Tab | v l b b - 0 0
key Tab | v l l l - 0 0
move 120 215 | v p1 l l - 0 0
key Tab | v p1 t t - 0 0
move 39 151 | v d t t - 0 0
key Enter | v d t t - 0 0
up left | - d t t - 0 0
key Tab | - d s1 s1 - 0 0
move 237 3 | - v s1 s1 - 0 0
move 70 35 | - a s1 s1 - 0 0
key Tab | - a I I - 0 0
key Shift+Tab | - a s1 s1 - 0 0
down left | a a - - - 0 0
move 342 200 | a - - - - 0 0
move 490 200 | a - - - - 0 0
key Tab | a - b b - 0 0
move 170 280 | a - b b - 0 0
key Enter | a - b b b 0 0
wheel 240 | a - b b - 0 0
key Shift+Tab | a - v v - 0 0
up left | - - v v - 0 0
down left | - - - - - 0 0
move 70 48 | - a - - - 0 0
move 70 48 | - a - - - 0 0
up left | - a - - - 0 0
key Shift+Tab | - a s2 s2 - 515 0
key Tab | - a p1 p1 - 515 0
move 430 130 | - - p1 p1 - 515 0
key End | - - p1 p1 - 515 0
# mouse
move 590 390 | - v - - - 0 0
down left | v v v - - 0 0
key Shift+Tab | v v p1 p1 - 0 0
key Tab | v v v v - 0 0
up left | - v v v v 0 0
wheel 240 | - v v v - 0 0
move 250 300 | - v v v - 0 0
strike Space | - v v v - 0 0
key Tab | - v a a - 0 0
move 370 45 | - s1 a a - 0 0
key KeyB | - s1 a a - 0 0
lift Space | - s1 a a - 0 0
remove | - s1 a a - 0 0
down left | s1 s1 s1 - - 0 0
move 304 147 | s1 - s1 - - 0 0
restore | s1 - s1 - - 0 0
up left | - - s1 - - 0 0
key Tab | - - I I - 0 0
move 120 215 | - p1 I I - 0 0
move 383 52 | - s1 I I - 0 0
move 490 200 | - - I I - 0 0
move 65 56 | - v I I - 0 0
remove | - v I I - 0 0
down left | v v v - - 0 0
move 188 7 | v v v - - 0 0
key Tab | v v a a - 0 0
up left | - v a a v 0 0
strike Space | a v a a - 0 0
key Shift+Tab | - v v v - 0 0
lift Space | - v v v - 0 0
key Enter | - v v v - 0 0
key Tab | - v a a - 0 0
key Tab | - v l l - 0 0
move 64 102 | - v l l - 0 0
down left | v v v - - 0 0
move 370 45 | v s1 v - - 0 0
up left | - s1 v - - 0 0
down left | s1 s1 s1 - - 0 0
move 389 223 | s1 v s1 - - 0 0
up left | - v s1 - - 0 0
# mouse
move 590 390 | - v - - - 0 0
key Tab | - v v v - 0 0
wheel -360 | - v v v - 0 0
key Tab | - v a a - 0 0
move 250 300 | - v a a - 0 0
key Shift+Tab | - v v v - 0 0
key Tab | - v a a - 0 0
move 470 219 | - - a a - 0 0
key Tab | - - b b - 0 0
key Enter | - - b b b 0 0
wheel 240 | - - b b - 240 0
key Enter | - - b b b 240 0
strike Space | b - b b - 240 0
move 430 130 | b - b b - 240 0
move 242 312 | b v b b - 240 0
key Tab | - v l l - 240 0
key Tab | - v t t - 240 0
wheel -360 | - v t t - 240 0
move 70 48 | - a t t - 240 0
lift Space | - a t t - 240 0
strike Space | t a t t - 240 0
key Shift+Tab | - a l l - 240 0
move 4 274 | - v l l - 240 0
key Tab | - v t t - 240 0
move 489 130 | - - t t - 240 0
move 389 188 | - - t t - 240 0
key End | - - t t - 240 0
move 65 93 | - v t t - 240 0
key Tab | - v s1 s1 - 0 0
key End | - v s1 s1 - 700 0
wheel 120 | - v s1 s1 - 700 0
key Tab | - v I I - 10 0
key PageDown | - v I I - 10 87
key Tab | - v s2 s2 - 515 87
key Shift+Tab | - v I I - 10 87
key Tab | - v s2 s2 - 515 87
wheel -120 | - v s2 s2 - 515 87
key End | - v s2 s2 - 700 87
move 385 205 | - - s2 s2 - 700 87
disable | - - s2 s2 - 700 87
# finger
key Tab | - - v v - 0 0
slide 490 180 170 | - - - - - 0 0
tap 204 282 | v v v - v 0 0
tap 40 235 | t t t - t 0 0
tap 60 105 | b b b - b 0 0
tap 70 155 | d d - - - 0 0
disable | - d - - - 0 0
strike Space | - d - - - 0 0
tap 312 115 | - - - - - 0 0
tap 386 88 | - - - - - 0 0
key Enter | - - - - - 0 0
tap 92 316 | v v v - v 0 0
tap 372 188 | - - - - - 0 0
lift Space | - - - - - 0 0
tap 70 115 | b b b - b 0 0
tap 373 52 | s1 s1 s1 - s1 0 0
tap 250 300 | v v v - v 0 0
key ArrowDown | - v v v - 0 0
key Enter | - v v v - 0 0
slide 490 180 170 | - - - - - 0 0
slide 490 180 80 | - - - - - 85 0
slide 490 180 80 | - - - - - 170 0
tap 430 130 | - - - - - 170 0
tap 70 48 | a a - - - 170 0
strike Space | - a - - - 170 0
tap 430 130 | - - - - - 170 0
tap 227 305 | v v v - v 170 0
tap 370 45 | - - - - - 170 0
tap 271 174 | v v v - v 170 0
key Enter | - v v v - 170 0
tap 457 60 | - - - - - 170 0
tap 170 280 | - - - - P 170 0
remove | - - - - - 170 0
key Shift+Tab | - - s2 s2 - 515 0
tap 120 215 | p1 p1 p1 - p1 515 0
key PageDown | - p1 p1 p1 - 515 0
slide 490 180 170 | - - - - - 515 0
tap 490 200 | - - - - - 515 0
tap 40 166 | d d - - - 515 0
tap 482 195 | - - - - - 515 0
# mouse
move 590 390 | - v - - - 0 0
move 120 215 | - p1 - - - 0 0
move 20 220 | - t - - - 0 0
remove | - t - - - 0 0
down left | t t t - - 0 0
move 70 35 | t a t - - 0 0
wheel -360 | t a t - - 0 0
move 70 115 | t v t - - 0 0
disable | t v t - - 0 0
up left | - v t - - 0 0
down left | v v v - - 0 0
up left | - v v - v 0 0
key Shift+Tab | - v p1 p1 - 0 0
strike Space | p1 v p1 p1 - 0 0
enable | p1 v p1 p1 - 0 0
move 479 81 | p1 - p1 p1 - 0 0
disable | p1 - p1 p1 - 0 0
move 40 195 | p1 l p1 p1 - 0 0
lift Space | - l p1 p1 p1 0 0
strike Space | p1 l p1 p1 - 0 0
move 52 152 | p1 d p1 p1 - 0 0
lift Space | - d p1 p1 p1 0 0
enable | - d p1 p1 - 0 0
key PageDown | - d p1 p1 - 0 0
key Shift+Tab | - d s2 s2 - 515 0
wheel 120 | - d s2 s2 - 515 0
move 430 130 | - - s2 s2 - 515 0
restore | - - s2 s2 - 515 0
remove | - - s2 s2 - 515 0
down left | - - - - - 515 0
key Shift | - - - - - 515 0
wheel -120 | - - - - - 395 0
disable | - - - - - 395 0
move 363 202 | - - - - - 395 0
move 351 176 | - - - - - 395 0
key Tab | - - s1 s1 - 0 0
up left | - - s1 s1 - 0 0
down left | - - - - - 0 0
key Shift | - - - - - 0 0
up left | - - - - - 0 0
# mouse
move 590 390 | - v - - - 0 0
move 490 200 | - - - - - 0 0
down left | - - - - - 0 0
up left | - - - - - 0 0
move 120 215 | - p1 - - - 0 0
wheel -120 | - p1 - - - 0 0
move 70 75 | - n - - - 0 0
move 203 108 | - v - - - 0 0
move 381 260 | - v - - - 0 0
strike Space | - v - - - 175 0
lift Space | - v - - - 175 0
down left | v v v - - 175 0
up left | - v v - v 175 0
down left | v v v - - 175 0
down right | v v v - - 175 0
move 370 45 | - - v - - 175 0
key Shift+Tab | - - p1 p1 - 175 0
up right | - - p1 p1 - 175 0
key Tab | - - v v - 175 0
move 70 48 | - a v v - 175 0
move 406 47 | - - v v - 175 0
up left | - - v v - 175 0
move 70 75 | - n v v - 175 0
down left | n n - - - 175 0
disable | n n - - - 175 0
key Enter | n n - - - 175 0
move 70 75 | n n - - - 175 0
move 179 129 | n v - - - 175 0
move 54 64 | n n - - - 175 0
key Tab | n n b b - 175 0
key Tab | n n l l - 175 0
move 110 135 | n v l l - 175 0
up left | - v l l - 175 0
wheel 120 | - v l l - 175 0
move 197 70 | - v l l - 175 0
enable | - v l l - 175 0
move 70 155 | - d l l - 175 0
strike Space | - d l l - 175 0
key Shift+Tab | - d b b - 175 0
move 339 67 | - - b b - 175 0
# mouse
move 590 390 | - v - - - 0 0
move 370 45 | - s1 - - - 0 0
down left | s1 s1 s1 - - 0 0
up left | - s1 s1 - s1 0 0
move 319 223 | - v s1 - - 0 0
wheel -120 | - v s1 - - 0 0
remove | - v s1 - - 0 0
move 490 200 | - - s1 - - 0 0
strike Space | s1 - s1 s1 - 0 0
lift Space | - - s1 s1 s1 0 0
key PageDown | - - s1 s1 - 175 0
move 296 170 | - v s1 s1 - 175 0
disable | - v s1 s1 - 175 0
down left | v v v - - 175 0
key Tab | v v l l - 175 0
down right | v v v - - 175 0
move 302 299 | - v v - - 175 0
restore | - v v - - 175 0
move 304 253 | - v v - - 175 0
up left | - v v - v 175 0
up right | - v v - - 175 0
down left | v v v - - 175 0
move 433 212 | v - v - - 175 0
move 70 115 | v b v - - 175 0
key PageDown | v b v v - 175 0
down right | v b b - - 175 0
move 43 13 | - v b - - 175 0
move 2 269 | - v b - - 175 0
move 490 200 | - - b - - 175 0
move 77 1 | - v b - - 175 0
key Shift+Tab | - v v v - 175 0
move 250 300 | - v v v - 175 0
key Shift+Tab | - v p1 p1 - 175 0
wheel 120 | - v p1 p1 - 175 0
key Enter | - v p1 p1 p1 175 0
key Tab | - v v v - 175 0
up right | - v v v - 175 0
up left | - v v v - 175 0
move 381 260 | - v v v - 175 0
down left | v v v v - 175 0
# finger
tap 170 280 | - - - - P 0 0
tap 170 280 | - - - - P 0 0
tap 430 130 | - - - - - 0 0
tap 317 290 | v v v - v 0 0
disable | - v v - - 0 0
slide 490 180 170 | - - - - - 0 0
tap 77 72 | n n - - n 0 0
key End | - n - - - 0 0
tap 70 75 | n n - - n 0 0
strike Space | - n - - - 0 0
tap 40 235 | t t t - t 0 0
tap 250 300 | v v v - v 0 0
tap 11 65 | v v v - v 0 0
tap 358 282 | v v v - v 0 0
tap 176 132 | v v v - v 0 0
tap 295 145 | v v v - v 0 0
tap 16 298 | v v v - v 0 0
tap 70 155 | d d - - - 0 0
enable | - d - - - 0 0
lift Space | - d - - - 0 0
key Tab | - d l l - 0 0
slide 490 180 120 | - d l l - 45 0
key Tab | - d t t - 45 0
tap 370 45 | - - - - - 45 0
tap 170 280 | - - - - P 45 0
tap 70 75 | n n - - n 45 0
tap 305 118 | - - - - - 45 0
tap 70 115 | b b b - b 45 0
tap 430 130 | - - - - - 45 0
tap 40 235 | t t t - t 45 0
strike Space | t t t t - 45 0
tap 132 123 | v v v - v 45 0
tap 474 146 | - - - - - 45 0
key Tab | - - s1 s1 - 0 0
tap 490 200 | - - - - - 0 0
tap 170 280 | - - - - P 0 0
tap 120 215 | p1 p1 p1 - p1 0 0
tap 70 35 | a a a - a 0 0
slide 490 180 120 | - a a - - 45 0
tap 40 235 | t t t - t 45 0
# mouse
move 590 390 | - v - - - 0 0
move 490 200 | - - - - - 0 0
key Tab | - - v v - 0 0
move 40 195 | - l v v - 0 0
key Tab | - l a a - 0 0
move 91 124 | - b a a - 0 0
key Tab | - b b b - 0 0
move 490 200 | - - b b - 0 0
key Shift+Tab | - - a a - 0 0
key Enter | - - a a a 0 0
wheel 240 | - - a a - 240 0
move 40 235 | - t a a - 240 0
down left | t t t - - 240 0
key KeyB | t t t t - 240 0
wheel 120 | t t t t - 240 0
up left | - t t t t 240 0
down left | t t t t - 240 0
key Tab | - t s1 s1 - 0 0
move 370 45 | - s1 s1 s1 - 0 0
key PageDown | - - s1 s1 - 175 0
move 70 75 | - n s1 s1 - 175 0
key End | - n s1 s1 - 700 0
up left | - n s1 s1 - 700 0
move 70 35 | - a s1 s1 - 700 0
down left | a a a - - 700 0
key Shift+Tab | - a v v - 700 0
up left | - a v v a 700 0
down left | a a a - - 700 0
down right | a a a - - 700 0
move 490 200 | - - a - - 700 0
up left | - - a - - 700 0
move 55 79 | - n a - - 700 0
move 392 267 | - v a - - 700 0
move 55 180 | - l a - - 700 0
up right | - l a - - 700 0
key ArrowUp | - l a a - 700 0
remove | - l a a - 700 0
move 70 35 | - a a a - 700 0
strike Space | a a a a - 700 0
wheel -360 | a a a a - 700 0
# mouse
move 590 390 | - v - - - 0 0
down left | v v v - - 0 0
key Tab | v v a a - 0 0
up left | - v a a v 0 0
remove | - v a a - 0 0
key Shift+Tab | - v v v - 0 0
key Enter | - v v v - 0 0
key Tab | - v a a - 0 0
strike Space | a v a a - 0 0
key Enter | - v a a a 0 0
move 471 17 | - v a a - 0 0
disable | - v - - - 0 0
lift Space | - v - - - 0 0
key Home | - v - - - 0 0
move 377 279 | - v - - - 0 0
enable | - v - - - 0 0
move 20 51 | - v - - - 0 0
move 40 195 | - l - - - 0 0
key ArrowDown | - l - - - 0 0
down left | l l l - - 0 0
move 430 130 | l - l - - 0 0
move 493 188 | l - l - - 0 0
wheel -360 | l - l - - 0 0
key Tab | l - t t - 0 0
up left | - - t t - 0 0
strike Space | t - t t - 0 0
lift Space | - - t t t 0 0
strike Space | t - t t - 0 0
move 220 73 | t v t t - 0 0
move 70 48 | t a t t - 0 0
move 250 300 | t v t t - 0 0
move 193 252 | t v t t - 0 0
move 170 280 | t - t t - 0 0
move 430 130 | t - t t - 0 0
disable | t - t t - 0 0
move 348 16 | t v t t - 0 0
move 70 48 | t a t t - 0 0
move 40 195 | t l t t - 0 0
restore | t l t t - 0 0
enable | t l t t - 0 0
# mouse
move 590 390 | - v - - - 0 0
down left | v v v - - 0 0
move 70 48 | v a v - - 0 0
up left | - a v - - 0 0
move 70 75 | - n v - - 0 0
down left | n n - - - 0 0
move 70 48 | n a - - - 0 0
wheel 240 | n a - - - 0 0
key Tab | n a b b - 0 0
key Tab | n a l l - 0 0
down right | n a a - - 0 0
up right | - a a - - 0 0
key Enter | - a a a a 0 0
move 299 279 | - v a a - 0 0
up left | - v a a - 0 0
key Enter | - v a a a 0 0
disable | - v - - - 0 0
key Tab | - v b b - 0 0
move 170 280 | - - b b - 0 0
move 163 127 | - v b b - 0 0
move 40 195 | - l b b - 0 0
wheel -360 | - l b b - 0 0
key Tab | - l l l - 0 0
enable | - l l l - 0 0
down left | l l l l - 0 0
move 48 310 | l v l l - 0 0
wheel 120 | l v l l - 0 0
move 70 155 | l d l l - 0 0
up left | - d l l - 0 0
key Tab | - d t t - 0 0
strike Space | t d t t - 0 0
move 70 75 | t n t t - 0 0
key ArrowDown | t n t t - 0 0
lift Space | - n t t t 0 0
strike Space | t n t t - 0 0
key Enter | t n t t - 0 0
key PageDown | t n t t - 0 0
lift Space | - n t t t 0 0
strike Space | t n t t - 0 0
move 120 215 | t p1 t t - 0 0
# finger
key Enter | - - - - - 0 0
tap 70 115 | b b b - b 0 0
tap 77 1 | v v v - v 0 0
key Tab | - v a a - 0 0
slide 490 180 170 | - - - - - 0 0
disable | - - - - - 0 0
slide 490 180 120 | - - - - - 45 0
key Tab | - - s1 s1 - 0 0
tap 70 75 | n n - - n 0 0
strike Space | - n - - - 0 0
key Enter | - n - - - 0 0
tap 524 96 | v v v - v 0 0
tap 70 115 | b b b - b 0 0
key Shift | - b b b - 0 0
remove | - - - - - 0 0
tap 519 79 | v v v - v 0 0
slide 490 180 170 | - - - - - 0 0
tap 254 198 | v v v - v 0 0
tap 201 108 | v v v - v 0 0
tap 250 300 | v v v - v 0 0
tap 404 254 | v v v - v 0 0
tap 29 281 | v v v - v 0 0
tap 78 308 | v v v - v 0 0
key Shift+Tab | - v p1 p1 - 0 0
tap 128 147 | v v v - v 0 0
restore | - v v - - 0 0
slide 490 180 170 | - - - - - 0 0
key Enter | - - - - - 0 0
key Tab | - - s1 s1 - 0 0
tap 68 99 | v v v - v 0 0
tap 450 284 | v v v - v 0 0
key Tab | - v b b - 0 0
tap 526 201 | v v v - v 0 0
tap 40 195 | l l l - l 0 0
tap 405 220 | v v v - v 0 0
key Tab | - v b b - 0 0
tap 53 77 | n n - - n 0 0
slide 490 180 170 | - - - - - 0 0
lift Space | - - - - - 0 0
tap 37 199 | l l l - l 0 0
# mouse
move 590 390 | - v - - - 0 0
down left | v v v - - 0 0
up left | - v v - v 0 0
strike Space | - v v v - 0 0
move 44 226 | - t v v - 0 0
move 70 75 | - n v v - 0 0
move 70 35 | - a v v - 0 0
move 72 257 | - - v v - 0 0
key Enter | - - v v - 0 0
move 113 211 | - p1 v v - 0 0
wheel 240 | - p1 v v - 0 0
move 250 300 | - v v v - 0 0
key Tab | - v a a - 0 0
move 40 195 | - l a a - 0 0
move 377 60 | - - a a - 0 0
lift Space | - - a a - 0 0
strike Space | a - a a - 0 0
key Shift+Tab | - - v v - 0 0
key Shift+Tab | - - p1 p1 - 0 0
move 455 46 | - - p1 p1 - 0 0
move 40 195 | - l p1 p1 - 0 0
move 410 101 | - - p1 p1 - 0 0
key Shift | - - p1 p1 - 0 0
key Shift+Tab | - - s2 s2 - 515 0
key Shift+Tab | - - I I - 10 0
move 490 200 | - - I I - 10 0
move 518 113 | - v I I - 10 0
move 152 252 | - - I I - 10 0
key Enter | - - I I - 10 0
move 242 0 | - v I I - 10 0
key Enter | - v I I - 10 0
key PageUp | - v I I - 0 0
disable | - v I I - 0 0
key Enter | - v I I - 0 0
key Shift+Tab | - v s1 s1 - 0 0
key Tab | - v I I - 0 0
move 509 297 | - v I I - 0 0
enable | - v I I - 0 0
key ArrowUp | - v I I - 0 0
move 40 195 | - l I I - 0 0
# mouse
move 590 390 | - v - - - 0 0
move 430 130 | - - - - - 0 0
key Tab | - - v v - 0 0
down left | - - - - - 0 0
up left | - - - - - 0 0
down left | - - - - - 0 0
wheel -120 | - - - - - 0 0
up left | - - - - - 0 0
disable | - - - - - 0 0
move 70 75 | - n - - - 0 0
key Tab | - n s2 s2 - 515 0
key End | - n s2 s2 - 700 0
move 281 213 | - v s2 s2 - 700 0
move 214 68 | - v s2 s2 - 700 0
remove | - v s2 s2 - 700 0
move 303 215 | - - s2 s2 - 700 0
key Shift+Tab | - - I I - 10 0
strike Space | - - I I - 10 87
key Tab | - - s2 s2 - 515 87
move 490 200 | - - s2 s2 - 515 87
enable | - - s2 s2 - 515 87
key KeyB | - - s2 s2 - 515 87
restore | - - s2 s2 - 515 87
lift Space | - - s2 s2 - 515 87
wheel -360 | - - s2 s2 - 155 87
down left | - - - - - 155 87
key Shift+Tab | - - t t - 155 87
key End | - - t t - 155 87
up left | - - t t - 155 87
key Home | - - t t - 155 87
move 445 84 | - - t t - 155 87
move 104 141 | - d t t - 155 87
key Tab | - d s1 s1 - 0 87
key ArrowDown | - d s1 s1 - 40 87
disable | - d s1 s1 - 40 87
wheel 240 | - d s1 s1 - 40 87
move 70 35 | - a s1 s1 - 40 87
move 140 275 | - - s1 s1 - 40 87
move 273 297 | - v s1 s1 - 40 87
strike Space | s1 v s1 s1 - 40 87
# mouse
move 590 390 | - v - - - 0 0
key Tab | - v v v - 0 0
key Shift+Tab | - v p1 p1 - 0 0
down left | v v v - - 0 0
up left | - v v - v 0 0
down left | v v v - - 0 0
disable | v v v - - 0 0
move 460 219 | v - v - - 0 0
move 70 155 | v d v - - 0 0
up left | - d v - - 0 0
key Shift+Tab | - d p1 p1 - 0 0
down left | d d - - - 0 0
move 174 241 | d - - - - 0 0
enable | d - - - - 0 0
wheel 240 | d - - - - 0 0
up left | - - - - - 0 0
down left | - - - - - 0 0
move 70 155 | - d - - - 0 0
up left | - d - - - 0 0
remove | - d - - - 0 0
key Enter | - d - - - 0 0
strike Space | - d - - - 0 0
lift Space | - d - - - 0 0
move 496 152 | - - - - - 0 0
down left | - - - - - 0 0
up left | - - - - - 0 0
strike Space | - - - - - 175 0
move 495 243 | - v - - - 175 0
key Tab | - v s1 s1 - 0 0
key Enter | - v s1 s1 s1 0 0
move 519 148 | - v s1 s1 - 0 0
disable | - v s1 s1 - 0 0
key End | - v s1 s1 - 700 0
key PageDown | - v s1 s1 - 700 0
key Home | - v s1 s1 - 0 0
move 111 249 | - - s1 s1 - 0 0
key Home | - - s1 s1 - 0 0
enable | - - s1 s1 - 0 0
disable | - - s1 s1 - 0 0
move 430 130 | - - s1 s1 - 0 0
# finger
strike Space | - - - - - 0 0
tap 200 221 | v v v - v 0 0
tap 173 288 | - - - - P 0 0
tap 70 48 | a a a - a 0 0
tap 170 280 | - - - - P 0 0
tap 490 200 | - - - - - 0 0
slide 490 180 120 | - - - - - 45 0
disable | - - - - - 45 0
tap 490 200 | - - - - - 45 0
key Enter | - - - - - 45 0
key Enter | - - - - - 45 0
tap 213 295 | v v v - v 45 0
tap 70 48 | a a - - - 45 0
remove | - a - - - 45 0
lift Space | - a - - - 45 0
strike Space | - a - - - 45 0
slide 490 180 170 | - - - - - 45 0
tap 151 170 | - - - - P 45 0
tap 250 300 | v v v - v 45 0
tap 11 102 | v v v - v 45 0
key Shift+Tab | - v p1 p1 - 45 0
key Tab | - v v v - 45 0
tap 430 130 | - - - - - 45 0
tap 250 300 | v v v - v 45 0
tap 70 48 | a a - - - 45 0
tap 56 105 | v v v - v 45 0
tap 467 67 | - - - - - 45 0
key Shift+Tab | - - I I - 45 0
slide 490 180 120 | - - I I - 90 0
restore | - - I I - 90 0
key Tab | - - s2 s2 - 515 0
tap 70 75 | n n - - n 515 0
slide 490 180 170 | - - - - - 515 0
slide 490 180 120 | - - - - - 560 0
tap 178 191 | - - - - P 560 0
lift Space | - - - - - 560 0
tap 456 5 | v v v - v 560 0
slide 490 180 170 | - - - - - 560 0
slide 490 180 120 | - - - - - 605 0
tap 6 295 | v v v - v 605 0
# mouse
move 590 390 | - v - - - 0 0
move 70 75 | - n - - - 0 0
move 170 280 | - - - - - 0 0
key Shift+Tab | - - p1 p1 - 0 0
key Shift+Tab | - - s2 s2 - 515 0
down left | - - - - - 515 0
move 213 110 | - v - - - 515 0
key End | - v - - - 515 0
key PageDown | - v - - - 515 0
up left | - v - - - 515 0
key PageUp | - v - - - 515 0
down left | v v v - - 515 0
up left | - v v - v 515 0
wheel 240 | - v v - - 515 0
move 410 267 | - v v - - 515 0
down left | v v v - - 515 0
key Shift+Tab | v v p1 p1 - 515 0
down right | v v v - - 515 0
key Tab | v v a a - 515 0
key Tab | v v b b - 515 0
key Shift | v v b b - 515 0
remove | - v - - - 515 0
up left | - v - - v 515 0
move 275 169 | - v - - - 515 0
key ArrowDown | - v - - - 515 0
up right | - v - - - 515 0
move 370 45 | - - - - - 515 0
move 248 143 | - v - - - 515 0
down right | - v v - - 515 0
move 31 86 | - n v - - 515 0
down left | n n - - - 515 0
up left | - n - - n 515 0
key Shift+Tab | - n a a - 515 0
move 452 128 | - - a a - 515 0
move 70 155 | - d a a - 515 0
key Tab | - d l l - 515 0
up right | - d l l - 515 0
key Tab | - d t t - 515 0
move 70 115 | - v t t - 515 0
down left | v v v - - 515 0
# mouse
move 590 390 | - v - - - 0 0
key Tab | - v v v - 0 0
key Tab | - v a a - 0 0
key Tab | - v b b - 0 0
move 179 195 | - - b b - 0 0
down left | - - - - - 0 0
move 370 45 | - s1 - - - 0 0
key Home | - s1 - - - 0 0
key Enter | - s1 - - - 0 0
key PageUp | - s1 - - - 0 0
wheel -360 | - s1 - - - 0 0
up left | - s1 - - - 0 0
move 387 120 | - - - - - 0 0
key KeyB | - - - - - 0 0
move 120 215 | - p1 - - - 0 0
down left | p1 p1 p1 - - 0 0
move 70 155 | p1 d p1 - - 0 0
wheel 240 | p1 d p1 - - 0 0
up left | - d p1 - - 0 0
wheel -360 | - d p1 - - 0 0
strike Space | p1 d p1 p1 - 0 0
key Shift+Tab | - d s2 s2 - 515 0
move 70 35 | - a s2 s2 - 515 0
lift Space | - a s2 s2 - 515 0
disable | - a s2 s2 - 515 0
key Tab | - a p1 p1 - 515 0
down left | a a - - - 515 0
wheel -120 | a a - - - 515 0
move 213 313 | a v - - - 515 0
up left | - v - - - 515 0
down left | v v v - - 515 0
up left | - v v - v 515 0
wheel -360 | - v v - - 515 0
wheel -120 | - v v - - 515 0
move 473 203 | - - v - - 515 0
key ArrowDown | - - v v - 515 0
down left | - - - - - 515 0
enable | - - - - - 515 0
move 266 209 | - v - - - 515 0
up left | - v - - - 515 0
# mouse
move 590 390 | - v - - - 0 0
move 70 155 | - d - - - 0 0
strike Space | - d - - - 0 0
move 170 280 | - - - - - 0 0
key Tab | - - v v - 0 0
key Tab | - - a a - 0 0
key Tab | - - b b - 0 0
key Shift+Tab | - - a a - 0 0
key Tab | - - b b - 0 0
key Tab | - - l l - 0 0
key Tab | - - t t - 0 0
key Enter | - - t t - 0 0
key Enter | - - t t - 0 0
move 70 75 | - n t t - 0 0
move 40 195 | - l t t - 0 0
move 70 75 | - n t t - 0 0
move 136 165 | - v t t - 0 0
move 399 318 | - v t t - 0 0
wheel 120 | - v t t - 0 0
key Tab | - v s1 s1 - 0 0
lift Space | - v s1 s1 - 0 0
down left | v v v - - 0 0
move 490 79 | v - v - - 0 0
key Tab | v - a a - 0 0
up left | - - a a - 0 0
key Home | - - a a - 0 0
key Tab | - - b b - 0 0
wheel -360 | - - b b - 0 0
move 70 75 | - n b b - 0 0
down left | n n - - - 0 0
wheel 240 | n n - - - 0 0
up left | - n - - n 0 0
key PageUp | - n - - - 0 0
move 70 35 | - a - - - 0 0
move 309 48 | - - - - - 0 0
wheel -120 | - - - - - 0 0
move 70 75 | - n - - - 0 0
key Enter | - n - - - 0 0
key Tab | - n b b - 0 0
key Tab | - n l l - 0 0
# finger
slide 490 180 80 | - - - - - 85 0
key ArrowUp | - - - - - 85 0
tap 40 195 | l l l - l 85 0
key End | - l l l - 85 0
tap 94 267 | - - - - P 85 0
tap 120 215 | p1 p1 p1 - p1 85 0
tap 120 215 | p1 p1 p1 - p1 85 0
key Shift+Tab | - p1 s2 s2 - 515 0
slide 490 180 80 | - p1 s2 s2 - 600 0
key End | - p1 s2 s2 - 700 0
tap 112 295 | v v v - v 700 0
tap 97 47 | a a a - a 700 0
key Shift+Tab | - a v v - 700 0
slide 490 180 120 | - a v v - 700 0
slide 490 180 120 | - a v v - 700 0
tap 250 300 | v v v v v 700 0
tap 430 130 | - - - - - 700 0
slide 490 180 80 | - - - - - 700 0
tap 210 206 | v v v - v 700 0
slide 490 180 80 | - v v - - 700 0
tap 467 35 | - - - - - 700 0
slide 490 180 120 | - - - - - 700 0
tap 70 115 | b b b - b 700 0
key Tab | - b l l - 700 0
tap 70 75 | n n - - n 700 0
tap 234 99 | v v v - v 700 0
tap 70 35 | a a a - a 700 0
tap 70 115 | b b b - b 700 0
slide 490 180 120 | - b b - - 700 0
tap 70 115 | b b b - b 700 0
key Shift+Tab | - b a a - 700 0
slide 490 180 80 | - b a a - 700 0
key Tab | - b b b - 700 0
tap 520 112 | v v v - v 700 0
disable | - v v - - 700 0
key Tab | - v b b - 700 0
slide 490 180 120 | - v b b - 700 0
tap 120 215 | p1 p1 p1 - p1 700 0
tap 70 155 | d d - - - 700 0
key Tab | - d l l - 700 0
# finger
slide 490 180 120 | - - - - - 45 0
tap 430 130 | - - - - - 45 0
tap 267 255 | v v v - v 45 0
key Tab | - v a a - 45 0
tap 269 154 | v v v - v 45 0
tap 120 215 | p1 p1 p1 - p1 45 0
tap 70 155 | d d - - - 45 0
tap 490 200 | - - - - - 45 0
tap 70 48 | a a a - a 45 0
tap 178 222 | - - - - P 45 0
tap 120 215 | p1 p1 p1 - p1 45 0
key Shift+Tab | - p1 s2 s2 - 515 0
disable | - p1 s2 s2 - 515 0
key PageDown | - p1 s2 s2 - 690 0
tap 160 56 | v v v - v 690 0
tap 170 280 | - - - - P 690 0
tap 40 235 | t t t - t 690 0
slide 490 180 120 | - t t - - 700 0
tap 370 45 | - - - - - 700 0
tap 40 235 | t t t - t 700 0
key Shift+Tab | - t l l - 700 0
tap 65 197 | - - - - P 700 0
tap 70 155 | d d - - - 700 0
enable | - d - - - 700 0
tap 73 199 | p1 p1 p1 - p1 700 0
tap 250 300 | v v v - v 700 0
slide 490 180 120 | - v v - - 700 0
tap 70 155 | d d - - - 700 0
tap 138 239 | p1 p1 p1 - p1 700 0
key Enter | - p1 p1 p1 p1 700 0
tap 120 215 | p1 p1 p1 p1 p1 700 0
tap 240 206 | v v v - v 700 0
strike Space | - v v v - 700 0
tap 488 271 | v v v v v 700 0
tap 294 308 | v v v v v 700 0
tap 62 184 | - - - - P 700 0
key Tab | - - p1 p1 - 700 0
tap 272 140 | v v v - v 700 0
tap 488 232 | v v v - v 700 0
lift Space | - v v - - 700 0
# finger
strike Space | - - - - - 0 0
lift Space | - - - - - 0 0
tap 130 132 | v v v - v 0 0
tap 219 161 | v v v - v 0 0
tap 76 173 | - - - - P 0 0
key Shift+Tab | - - s2 s2 - 515 0
tap 263 2 | v v v - v 515 0
disable | - v v - - 515 0
tap 98 159 | d d - - - 515 0
tap 119 44 | a a - - - 515 0
remove | - a - - - 515 0
key Tab | - a l l - 515 0
tap 170 280 | - - - - P 515 0
tap 430 130 | s2 s2 s2 - s2 515 0
key ArrowUp | - s2 s2 s2 - 475 0
restore | - s2 s2 s2 - 475 0
slide 490 180 170 | - - - - - 475 0
slide 490 180 170 | - - - - - 475 0
tap 269 161 | v v v - v 475 0
tap 469 282 | v v v - v 475 0
tap 64 313 | v v v - v 475 0
tap 40 195 | l l l - l 475 0
tap 139 298 | v v v - v 475 0
tap 70 48 | a a - - - 475 0
tap 70 115 | b b b - b 475 0
tap 250 300 | v v v - v 475 0
key Shift+Tab | - v p1 p1 - 475 0
slide 490 180 170 | - - - - - 475 0
slide 490 180 120 | - - - - - 520 0
strike Space | - - - - - 695 0
tap 170 280 | - - - - P 695 0
tap 456 153 | - - - - - 695 0
tap 110 157 | d d - - - 695 0
key Tab | - d l l - 695 0
tap 250 300 | v v v - v 695 0
key Enter | - v v v - 695 0
lift Space | - v v v - 695 0
slide 490 180 170 | - - - - - 695 0
tap 434 65 | - - - - - 695 0
tap 40 235 | t t t - t 695 0
"""  ## Hold each run, one act to line.

const TAPS_PAGE* = """
314.25 98.25 h; 313.75 120.25 h; 219 154.25 u; 216.5 183.75 u; 218 166 u
168 173 l; 280.25 113.75 h; 312.75 122.25 h; 280 112.5 h; 314 96.5 h
279.75 107.75 h; 280 124.5 h; 280.25 100.75 h; 312.5 106.75 h; 125.25 125.25 k3
141.75 120.75 w; 90 122.25 k3; 93.5 137.75 k3; 139.5 124 w; 138.75 125 w
119.25 123.25 k3; 99 142.25 l; 170.25 174.25 -; 217.5 150.75 -; 217.75 154.75 -
318.25 131.5 h; 114.5 140.25 k3; 169.25 176.25 -; 118.5 139.5 k3; 123 124 k3
215.75 189.5 u; 315.75 131.25 h; 123.75 138 k3; 120 119.5 k3; 119.25 119.5 k3
221.25 150.25 u; 315.25 98.5 n; 213 190.25 -; 279 102.5 w; 314.5 118.75 n
120.5 120.25 k2; 219.25 157.5 u; 277.75 93.5 w; 216.75 171.75 -; 215.25 187.5 -
213.25 187.25 -; 142.75 87.75 w; 142.5 90 w; 278 93 w; 141 92.5 k2
140.5 105.75 k2; 141.25 111.75 k2; 102.5 140.5 k3; 92.25 115.5 k1; 90 141 k3
110.75 141 k3; 101.25 141 k3; 139.5 120.25 k2; 169.5 147.75 l; 309.75 161 h
242.75 192.5 -; 307 144.75 h; 243 193.75 -; 250 151.25 -; 245 186 -
246 189.5 -; 246.25 149.25 -; 307.25 152.75 h; 249.25 191.25 -; 247.5 185.5 -
249.75 184 -; 245 151 -; 308 147 h; 291.25 151.25 -; 299.25 151 -
284.5 143.25 -; 286 144.5 -; 288 147.5 -; 286 145.25 -; 304 152 -
285.75 148.5 -; 303.75 152 -; 285 143.5 -; 285 152 -; 294 151 -
301.75 150.25 -; 279.25 146.5 -; 93 115.75 k3; 91 115.75 k3; 116 94.75 k2
115.25 116 k3; 125 125.25 k3; 116 97 k2; 299.75 143 h; 305.5 149.25 -
239.75 167.75 -; 240.25 189 -; 153.25 124.25 w; 187.25 123.5 w; 248.25 124.25 w
192.25 123.5 w; 322.25 120.25 n; 121.75 163.75 l; 270 104 w; 204.75 124 w
305.75 96.5 h; 107 163.75 l; 169.75 124.25 w; 326.5 119.75 n; 229.5 123.5 w
104.5 132.25 k3; 159.5 147.5 l; 263.5 188.75 -; 157.25 183.25 -; 359 173.75 -
209 100 w; 177.25 177.75 -; 128 90 k2; 202.75 129.75 w; 217 107.75 w
165.75 108.75 w; 123.5 104.75 k2; 334.25 148.25 -; 194.25 63.25 -; 90.25 68.25 -
303.25 66.75 h; 243.25 126 w; 333.25 180.25 -; 343.75 142 -; 257.75 170 -
109.75 135 k3; 290.25 202.75 -; 105.75 97.5 k1; 178.5 126.5 w; 243.5 170.25 -
117 74 -; 101 162 l; 189 169.25 -; 96 104 k1; 219 72 -
152.5 112.25 w; 255.75 132.25 w; 293.25 180 -; 357.75 66.75 -; 98.25 98.5 k1
122 59.75 -; 226.5 132.5 w; 269 158.25 -; 170 78.25 -; 145.75 145.25 l
336.5 191 -; 326 183.75 -; 251.75 144.25 -; 98.5 154.5 l; 276.25 201.5 -
294.5 65.5 h; 168.75 65.75 -; 255.75 158.5 -; 348.75 131.5 n; 99.5 71.25 -
172.5 60.25 -; 300.75 90.25 h; 335.75 102 n; 85.5 60 -; 214.25 162.25 -
240.75 147.5 -; 199 98.75 w; 208.5 187 -; 253.75 200.25 -; 255 177.5 -
135 138.75 l; 120 130.5 k3; 199.75 75 -; 316.5 59.25 h; 261.75 117.5 w
146.25 87.25 -; 322.75 184 -; 144.75 152.5 l; 217.25 111.75 w; 356 134 -
179.75 128.5 w; 332.25 112.75 n; 351.25 52.25 -; 243.25 120.75 w; 253.25 50 -
163.25 95.5 w; 143.5 95.5 w; 243.25 170.5 -; 332 140.5 -; 178.75 179.5 -
299 168.75 -; 145.25 112.5 w; 218 57 -; 98.5 198 -; 336.5 179.5 -
303 192 -; 172.25 130 w; 292.75 154.75 -; 304.75 70 h; 321 170.25 -
156.5 201 -; 334.75 154 -; 135.25 70.75 -; 277 123 w; 100 81 -
319.75 60.5 -; 106.75 85.75 -; 243 140.75 -; 95.5 124.5 k3; 162.25 167 l
327.75 88.25 n; 139 176.5 -; 161.75 127.25 w; 90 52.75 -; 259.5 138 -
269.25 189.5 -; 187.5 90.25 w; 137.75 63.25 -; 104 130 k3; 353 62.75 -
317.5 122.75 n; 231 96.75 w; 267.25 127 w; 91.75 152 l; 302.75 56 h
315.5 141.25 h; 146.75 110.25 w; 158.5 165.25 l; 320 137.75 -; 223.25 139.75 -
240 54.5 -; 118 54.75 -; 225 180 u; 274.75 115.75 w; 234.5 187.5 u
340.25 149 -; 348 85.5 -; 177.25 75.25 -; 295.75 128.25 h; 195.5 109.75 w
332.5 80.75 -; 187.5 88 w; 348.5 80.5 -; 254.5 63.25 -; 329.5 100.25 n
339.25 186.75 -; 346.25 98.25 n; 286.25 166 -; 225.75 122 w; 133.25 180.5 -
182 138 -; 332.75 182 -; 101.25 174.25 l; 164.25 116 w; 317.5 192.75 -
159 147.5 l; 315.75 156.5 h; 84.5 59.25 -; 296.25 112 h; 288.75 194.5 -
115 199.25 -; 334.75 172 -; 178 77.5 -; 108 105 k1; 240 109.25 w
358.25 199.75 -; 316.5 112 n; 175.75 142.25 -; 298 99.75 h; 172.75 186.5 -
275.75 183.25 -; 177.25 90.5 w; 158 172.5 l; 345.75 59 -; 164 151 l
244.75 71.75 -; 354.25 168 -; 189.5 128.75 w; 84.5 84.25 -; 86.5 192.25 -
163.25 117 w; 208.25 113.75 w; 338 103.5 n; 131 101.75 k2; 352.5 115.5 -
118.25 87.75 k2; 138.25 58.75 -; 203.75 169.75 -; 159.75 126.75 w; 214.25 95.25 w
281.25 166.5 -; 99.75 186 -; 238.5 160.25 u; 338.25 64.25 -; 329.5 111.5 n
134.75 101.75 k2; 344.5 109.75 n; 131 115 k2; 101.5 196.5 -; 314.75 103.25 n
347.25 129.5 n; 212.5 190 -; 355.5 201.25 -; 188.5 51.5 -; 254.25 50 -
87.25 103.25 -; 359 110.25 -; 337.25 152.5 -; 80.25 83 -; 214.25 193 u
303.75 76.5 h; 202.75 54.75 -; 190.75 121.25 w; 211.5 183 -; 276.75 64 -
166 185.75 -; 157.75 114.25 w; 190.5 127.75 w; 260.5 103 w; 321 57.5 -
327 122.5 n; 186.5 183 -; 328 68.5 -; 137.75 203 -; 218.75 54 -
198.25 137 -; 188.75 70 -; 141 150.75 l; 200.5 164.5 -; 282.5 92.25 h
328.25 56.5 -; 279 188.75 -; 272.25 155.25 -; 138.5 131.75 w; 259.75 187.5 -
306.75 94 h; 165.25 118 w; 148.5 51.5 -; 327.75 106.75 n; 219.5 102 w
191 78.5 -; 227.25 92.25 w; 345.75 70 -; 181.25 81.75 -; 325 147.25 -
126.5 187.75 -; 104.25 200.25 -; 223.75 176.25 u; 322 198 -; 349.75 57.5 -
353 199 -; 279 113.25 w; 304.5 156.25 -; 322.25 140.25 -; 335.25 134 -
264 135.5 w; 251.25 116.5 w; 273.75 130.5 w; 218.25 138 -; 143.75 168.25 l
239.5 134.75 w; 130.75 53.75 -; 213 113.5 w; 266 147.75 -; 291 87.75 h
238.75 112.75 w; 314 200.75 -; 348.5 83 -; 90.5 200 -; 165.5 56.5 -
316 180 -; 264.5 103.5 w; 233.5 129.75 w; 290 69.5 h; 264.5 53.5 -
150.25 157.25 l; 212 103.75 w; 263.5 175.75 -; 111.5 177.75 -; 281.75 111.75 h
153.25 133 w; 151.5 109.75 w; 88.75 90.75 k1; 108.25 76 -; 312.25 88.25 h
223.25 167.75 u; 240.25 63.5 -; 150 68.5 -; 130 91 k2; 137.75 126.5 w
83 129.5 -; 101.25 109 k1; 270.5 58.5 -; 194 129.5 w; 193.75 110.5 w
95.25 191.25 -; 311 75 h; 314 192.25 -; 345.25 98.25 n; 344.75 173 -
"""  ## Hold place of each tap, and control that it pressed, or `-`.

const TAPS_CUT_PAGE* = """
35 148.75 94 -; 40 148.5 101 -; 34 164.25 96 -; 73 165.75 94 -; 44 156 96 -
44 148 101 -; 69 160.5 97 -; 19 167.25 169 -; 93 135.5 109 -; 19 186.5 97 -
23 115.25 90 -; 23 96.25 99 -; 27 111.75 91 -; 14 150.25 97 -; 30 139.75 105 -
81 228.5 111 -; 69 158.5 188 -; 31 231.5 164 -; 52 226 175 -; 84 228.25 111 -
54 137.75 171 -; 91 148 103 -; 19 147.25 93 -; 35 148.75 94 -; 32 227.25 172 -
57 148.75 90 -; 39 229.25 172 -; 77 113.5 95 -; 23 193.5 89 -; 12 118.5 98 -
40 148.5 101 -; 34 164.25 96 -; 31 227.25 180 -; 73 165.75 94 -; 81 106.75 98 -
88 165.5 100 -; 21 208.75 171 -; 76 135.75 94 -; 91 214.75 183 -; 27 196.75 186 -
23 114.75 99 -; 50 221 94 -; 29 221.25 183 -; 52 108 172 -; 13 189.75 89 -
51 206.25 89 -; 21 183.25 187 -; 44 156 96 -; 86 158.5 94 -; 87 144 88 -
82 185.5 169 -; 56 154 191 -; 91 166.25 185 -; 61 140.5 181 -; 52 156.75 95 -
39 227.75 192 -; 91 124.25 99 -; 26 133 89 -; 28 165.75 191 -; 14 192.75 97 -
30 204 88 -; 47 221.75 177 -; 30 93 88 -; 53 227 179 -; 91 106.5 94 -
14 168.75 97 -; 53 229.5 167 -; 33 171.25 190 -; 87 224.5 108 -; 24 198 100 -
92 194.75 186 -; 12 150.5 88 -; 85 130 99 -; 33 112.25 99 -; 68 153.25 186 b4
19 153.5 91 -; 21 144 91 -; 77 151.25 91 -; 84 161 185 -; 44 148 101 -
18 176 94 -; 74 135.75 99 -; 56 165.25 89 -; 82 203.25 189 -; 21 117 94 -
86 132.25 99 -; 27 116.25 93 -; 2 121 184 -; 83 221.75 107 -; 32 160.75 98 -
52 154 112 b2; 96 184.25 181 -; 55 165 96 -; 93 214.5 187 -; 53 136.75 171 -
32 169 102 -; 25 93.25 98 -; 57 143.25 187 o; 8 155.5 187 -; 31 160.5 181 -
25 173 197 -; 97 172.75 103 b3; 74 94.25 172 b4; 13 187.5 197 -; 88 208.25 112 b3
91 171.25 170 b5; 17 153.75 194 o; 30 218.75 113 b1; 70 119.75 166 b4; 10 156.75 106 b0
89 141.75 186 o; 15 216.75 93 -; 52 231.5 187 -; 22 153.5 188 o; 28 103.75 87 -
67 113.5 167 b4; 76 137 194 o; 38 178.25 87 -; 64 182.75 100 -; 82 114.75 202 o
96 102.25 99 -; 88 192.25 203 -; 7 105.75 205 o; 87 100.5 192 o; 90 101.25 111 b2
59 234 173 -; 37 149.5 115 b1; 69 192.25 174 -; 11 233.75 109 -; 12 194 101 b0
80 159 203 o; 37 188.5 108 b1; 54 204.5 189 -; 88 138.25 111 b2; 4 157 111 b0
28 132.75 87 -; 15 181 192 -; 78 116.25 107 b2; 28 121.5 195 o; 6 104 99 b0
5 113.25 89 -; 8 206 198 -; 94 204.5 167 b5; 32 136.75 101 b0; 40 174.25 193 -
91 170.25 102 b3; 73 113.5 92 b2; 17 124.25 175 b2; 40 204.25 94 b1; 27 144 114 b0
3 220 200 -; 58 107.5 170 b4; 92 125 87 -; 1 186.75 175 b1; 77 171.5 84 -
51 113.25 84 -; 61 219.75 180 -; 50 215.25 171 b3; 10 173.5 101 b0; 7 144 112 b0
79 190 190 -; 80 184.75 207 -; 18 173.75 100 b0; 57 85.75 99 -; 17 95.75 190 o
54 87 114 -; 95 224.75 167 -; 53 208.75 85 -; 58 167 100 b1; 38 156.75 178 b3
5 192 186 -; 94 141.75 189 o; 88 151 205 o; 36 102.5 199 o; 43 197.75 207 -
80 197 98 -; 28 160.5 196 o; 9 123 105 b0; 21 86.5 99 -; 75 174.5 86 -
13 110 164 b2; 97 216.5 110 b3; 62 132.5 191 o; 86 185.25 107 b3; 44 103 91 -
92 110.75 190 o; 5 112 173 b2; 91 123 173 b4; 43 138.25 109 -; 97 119.5 89 -
16 160.5 195 o; 8 96.75 198 o; 65 185.5 195 -; 62 100 190 o; 59 191.5 113 b1
12 85.25 89 -; 26 150 187 o; 72 188 182 -; 1 227.75 110 -; 6 102.5 110 b0
"""
  ## Hold where part stood, place of tap at one of its edges, and button that it pressed, or `-`.

const TOPS_PAGE* = """
0 20 0 0; 0 20 50 0; 0 20 100 0; 0 20 120 0; 0 20 200 0; 0 20 300 0
30 20 0 0; 30 20 50 0; 30 20 100 0; 30 20 120 0; 30 20 200 0; 30 20 300 0
80 20 0 0; 80 20 50 50; 80 20 100 40; 80 20 120 40; 80 20 200 40; 80 20 300 40
100 20 0 60; 100 20 50 50; 100 20 100 100; 100 20 120 60; 100 20 200 60; 100 20 300 60
130 20 0 90; 130 20 50 50; 130 20 100 100; 130 20 120 120; 130 20 200 90; 130 20 300 90
200 20 0 160; 200 20 50 160; 200 20 100 160; 200 20 120 120; 200 20 200 200; 200 20 300 160
0 99 0 0; 0 99 50 0; 0 99 100 0; 0 99 120 0; 0 99 200 0; 0 99 300 0
30 99 0 29; 30 99 50 30; 30 99 100 30; 30 99 120 30; 30 99 200 30; 30 99 300 30
80 99 0 79; 80 99 50 79; 80 99 100 80; 80 99 120 80; 80 99 200 80; 80 99 300 80
100 99 0 100; 100 99 50 99; 100 99 100 100; 100 99 120 100; 100 99 200 100; 100 99 300 100
130 99 0 130; 130 99 50 129; 130 99 100 129; 130 99 120 129; 130 99 200 130; 130 99 300 130
200 99 0 200; 200 99 50 200; 200 99 100 200; 200 99 120 199; 200 99 200 200; 200 99 300 200
0 100 0 0; 0 100 50 0; 0 100 100 0; 0 100 120 0; 0 100 200 0; 0 100 300 0
30 100 0 30; 30 100 50 30; 30 100 100 30; 30 100 120 30; 30 100 200 30; 30 100 300 30
80 100 0 80; 80 100 50 80; 80 100 100 80; 80 100 120 80; 80 100 200 80; 80 100 300 80
100 100 0 100; 100 100 50 100; 100 100 100 100; 100 100 120 100; 100 100 200 100; 100 100 300 100
130 100 0 130; 130 100 50 130; 130 100 100 130; 130 100 120 130; 130 100 200 130; 130 100 300 130
200 100 0 200; 200 100 50 200; 200 100 100 200; 200 100 120 200; 200 100 200 200; 200 100 300 200
0 101 0 0; 0 101 50 1; 0 101 100 1; 0 101 120 1; 0 101 200 1; 0 101 300 1
30 101 0 30; 30 101 50 31; 30 101 100 31; 30 101 120 31; 30 101 200 31; 30 101 300 31
80 101 0 80; 80 101 50 80; 80 101 100 81; 80 101 120 81; 80 101 200 81; 80 101 300 81
100 101 0 101; 100 101 50 100; 100 101 100 100; 100 101 120 101; 100 101 200 101; 100 101 300 101
130 101 0 131; 130 101 50 130; 130 101 100 130; 130 101 120 130; 130 101 200 131; 130 101 300 131
200 101 0 201; 200 101 50 201; 200 101 100 201; 200 101 120 200; 200 101 200 200; 200 101 300 201
0 150 0 0; 0 150 50 50; 0 150 100 50; 0 150 120 50; 0 150 200 25; 0 150 300 25
30 150 0 30; 30 150 50 50; 30 150 100 80; 30 150 120 80; 30 150 200 55; 30 150 300 55
80 150 0 80; 80 150 50 80; 80 150 100 100; 80 150 120 120; 80 150 200 130; 80 150 300 105
100 150 0 125; 100 150 50 100; 100 150 100 100; 100 150 120 120; 100 150 200 150; 100 150 300 125
130 150 0 155; 130 150 50 130; 130 150 100 130; 130 150 120 130; 130 150 200 180; 130 150 300 155
200 150 0 225; 200 150 50 225; 200 150 100 225; 200 150 120 200; 200 150 200 200; 200 150 300 250
"""  ## Hold place and height of button, then where part stood before Tab, and after it.
#!fix on

{.experimental: "strictFuncs".}
