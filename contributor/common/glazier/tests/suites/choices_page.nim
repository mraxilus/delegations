## Keep what page of Chromium 159 on Linux left after each act on groups and sliders, 2027-01-01.
##   Page holds 600 by 400 pixels, which `test_choices.nim` lays out alike:
##     `a`, `b` and `e` are buttons. `x1` to `x4` are one group, of which `x3` is grey.
##     `r` is slider from 0 to 1 with no step.
##     `S` scrolls, and holds `q`, `e` and group of `y1` to `y3`.
##     `q` is slider from -10 to 30, whose step is 7.
##   Acts are random, with Playwright as hand. Runs of mouse and of finger stand apart.
##     Each run opens with its hand. Each line gives act, and state once page stood still:
##         held, over, focus, ring, chosen one of both groups, values of `r` and `q`, how often act
##         on each ended, what act pressed, and top of `S` in pixels.
##   Finger is 25 pixels wide, as controls take it.
##   Not covered: tap right after finger went across slider, since page drops some of those.

#!fix off
const ACTS_CHOICES* = """
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
disable | - - - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
key Tab | - - a a - y2 0.5 11 0 0 - 340
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
key Tab | - - a a - y2 0.5 11 0 0 - 340
move 70 115 | - x2 a a - y2 0.5 11 0 0 - 340
strike Space | a x2 a a - y2 0.5 11 0 0 - 340
move 70 75 | a x1 a a - y2 0.5 11 0 0 - 340
lift Space | - x1 a a - y2 0.5 11 0 0 a 340
move 200 90 | - - a a - y2 0.5 11 0 0 - 340
key Tab | - - x1 x1 - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
wheel 120 | - - - - - y2 0.5 11 0 0 - 350
up left | - - - - - y2 0.5 11 0 0 - 350
move 235 95 | - - - - - y2 0.5 11 0 0 - 350
key ArrowRight | - - - - - y2 0.5 11 0 0 - 350
move 70 75 | - x1 - - - y2 0.5 11 0 0 - 350
down left | x1 x1 x1 - - y2 0.5 11 0 0 - 350
key End | x1 x1 x1 x1 - y2 0.5 11 0 0 - 350
key Shift+Tab | - x1 a a - y2 0.5 11 0 0 - 350
move 377 96 | - - a a - y2 0.5 11 0 0 - 350
up left | - - a a - y2 0.5 11 0 0 - 350
key ArrowRight | - - a a - y2 0.5 11 0 0 - 350
move 276 76 | - - a a - y2 0.5 11 0 0 - 350
key ArrowDown | - - a a - y2 0.5 11 0 0 - 350
strike Space | a - a a - y2 0.5 11 0 0 - 350
move 239 29 | a r a a - y2 0.5 11 0 0 - 350
move 70 115 | a x2 a a - y2 0.5 11 0 0 - 350
enable | a x2 a a - y2 0.5 11 0 0 - 350
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key PageDown | - - - - - y2 0.5 11 0 0 - 0
move 348 21 | - r - - - y2 0.5 11 0 0 - 0
key Tab | - r a a - y2 0.5 11 0 0 - 0
move 343 23 | - r a a - y2 0.5 11 0 0 - 0
move 368 78 | - - a a - y2 0.5 11 0 0 - 0
key Tab | - - x1 x1 - y2 0.5 11 0 0 - 0
key Tab | - - b b - y2 0.5 11 0 0 - 0
move 200 90 | - q b b - y2 0.5 11 0 0 - 0
move 210 30 | - r b b - y2 0.5 11 0 0 - 0
key ArrowLeft | - r b b - y2 0.5 11 0 0 - 0
key Tab | - r r r - y2 0.5 11 0 0 - 0
key End | - r r r - y2 1 11 1 0 - 0
move 450 300 | - - r r - y2 1 11 0 0 - 0
move 210 30 | - r r r - y2 1 11 0 0 - 0
move 150 103 | - - r r - y2 1 11 0 0 - 0
move 258 30 | - r r r - y2 1 11 0 0 - 0
key Tab | - r q q - y2 1 11 0 0 - 0
disable | - r q q - y2 1 11 0 0 - 0
down left | r r r - - y2 0.5 11 0 0 - 0
up left | - r r - - y2 0.5 11 1 0 - 0
key ArrowRight | - r r r - y2 0.51 11 1 0 - 0
strike Space | - r r r - y2 0.51 11 0 0 - 0
key ArrowUp | - r r r - y2 0.52 11 1 0 - 0
move 70 35 | - a r r - y2 0.52 11 0 0 - 0
key Shift+Tab | - a b b - y2 0.52 11 0 0 - 0
move 268 20 | - r b b - y2 0.52 11 0 0 - 0
move 70 35 | - a b b - y2 0.52 11 0 0 - 0
key Home | - a b b - y2 0.52 11 0 0 - 0
move 210 30 | - r b b - y2 0.52 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
disable | - - - - - y2 0.5 11 0 0 - 0
key ArrowUp | - - - - - y2 0.5 11 0 0 - 0
move 300 92 | - q - - - y2 0.5 11 0 0 - 0
up left | - q - - - y2 0.5 11 0 0 - 0
down left | q q q - - y2 0.5 18 0 0 - 0
move 320 135 | q q q - - y2 0.5 18 0 0 - 0
key Tab | q q y2 y2 - y2 0.5 18 0 1 - 0
move 310 33 | q q y2 y2 - y2 0.5 18 0 0 - 0
up left | - r y2 y2 - y2 0.5 18 0 0 - 0
key Enter | - r y2 y2 - y2 0.5 18 0 0 - 0
key PageDown | - r y2 y2 - y2 0.5 18 0 0 - 131
wheel -120 | - r y2 y2 - y2 0.5 18 0 0 - 131
move 194 21 | - r y2 y2 - y2 0.5 18 0 0 - 131
down left | r r r - - y2 0.18 18 0 0 - 131
key Tab | r r q q - y2 0.18 18 1 0 - 0
move 271 87 | r r q q - y2 0.565 18 0 0 - 0
key Shift+ArrowRight | r r q q - y2 0.565 25 0 1 - 0
up left | - q q q - y2 0.565 25 1 0 - 0
move 290 96 | - q q q - y2 0.565 25 0 0 - 0
key End | - q q q - y2 0.565 25 0 0 - 0
enable | - q q q - y2 0.565 25 0 0 - 0
down left | q q q q - y2 0.565 11 0 0 - 0
move 285 29 | q q q q - y2 0.565 11 0 0 - 0
move 258 30 | q q q q - y2 0.565 11 0 0 - 0
move 70 35 | q q q q - y2 0.565 -10 0 0 - 0
move 360 39 | q q q q - y2 0.565 25 0 0 - 0
key PageDown | q q q q - y2 0.565 18 0 1 - 0
up left | - r q q - y2 0.565 18 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key ArrowRight | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
key Enter | - - a a - y2 0.5 11 0 0 a 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
key ArrowLeft | - - e e - y2 0.5 11 0 0 - 340
move 199 101 | - - e e - y2 0.5 11 0 0 - 340
move 204 95 | - - e e - y2 0.5 11 0 0 - 340
key ArrowUp | - - e e - y2 0.5 11 0 0 - 300
move 70 155 | - x3 e e - y2 0.5 11 0 0 - 300
key ArrowLeft | - x3 e e - y2 0.5 11 0 0 - 300
move 70 235 | - b e e - y2 0.5 11 0 0 - 300
move 258 30 | - r e e - y2 0.5 11 0 0 - 300
strike Space | e r e e - y2 0.5 11 0 0 - 300
key Shift+ArrowRight | e r e e - y2 0.5 11 0 0 - 300
move 345 31 | e r e e - y2 0.5 11 0 0 - 300
move 70 115 | e x2 e e - y2 0.5 11 0 0 - 300
disable | e x2 e e - y2 0.5 11 0 0 - 300
wheel 120 | e x2 e e - y2 0.5 11 0 0 - 300
move 220 98 | e - e e - y2 0.5 11 0 0 - 300
move 232 95 | e - e e - y2 0.5 11 0 0 - 300
move 258 30 | e r e e - y2 0.5 11 0 0 - 300
key Shift+ArrowRight | e r e e - y2 0.5 11 0 0 - 300
key Shift+Tab | - r y2 y2 - y2 0.5 11 0 0 - 0
move 155 26 | - r y2 y2 - y2 0.5 11 0 0 - 0
move 70 235 | - b y2 y2 - y2 0.5 11 0 0 - 0
move 346 36 | - r y2 y2 - y2 0.5 11 0 0 - 0
move 70 195 | - x4 y2 y2 - y2 0.5 11 0 0 - 0
key ArrowLeft | - x4 y1 y1 - y1 0.5 11 0 0 - 0
enable | - x4 y1 y1 - y1 0.5 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 450 300 | - - - - - y2 0.5 11 0 0 - 0
key ArrowDown | - - - - - y2 0.5 11 0 0 - 0
key ArrowLeft | - - - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
key Shift+Tab | - - y2 y2 - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - - y3 y3 - y3 0.5 11 0 0 - 240
key Home | - - y3 y3 - y3 0.5 11 0 0 - 0
key ArrowDown | - - y1 y1 - y1 0.5 11 0 0 - 0
key Tab | - - e e - y1 0.5 11 0 0 - 340
move 258 30 | - r e e - y1 0.5 11 0 0 - 340
disable | - r e e - y1 0.5 11 0 0 - 340
down left | r r r - - y1 0.5 11 0 0 - 340
enable | r r r - - y1 0.5 11 0 0 - 340
key ArrowLeft | r r r r - y1 0.49 11 1 0 - 340
move 450 300 | r r r r - y1 1 11 0 0 - 340
up left | - - r r - y1 1 11 1 0 - 340
move 70 75 | - x1 r r - y1 1 11 0 0 - 340
move 260 39 | - r r r - y1 1 11 0 0 - 340
key Shift+Tab | - r b b - y1 1 11 0 0 - 340
key Tab | - r r r - y1 1 11 0 0 - 340
move 251 88 | - - r r - y1 1 11 0 0 - 340
move 200 90 | - - r r - y1 1 11 0 0 - 340
move 355 36 | - r r r - y1 1 11 0 0 - 340
key Tab | - r q q - y1 1 11 0 0 - 0
move 151 27 | - r q q - y1 1 11 0 0 - 0
strike Space | - r q q - y1 1 11 0 0 - 131
move 313 23 | - r q q - y1 1 11 0 0 - 131
key Tab | - r y1 y1 - y1 1 11 0 0 - 0
move 320 135 | - y2 y1 y1 - y1 1 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 70 75 | - x1 - - - y2 0.5 11 0 0 - 0
disable | - x1 - - - y2 0.5 11 0 0 - 0
move 380 100 | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
key ArrowRight | - - a a - y2 0.5 11 0 0 - 0
move 279 29 | - r a a - y2 0.5 11 0 0 - 0
move 200 90 | - q a a - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - q a a - y2 0.5 11 0 0 - 0
wheel 120 | - - a a - y2 0.5 11 0 0 - 120
strike Space | a - a a - y2 0.5 11 0 0 - 120
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
move 159 36 | - r e e - y2 0.5 11 0 0 - 340
key ArrowLeft | - r e e - y2 0.5 11 0 0 - 340
key Shift+Tab | - r y2 y2 - y2 0.5 11 0 0 - 0
move 302 78 | - - y2 y2 - y2 0.5 11 0 0 - 0
move 310 33 | - r y2 y2 - y2 0.5 11 0 0 - 0
key ArrowUp | - r y1 y1 - y1 0.5 11 0 0 - 0
move 283 82 | - q y1 y1 - y1 0.5 11 0 0 - 0
key Tab | - - e e - y1 0.5 11 0 0 - 340
lift Space | - - e e - y1 0.5 11 0 0 - 340
key End | - - e e - y1 0.5 11 0 0 - 350
key Tab | - - a a - y1 0.5 11 0 0 - 350
key Enter | - - a a - y1 0.5 11 0 0 a 350
key Tab | - - x1 x1 - y1 0.5 11 0 0 - 350
key Tab | - - b b - y1 0.5 11 0 0 - 350
enable | - - b b - y1 0.5 11 0 0 - 350
key Tab | - - r r - y1 0.5 11 0 0 - 350
key Shift+Tab | - - b b - y1 0.5 11 0 0 - 350
key Tab | - - r r - y1 0.5 11 0 0 - 350
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key PageDown | - - - - - y2 0.5 11 0 0 - 0
key ArrowRight | - - - - - y2 0.5 11 0 0 - 0
move 161 80 | - q - - - y2 0.5 11 0 0 - 0
key Home | - q - - - y2 0.5 11 0 0 - 0
disable | - q - - - y2 0.5 11 0 0 - 0
move 250 83 | - q - - - y2 0.5 11 0 0 - 0
key ArrowLeft | - q - - - y2 0.5 11 0 0 - 0
key Tab | - q a a - y2 0.5 11 0 0 - 0
key ArrowUp | - q a a - y2 0.5 11 0 0 - 0
key Home | - q a a - y2 0.5 11 0 0 - 0
enable | - q a a - y2 0.5 11 0 0 - 0
down left | q q q - - y2 0.5 4 0 0 - 0
key ArrowLeft | q q q q - y2 0.5 -3 0 1 - 0
move 310 33 | q q q q - y2 0.5 18 0 0 - 0
move 70 155 | q q q q - y2 0.5 -10 0 0 - 0
key Shift+Tab | q q r r - y2 0.5 -10 0 1 - 0
key Tab | q q q q - y2 0.5 -10 0 0 - 0
disable | q q q q - y2 0.5 -10 0 0 - 0
key ArrowRight | q q q q - y2 0.5 -3 0 1 - 0
move 342 102 | q q q q - y2 0.5 25 0 0 - 0
move 294 22 | q q q q - y2 0.5 18 0 0 - 0
key PageDown | q q q q - y2 0.5 11 0 1 - 0
move 380 180 | q q q q - y2 0.5 25 0 0 - 0
key Shift+Tab | q q r r - y2 0.5 25 0 1 - 0
key ArrowRight | q q r r - y2 0.51 25 1 0 - 0
move 70 155 | q q r r - y2 0.51 -10 0 0 - 0
key ArrowUp | q q r r - y2 0.52 -10 1 0 - 0
key ArrowLeft | q q r r - y2 0.51 -10 1 0 - 0
move 70 235 | q q r r - y2 0.51 -10 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 70 75 | - x1 - - - y2 0.5 11 0 0 - 0
key Home | - x1 - - - y2 0.5 11 0 0 - 0
key Tab | - x1 a a - y2 0.5 11 0 0 - 0
key ArrowUp | - x1 a a - y2 0.5 11 0 0 - 0
move 70 195 | - x4 a a - y2 0.5 11 0 0 - 0
move 217 32 | - r a a - y2 0.5 11 0 0 - 0
down left | r r r - - y2 0.295 11 0 0 - 0
move 160 88 | r r r - - y2 0.01 11 0 0 - 0
move 300 92 | r r r - - y2 0.71 11 0 0 - 0
key ArrowRight | r r r r - y2 0.72 11 1 0 - 0
key ArrowRight | r r r r - y2 0.73 11 1 0 - 0
move 200 90 | r r r r - y2 0.21 11 0 0 - 0
move 380 180 | r r r r - y2 1 11 0 0 - 0
key ArrowLeft | r r r r - y2 0.99 11 1 0 - 0
key ArrowUp | r r r r - y2 1 11 1 0 - 0
key Tab | r r q q - y2 1 11 0 0 - 0
up left | - - q q - y2 1 11 0 0 - 0
wheel -120 | - - q q - y2 1 11 0 0 - 0
move 70 115 | - x2 q q - y2 1 11 0 0 - 0
down left | x2 x2 x2 - - y2 1 11 0 0 - 0
up left | - x2 x2 - x2 y2 1 11 0 0 - 0
key PageDown | - x2 x2 x2 x2 y2 1 11 0 0 - 0
key Tab | - x2 b b x2 y2 1 11 0 0 - 0
strike Space | b x2 b b x2 y2 1 11 0 0 - 0
key Enter | - x2 b b x2 y2 1 11 0 0 b 0
wheel 120 | - x2 b b x2 y2 1 11 0 0 - 0
move 189 94 | - q b b x2 y2 1 11 0 0 - 0
move 380 180 | - - b b x2 y2 1 11 0 0 - 0
key ArrowRight | - - b b x2 y2 1 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
disable | - - - - - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - - - - - y2 0.5 11 0 0 - 0
enable | - - - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
key Tab | - - a a - y2 0.5 11 0 0 - 340
move 219 39 | - r a a - y2 0.5 11 0 0 - 340
move 380 180 | - - a a - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
key ArrowLeft | - - - - - y2 0.5 11 0 0 - 340
up left | - - - - - y2 0.5 11 0 0 - 340
key Shift+ArrowRight | - - - - - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
key Shift+Tab | - - r r - y2 0.5 11 0 0 - 340
up left | - - r r - y2 0.5 11 0 0 - 340
key ArrowRight | - - r r - y2 0.51 11 1 0 - 340
key Shift+Tab | - - b b - y2 0.51 11 0 0 - 340
down left | - - - - - y2 0.51 11 0 0 - 340
move 226 31 | - r - - - y2 0.51 11 0 0 - 340
move 380 180 | - - - - - y2 0.51 11 0 0 - 340
up left | - - - - - y2 0.51 11 0 0 - 340
strike Space | - - - - - y2 0.51 11 0 0 - 350
key Shift+ArrowRight | - - - - - y2 0.51 11 0 0 - 350
move 321 92 | - - - - - y2 0.51 11 0 0 - 350
key PageUp | - - - - - y2 0.51 11 0 0 - 219
key ArrowRight | - - - - - y2 0.51 11 0 0 - 219
key Shift+ArrowRight | - - - - - y2 0.51 11 0 0 - 219
key End | - - - - - y2 0.51 11 0 0 - 350
key Shift+Tab | - - r r - y2 0.51 11 0 0 - 350
move 161 22 | - r r r - y2 0.51 11 0 0 - 350
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 70 195 | - x4 - - - y2 0.5 11 0 0 - 0
key Tab | - x4 a a - y2 0.5 11 0 0 - 0
move 243 21 | - r a a - y2 0.5 11 0 0 - 0
key ArrowLeft | - r a a - y2 0.5 11 0 0 - 0
move 269 100 | - - a a - y2 0.5 11 0 0 - 0
move 310 33 | - r a a - y2 0.5 11 0 0 - 0
strike Space | a r a a - y2 0.5 11 0 0 - 0
key PageDown | a r a a - y2 0.5 11 0 0 - 0
move 258 30 | a r a a - y2 0.5 11 0 0 - 0
lift Space | - r a a - y2 0.5 11 0 0 a 0
key Shift+Tab | - r e e - y2 0.5 11 0 0 - 340
wheel -120 | - r e e - y2 0.5 11 0 0 - 340
key Enter | - r e e - y2 0.5 11 0 0 e 340
disable | - r e e - y2 0.5 11 0 0 - 340
move 70 35 | - a e e - y2 0.5 11 0 0 - 340
key ArrowLeft | - a e e - y2 0.5 11 0 0 - 340
enable | - a e e - y2 0.5 11 0 0 - 340
down left | a a a - - y2 0.5 11 0 0 - 340
move 387 81 | a - a - - y2 0.5 11 0 0 - 340
move 320 135 | a - a - - y2 0.5 11 0 0 - 340
move 353 103 | a - a - - y2 0.5 11 0 0 - 340
move 300 92 | a - a - - y2 0.5 11 0 0 - 340
key ArrowDown | a - a a - y2 0.5 11 0 0 - 340
move 380 180 | a - a a - y2 0.5 11 0 0 - 340
up left | - - a a - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
key ArrowUp | - - - - - y2 0.5 11 0 0 - 300
key ArrowLeft | - - - - - y2 0.5 11 0 0 - 300
move 450 300 | - - - - - y2 0.5 11 0 0 - 300
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
move 320 135 | - - e e - y2 0.5 11 0 0 - 340
key Tab | - - a a - y2 0.5 11 0 0 - 340
move 328 25 | - r a a - y2 0.5 11 0 0 - 340
disable | - r a a - y2 0.5 11 0 0 - 340
wheel -120 | - r a a - y2 0.5 11 0 0 - 340
down left | r r r - - y2 0.85 11 0 0 - 340
up left | - r r - - y2 0.85 11 1 0 - 340
key ArrowUp | - r r r - y2 0.86 11 1 0 - 340
move 305 26 | - r r r - y2 0.86 11 0 0 - 340
strike Space | - r r r - y2 0.86 11 0 0 - 340
key ArrowRight | - r r r - y2 0.87 11 1 0 - 340
key ArrowLeft | - r r r - y2 0.86 11 1 0 - 340
key ArrowLeft | - r r r - y2 0.85 11 1 0 - 340
key Tab | - r q q - y2 0.85 11 0 0 - 0
key Shift+Tab | - r r r - y2 0.85 11 0 0 - 0
move 258 30 | - r r r - y2 0.85 11 0 0 - 0
key Shift+Tab | - r b b - y2 0.85 11 0 0 - 0
move 211 89 | - q b b - y2 0.85 11 0 0 - 0
move 341 83 | - q b b - y2 0.85 11 0 0 - 0
move 226 86 | - q b b - y2 0.85 11 0 0 - 0
lift Space | - q b b - y2 0.85 11 0 0 - 0
strike Space | b q b b - y2 0.85 11 0 0 - 0
key ArrowRight | b q b b - y2 0.85 11 0 0 - 0
key ArrowLeft | b q b b - y2 0.85 11 0 0 - 0
move 355 31 | b r b b - y2 0.85 11 0 0 - 0
key ArrowRight | b r b b - y2 0.85 11 0 0 - 0
move 380 180 | b - b b - y2 0.85 11 0 0 - 0
move 70 115 | b x2 b b - y2 0.85 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key ArrowRight | - - - - - y2 0.5 11 0 0 - 0
key ArrowDown | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
key ArrowDown | - - a a - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
move 200 135 | - y1 - - - y2 0.5 11 0 0 - 0
move 200 90 | - q - - - y2 0.5 11 0 0 - 0
move 315 36 | - r - - - y2 0.5 11 0 0 - 0
move 70 155 | - x3 - - - y2 0.5 11 0 0 - 0
key Tab | - x3 a a - y2 0.5 11 0 0 - 0
key Tab | - x3 x1 x1 - y2 0.5 11 0 0 - 0
key Tab | - x3 b b - y2 0.5 11 0 0 - 0
key PageDown | - x3 b b - y2 0.5 11 0 0 - 0
key PageUp | - x3 b b - y2 0.5 11 0 0 - 0
key Tab | - x3 r r - y2 0.5 11 0 0 - 0
up left | - x3 r r - y2 0.5 11 0 0 - 0
disable | - x3 r r - y2 0.5 11 0 0 - 0
key ArrowDown | - x3 r r - y2 0.49 11 1 0 - 0
move 264 35 | - r r r - y2 0.49 11 0 0 - 0
down left | r r r r - y2 0.53 11 0 0 - 0
move 70 75 | r r r r - y2 0 11 0 0 - 0
move 70 35 | r r r r - y2 0 11 0 0 - 0
key Enter | r r r r - y2 0 11 1 0 - 0
up left | - a r r - y2 0 11 0 0 - 0
move 380 180 | - - r r - y2 0 11 0 0 - 0
move 258 77 | - - r r - y2 0 11 0 0 - 0
move 356 86 | - q r r - y2 0 11 0 0 - 0
move 260 25 | - r r r - y2 0 11 0 0 - 0
move 380 180 | - - r r - y2 0 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
move 173 79 | - - a a - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
move 200 90 | - q - - - y2 0.5 11 0 0 - 0
wheel -120 | - q - - - y2 0.5 11 0 0 - 0
key Enter | - q - - - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - q - - - y2 0.5 11 0 0 - 0
key ArrowUp | - q - - - y2 0.5 11 0 0 - 0
key End | - - - - - y2 0.5 11 0 0 - 350
key Tab | - q q q - y2 0.5 11 0 0 - 0
key PageUp | - q q q - y2 0.5 18 0 1 - 0
key ArrowRight | - q q q - y2 0.5 25 0 1 - 0
up left | - q q q - y2 0.5 25 0 0 - 0
down left | q q q q - y2 0.5 -3 0 0 - 0
key ArrowUp | q q q q - y2 0.5 4 0 1 - 0
up left | - q q q - y2 0.5 4 0 0 - 0
key Shift+ArrowRight | - q q q - y2 0.5 11 0 1 - 0
move 70 155 | - x3 q q - y2 0.5 11 0 0 - 0
move 301 81 | - q q q - y2 0.5 11 0 0 - 0
key PageUp | - q q q - y2 0.5 18 0 1 - 0
key ArrowUp | - q q q - y2 0.5 25 0 1 - 0
key Shift+ArrowRight | - q q q - y2 0.5 25 0 0 - 0
key PageDown | - q q q - y2 0.5 18 0 1 - 0
strike Space | - - q q - y2 0.5 18 0 0 - 131
move 210 30 | - r q q - y2 0.5 18 0 0 - 131
key ArrowLeft | - r q q - y2 0.5 11 0 1 - 131
key Tab | - r y2 y2 - y2 0.5 11 0 0 - 0
key ArrowDown | - r y3 y3 - y3 0.5 11 0 0 - 240
key Tab | - r e e - y3 0.5 11 0 0 - 340
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 258 30 | - r - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - r e e - y2 0.5 11 0 0 - 340
key ArrowRight | - r e e - y2 0.5 11 0 0 - 340
move 337 88 | - - e e - y2 0.5 11 0 0 - 340
strike Space | e - e e - y2 0.5 11 0 0 - 340
move 70 35 | e a e e - y2 0.5 11 0 0 - 340
key ArrowRight | e a e e - y2 0.5 11 0 0 - 340
move 229 97 | e - e e - y2 0.5 11 0 0 - 340
key Shift+Tab | - q y2 y2 - y2 0.5 11 0 0 - 0
move 310 38 | - r y2 y2 - y2 0.5 11 0 0 - 0
key Home | - r y2 y2 - y2 0.5 11 0 0 - 0
move 159 21 | - r y2 y2 - y2 0.5 11 0 0 - 0
wheel 120 | - r y2 y2 - y2 0.5 11 0 0 - 0
key Home | - r y2 y2 - y2 0.5 11 0 0 - 0
key ArrowLeft | - r y1 y1 - y1 0.5 11 0 0 - 0
move 313 21 | - r y1 y1 - y1 0.5 11 0 0 - 0
move 323 95 | - q y1 y1 - y1 0.5 11 0 0 - 0
disable | - q y1 y1 - y1 0.5 11 0 0 - 0
key PageUp | - q y1 y1 - y1 0.5 11 0 0 - 0
key Home | - q y1 y1 - y1 0.5 11 0 0 - 0
move 251 33 | - r y1 y1 - y1 0.5 11 0 0 - 0
key ArrowLeft | - r y3 y3 - y3 0.5 11 0 0 - 240
lift Space | - r y3 y3 - y3 0.5 11 0 0 - 240
key PageDown | - r y3 y3 - y3 0.5 11 0 0 - 350
key ArrowRight | - r y1 y1 - y1 0.5 11 0 0 - 0
move 360 79 | - - y1 y1 - y1 0.5 11 0 0 - 0
strike Space | y1 - y1 y1 - y1 0.5 11 0 0 - 0
enable | y1 - y1 y1 - y1 0.5 11 0 0 - 0
key ArrowRight | - - y2 y2 - y2 0.5 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key Home | - - - - - y2 0.5 11 0 0 - 0
move 300 92 | - q - - - y2 0.5 11 0 0 - 0
key Tab | - q a a - y2 0.5 11 0 0 - 0
key PageUp | - q a a - y2 0.5 11 0 0 - 0
move 228 76 | - - a a - y2 0.5 11 0 0 - 0
move 258 30 | - r a a - y2 0.5 11 0 0 - 0
down left | r r r - - y2 0.5 11 0 0 - 0
move 310 33 | r r r - - y2 0.76 11 0 0 - 0
disable | r r r - - y2 0.76 11 0 0 - 0
key ArrowRight | r r r r - y2 0.77 11 1 0 - 0
move 226 38 | r r r r - y2 0.34 11 0 0 - 0
key Tab | r r q q - y2 0.34 11 1 0 - 0
key ArrowLeft | r r q q - y2 0.34 4 0 1 - 0
key ArrowDown | r r q q - y2 0.34 -3 0 1 - 0
wheel 120 | r r q q - y2 0.34 -3 0 0 - 0
up left | - r q q - y2 0.34 -3 0 0 - 0
key Shift+ArrowRight | - r q q - y2 0.34 4 0 1 - 0
key Shift+Tab | - r r r - y2 0.34 4 0 0 - 0
down left | r r r r - y2 0.34 4 0 0 - 0
key ArrowRight | r r r r - y2 0.35 4 1 0 - 0
key ArrowRight | r r r r - y2 0.36 4 1 0 - 0
key Tab | r r q q - y2 0.36 4 0 0 - 0
move 158 104 | r r q q - y2 0 4 0 0 - 0
enable | r r q q - y2 0 4 0 0 - 0
move 258 30 | r r q q - y2 0.5 4 0 0 - 0
move 380 180 | r r q q - y2 1 4 0 0 - 0
key ArrowLeft | r r q q - y2 1 -3 0 1 - 0
up left | - - q q - y2 1 -3 1 0 - 0
key Tab | - - y2 y2 - y2 1 -3 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - - - - - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
up left | - - - - - y2 0.5 11 0 0 - 0
key ArrowRight | - - - - - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
up left | - - e e - y2 0.5 11 0 0 - 340
move 70 35 | - a e e - y2 0.5 11 0 0 - 340
move 70 235 | - b e e - y2 0.5 11 0 0 - 340
move 200 90 | - - e e - y2 0.5 11 0 0 - 340
move 70 195 | - x4 e e - y2 0.5 11 0 0 - 340
move 70 75 | - x1 e e - y2 0.5 11 0 0 - 340
strike Space | e x1 e e - y2 0.5 11 0 0 - 340
key Shift+Tab | - x1 y2 y2 - y2 0.5 11 0 0 - 0
key PageDown | - x1 y2 y2 - y2 0.5 11 0 0 - 131
move 333 96 | - - y2 y2 - y2 0.5 11 0 0 - 131
key Shift+Tab | - q q q - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - q q q - y2 0.5 18 0 1 - 0
key Tab | - q y2 y2 - y2 0.5 18 0 0 - 0
key Tab | - - e e - y2 0.5 18 0 0 - 340
move 300 92 | - - e e - y2 0.5 18 0 0 - 340
key PageDown | - - e e - y2 0.5 18 0 0 - 350
key ArrowLeft | - - e e - y2 0.5 18 0 0 - 350
key ArrowLeft | - - e e - y2 0.5 18 0 0 - 350
disable | - - e e - y2 0.5 18 0 0 - 350
lift Space | - - e e - y2 0.5 18 0 0 - 350
down left | - - - - - y2 0.5 18 0 0 - 350
move 228 28 | - r - - - y2 0.5 18 0 0 - 350
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key Enter | - - - - - y2 0.5 11 0 0 - 0
move 199 33 | - r - - - y2 0.5 11 0 0 - 0
down left | r r r - - y2 0.205 11 0 0 - 0
up left | - r r - - y2 0.205 11 1 0 - 0
key Tab | - r q q - y2 0.205 11 0 0 - 0
strike Space | - r q q - y2 0.205 11 0 0 - 131
move 358 87 | - - q q - y2 0.205 11 0 0 - 131
move 300 92 | - - q q - y2 0.205 11 0 0 - 131
move 450 300 | - - q q - y2 0.205 11 0 0 - 131
move 70 35 | - a q q - y2 0.205 11 0 0 - 131
key PageDown | - a q q - y2 0.205 4 0 1 - 131
move 191 79 | - - q q - y2 0.205 4 0 0 - 131
wheel -120 | - q q q - y2 0.205 4 0 0 - 11
wheel 120 | - - q q - y2 0.205 4 0 0 - 131
move 70 75 | - x1 q q - y2 0.205 4 0 0 - 131
move 70 235 | - b q q - y2 0.205 4 0 0 - 131
key ArrowRight | - b q q - y2 0.205 11 0 1 - 131
key Tab | - b y2 y2 - y2 0.205 11 0 0 - 0
move 200 32 | - r y2 y2 - y2 0.205 11 0 0 - 0
key Tab | - r e e - y2 0.205 11 0 0 - 340
lift Space | - r e e - y2 0.205 11 0 0 - 340
move 277 94 | - - e e - y2 0.205 11 0 0 - 340
key Tab | - - a a - y2 0.205 11 0 0 - 340
disable | - - a a - y2 0.205 11 0 0 - 340
move 378 75 | - - a a - y2 0.205 11 0 0 - 340
strike Space | a - a a - y2 0.205 11 0 0 - 340
key PageDown | a - a a - y2 0.205 11 0 0 - 340
key Shift+Tab | - - e e - y2 0.205 11 0 0 - 340
key Tab | - - a a - y2 0.205 11 0 0 - 340
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
up left | - - - - - y2 0.5 11 0 0 - 0
strike Space | - - - - - y2 0.5 11 0 0 - 0
disable | - - - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
lift Space | - - e e - y2 0.5 11 0 0 - 340
key ArrowRight | - - e e - y2 0.5 11 0 0 - 340
key Home | - - e e - y2 0.5 11 0 0 - 0
move 226 84 | - q e e - y2 0.5 11 0 0 - 0
down left | q q q - - y2 0.5 4 0 0 - 0
enable | q q q - - y2 0.5 4 0 0 - 0
key ArrowUp | q q q q - y2 0.5 11 0 0 - 0
up left | - q q q - y2 0.5 11 0 0 - 0
key PageDown | - q q q - y2 0.5 4 0 1 - 0
key End | - q q q - y2 0.5 25 0 1 - 0
key ArrowRight | - q q q - y2 0.5 25 0 0 - 0
move 380 180 | - - q q - y2 0.5 25 0 0 - 0
key Tab | - - y2 y2 - y2 0.5 25 0 0 - 0
move 310 33 | - r y2 y2 - y2 0.5 25 0 0 - 0
down left | r r r - - y2 0.76 25 0 0 - 0
key ArrowRight | r r r r - y2 0.77 25 1 0 - 0
move 320 135 | r r r r - y2 0.81 25 0 0 - 0
key ArrowUp | r r r r - y2 0.82 25 1 0 - 0
key ArrowRight | r r r r - y2 0.83 25 1 0 - 0
move 70 115 | r r r r - y2 0 25 0 0 - 0
key ArrowUp | r r r r - y2 0.01 25 1 0 - 0
move 70 35 | r r r r - y2 0 25 0 0 - 0
move 380 180 | r r r r - y2 1 25 0 0 - 0
move 200 90 | r r r r - y2 0.21 25 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 300 92 | - q - - - y2 0.5 11 0 0 - 0
key Tab | - q a a - y2 0.5 11 0 0 - 0
strike Space | a q a a - y2 0.5 11 0 0 - 0
disable | a q a a - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | a q a a - y2 0.5 11 0 0 - 0
key PageUp | a q a a - y2 0.5 11 0 0 - 0
key ArrowRight | a q a a - y2 0.5 11 0 0 - 0
lift Space | - q a a - y2 0.5 11 0 0 a 0
key Tab | - q x1 x1 - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - q x4 x4 x4 y2 0.5 11 0 0 - 0
key ArrowLeft | - q x1 x1 x1 y2 0.5 11 0 0 - 0
key Tab | - q b b x1 y2 0.5 11 0 0 - 0
down left | q q q - x1 y2 0.5 18 0 0 - 0
up left | - q q - x1 y2 0.5 18 0 1 - 0
wheel 120 | - - q - x1 y2 0.5 18 0 0 - 120
key End | - - q q x1 y2 0.5 25 0 1 - 120
down left | - - - - x1 y2 0.5 25 0 0 - 120
key ArrowLeft | - - - - x1 y2 0.5 25 0 0 - 120
key Tab | - q q q x1 y2 0.5 25 0 0 - 0
up left | - q q q x1 y2 0.5 25 0 0 - 0
move 300 92 | - q q q x1 y2 0.5 25 0 0 - 0
key PageDown | - q q q x1 y2 0.5 18 0 1 - 0
key Shift+ArrowRight | - q q q x1 y2 0.5 25 0 1 - 0
key Tab | - q y2 y2 x1 y2 0.5 25 0 0 - 0
key Enter | - q y2 y2 x1 y2 0.5 25 0 0 - 0
move 258 30 | - r y2 y2 x1 y2 0.5 25 0 0 - 0
move 70 35 | - a y2 y2 x1 y2 0.5 25 0 0 - 0
down left | a a a - x1 y2 0.5 25 0 0 - 0
move 258 39 | a r a - x1 y2 0.5 25 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 210 30 | - r - - - y2 0.5 11 0 0 - 0
down left | r r r - - y2 0.26 11 0 0 - 0
key ArrowLeft | r r r r - y2 0.25 11 1 0 - 0
key End | r r r r - y2 1 11 1 0 - 0
move 70 115 | r r r r - y2 0 11 0 0 - 0
up left | - x2 r r - y2 0 11 1 0 - 0
key PageUp | - x2 r r - y2 0.1 11 1 0 - 0
key ArrowRight | - x2 r r - y2 0.11 11 1 0 - 0
move 70 235 | - b r r - y2 0.11 11 0 0 - 0
key Shift+Tab | - b b b - y2 0.11 11 0 0 - 0
move 161 104 | - - b b - y2 0.11 11 0 0 - 0
down left | - - - - - y2 0.11 11 0 0 - 0
disable | - - - - - y2 0.11 11 0 0 - 0
key End | - - - - - y2 0.11 11 0 0 - 350
move 295 33 | - r - - - y2 0.11 11 0 0 - 350
key Enter | - r - - - y2 0.11 11 0 0 - 350
move 353 25 | - r - - - y2 0.11 11 0 0 - 350
key ArrowUp | - r - - - y2 0.11 11 0 0 - 310
key PageDown | - r - - - y2 0.11 11 0 0 - 350
up left | - r - - - y2 0.11 11 0 0 - 350
key Tab | - r q q - y2 0.11 11 0 0 - 0
wheel -120 | - r q q - y2 0.11 11 0 0 - 0
key Shift+Tab | - r r r - y2 0.11 11 0 0 - 0
key Tab | - r q q - y2 0.11 11 0 0 - 0
wheel -120 | - r q q - y2 0.11 11 0 0 - 0
move 189 83 | - q q q - y2 0.11 11 0 0 - 0
enable | - q q q - y2 0.11 11 0 0 - 0
move 70 155 | - x3 q q - y2 0.11 11 0 0 - 0
strike Space | - x3 q q - y2 0.11 11 0 0 - 131
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 300 92 | - q - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
key Tab | - - a a - y2 0.5 11 0 0 - 340
key ArrowLeft | - - a a - y2 0.5 11 0 0 - 340
key Tab | - - x1 x1 - y2 0.5 11 0 0 - 340
key Shift+Tab | - - a a - y2 0.5 11 0 0 - 340
key Home | - - a a - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
up left | - - - - - y2 0.5 11 0 0 - 340
move 238 39 | - r - - - y2 0.5 11 0 0 - 340
key End | - r - - - y2 0.5 11 0 0 - 350
move 337 79 | - - - - - y2 0.5 11 0 0 - 350
key ArrowRight | - - - - - y2 0.5 11 0 0 - 350
move 335 81 | - - - - - y2 0.5 11 0 0 - 350
move 70 235 | - b - - - y2 0.5 11 0 0 - 350
key Tab | - b q q - y2 0.5 11 0 0 - 0
key ArrowLeft | - b q q - y2 0.5 4 0 1 - 0
key Shift+ArrowRight | - b q q - y2 0.5 11 0 1 - 0
key ArrowLeft | - b q q - y2 0.5 4 0 1 - 0
key Shift+Tab | - b r r - y2 0.5 4 0 0 - 0
move 235 20 | - r r r - y2 0.5 4 0 0 - 0
move 349 88 | - q r r - y2 0.5 4 0 0 - 0
move 224 31 | - r r r - y2 0.5 4 0 0 - 0
wheel -120 | - r r r - y2 0.5 4 0 0 - 0
key Home | - r r r - y2 0 4 1 0 - 0
key Home | - r r r - y2 0 4 0 0 - 0
key PageUp | - r r r - y2 0.1 4 1 0 - 0
down left | r r r r - y2 0.33 4 0 0 - 0
key Home | r r r r - y2 0 4 1 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 240 79 | - - - - - y2 0.5 11 0 0 - 0
move 210 30 | - r - - - y2 0.5 11 0 0 - 0
down left | r r r - - y2 0.26 11 0 0 - 0
up left | - r r - - y2 0.26 11 1 0 - 0
move 300 92 | - q r - - y2 0.26 11 0 0 - 0
down left | q q q - - y2 0.26 18 0 0 - 0
key Tab | q q y2 y2 - y2 0.26 18 0 1 - 0
key ArrowUp | q q y1 y1 - y1 0.26 18 0 0 - 0
move 200 135 | q q y1 y1 - y1 0.26 -3 0 0 - 0
key Home | q q y1 y1 - y1 0.26 -3 0 0 - 0
key Tab | q q e e - y1 0.26 -3 0 0 - 340
move 380 180 | q q e e - y1 0.26 25 0 0 - 340
key Tab | q q a a - y1 0.26 25 0 0 - 340
key Shift+ArrowRight | q q a a - y1 0.26 25 0 0 - 340
up left | - - a a - y1 0.26 25 0 1 - 340
move 178 93 | - - a a - y1 0.26 25 0 0 - 340
down left | - - - - - y1 0.26 25 0 0 - 340
key Shift+Tab | - - r r - y1 0.26 25 0 0 - 340
key Tab | - q q q - y1 0.26 25 0 0 - 0
up left | - q q q - y1 0.26 25 0 0 - 0
strike Space | - - q q - y1 0.26 25 0 0 - 131
key ArrowLeft | - - q q - y1 0.26 18 0 1 - 131
lift Space | - - q q - y1 0.26 18 0 0 - 131
key ArrowLeft | - - q q - y1 0.26 11 0 1 - 131
move 172 79 | - - q q - y1 0.26 11 0 0 - 131
down left | - - - - - y1 0.26 11 0 0 - 131
disable | - - - - - y1 0.26 11 0 0 - 131
move 278 29 | - r - - - y1 0.26 11 0 0 - 131
move 326 102 | - - - - - y1 0.26 11 0 0 - 131
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
disable | - - - - - y2 0.5 11 0 0 - 0
move 70 235 | - b - - - y2 0.5 11 0 0 - 0
move 320 135 | - y2 - - - y2 0.5 11 0 0 - 0
key PageUp | - y2 - - - y2 0.5 11 0 0 - 0
move 70 115 | - x2 - - - y2 0.5 11 0 0 - 0
wheel -120 | - x2 - - - y2 0.5 11 0 0 - 0
move 200 90 | - q - - - y2 0.5 11 0 0 - 0
strike Space | - q - - - y2 0.5 11 0 0 - 0
lift Space | - q - - - y2 0.5 11 0 0 - 0
strike Space | - q - - - y2 0.5 11 0 0 - 0
move 240 78 | - - - - - y2 0.5 11 0 0 - 0
key PageDown | - - - - - y2 0.5 11 0 0 - 0
key ArrowDown | - - - - - y2 0.5 11 0 0 - 0
move 200 90 | - q - - - y2 0.5 11 0 0 - 0
key Tab | - q a a - y2 0.5 11 0 0 - 0
move 258 30 | - r a a - y2 0.5 11 0 0 - 0
move 70 195 | - x4 a a - y2 0.5 11 0 0 - 0
key Enter | - x4 a a - y2 0.5 11 0 0 a 0
key Tab | - x4 x1 x1 - y2 0.5 11 0 0 - 0
move 300 92 | - q x1 x1 - y2 0.5 11 0 0 - 0
move 283 85 | - q x1 x1 - y2 0.5 11 0 0 - 0
key Enter | - q x1 x1 - y2 0.5 11 0 0 - 0
lift Space | - q x1 x1 - y2 0.5 11 0 0 - 0
key ArrowLeft | - q x4 x4 x4 y2 0.5 11 0 0 - 0
key Tab | - q b b x4 y2 0.5 11 0 0 - 0
down left | q q q - x4 y2 0.5 11 0 0 - 0
up left | - q q - x4 y2 0.5 11 0 0 - 0
move 70 35 | - a q - x4 y2 0.5 11 0 0 - 0
move 70 155 | - x3 q - x4 y2 0.5 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 191 32 | - r - - - y2 0.5 11 0 0 - 0
strike Space | - r - - - y2 0.5 11 0 0 - 0
lift Space | - r - - - y2 0.5 11 0 0 - 0
down left | r r r - - y2 0.165 11 0 0 - 0
key Tab | r r q q - y2 0.165 11 1 0 - 0
move 200 135 | r r q q - y2 0.21 11 0 0 - 0
up left | - y1 q q - y2 0.21 11 1 0 - 0
key ArrowRight | - y1 q q - y2 0.21 18 0 1 - 0
move 160 26 | - r q q - y2 0.21 18 0 0 - 0
down left | r r r - - y2 0.01 18 0 0 - 0
move 176 37 | r r r - - y2 0.09 18 0 0 - 0
key ArrowLeft | r r r r - y2 0.08 18 1 0 - 0
move 189 86 | r r r r - y2 0.155 18 0 0 - 0
move 186 24 | r r r r - y2 0.14 18 0 0 - 0
move 200 135 | r r r r - y2 0.21 18 0 0 - 0
move 351 33 | r r r r - y2 0.965 18 0 0 - 0
key ArrowDown | r r r r - y2 0.955 18 1 0 - 0
key Tab | r r q q - y2 0.955 18 0 0 - 0
up left | - r q q - y2 0.955 18 0 0 - 0
key Tab | - r y2 y2 - y2 0.955 18 0 0 - 0
key Shift+ArrowRight | - r y3 y3 - y3 0.955 18 0 0 - 240
move 228 28 | - r y3 y3 - y3 0.955 18 0 0 - 240
move 380 180 | - - y3 y3 - y3 0.955 18 0 0 - 240
key Tab | - - e e - y3 0.955 18 0 0 - 340
key Tab | - - a a - y3 0.955 18 0 0 - 340
key PageUp | - - a a - y3 0.955 18 0 0 - 340
move 172 28 | - r a a - y3 0.955 18 0 0 - 340
move 378 90 | - - a a - y3 0.955 18 0 0 - 340
key ArrowUp | - - a a - y3 0.955 18 0 0 - 340
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key ArrowLeft | - - - - - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
key PageUp | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
move 70 235 | - b a a - y2 0.5 11 0 0 - 0
key Shift+Tab | - b e e - y2 0.5 11 0 0 - 340
key Tab | - b a a - y2 0.5 11 0 0 - 340
up left | - b a a - y2 0.5 11 0 0 - 340
key ArrowUp | - b a a - y2 0.5 11 0 0 - 340
move 300 92 | - - a a - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
key ArrowLeft | - - - - - y2 0.5 11 0 0 - 340
key Tab | - q q q - y2 0.5 11 0 0 - 0
move 315 87 | - q q q - y2 0.5 11 0 0 - 0
move 70 235 | - b q q - y2 0.5 11 0 0 - 0
key PageDown | - b q q - y2 0.5 4 0 1 - 0
key ArrowRight | - b q q - y2 0.5 11 0 1 - 0
key End | - b q q - y2 0.5 25 0 1 - 0
move 263 99 | - q q q - y2 0.5 25 0 0 - 0
move 200 135 | - y1 q q - y2 0.5 25 0 0 - 0
move 371 86 | - q q q - y2 0.5 25 0 0 - 0
move 186 34 | - r q q - y2 0.5 25 0 0 - 0
key ArrowDown | - r q q - y2 0.5 18 0 1 - 0
key End | - r q q - y2 0.5 25 0 1 - 0
key Shift+Tab | - r r r - y2 0.5 25 0 0 - 0
key Tab | - r q q - y2 0.5 25 0 0 - 0
up left | - r q q - y2 0.5 25 0 0 - 0
down left | r r r - - y2 0.14 25 0 0 - 0
key End | r r r r - y2 1 25 1 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key PageDown | - - - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
move 310 33 | - r e e - y2 0.5 11 0 0 - 340
move 204 32 | - r e e - y2 0.5 11 0 0 - 340
move 208 100 | - - e e - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
move 191 31 | - r - - - y2 0.5 11 0 0 - 340
key Shift+Tab | - r r r - y2 0.5 11 0 0 - 340
key Tab | - r q q - y2 0.5 11 0 0 - 0
up left | - r q q - y2 0.5 11 0 0 - 0
down left | r r r - - y2 0.165 11 0 0 - 0
key End | r r r r - y2 1 11 1 0 - 0
move 286 39 | r r r r - y2 0.64 11 0 0 - 0
move 210 30 | r r r r - y2 0.26 11 0 0 - 0
key Shift+Tab | r r b b - y2 0.26 11 1 0 - 0
key Home | r r b b - y2 0.26 11 0 0 - 0
key PageUp | r r b b - y2 0.26 11 0 0 - 0
move 366 103 | r r b b - y2 1 11 0 0 - 0
key PageDown | r r b b - y2 1 11 0 0 - 0
move 157 36 | r r b b - y2 0 11 0 0 - 0
key Shift+ArrowRight | r r b b - y2 0 11 0 0 - 0
key ArrowLeft | r r b b - y2 0 11 0 0 - 0
disable | r r b b - y2 0 11 0 0 - 0
key Enter | r r b b - y2 0 11 0 0 b 0
key Home | r r b b - y2 0 11 0 0 - 0
key PageDown | r r b b - y2 0 11 0 0 - 0
key Shift+ArrowRight | r r b b - y2 0 11 0 0 - 0
move 227 30 | r r b b - y2 0.345 11 0 0 - 0
up left | - r b b - y2 0.345 11 1 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
key ArrowUp | - - a a - y2 0.5 11 0 0 - 0
key End | - - a a - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
disable | - - - - - y2 0.5 11 0 0 - 0
up left | - - - - - y2 0.5 11 0 0 - 0
key Home | - - - - - y2 0.5 11 0 0 - 0
enable | - - - - - y2 0.5 11 0 0 - 0
strike Space | - - - - - y2 0.5 11 0 0 - 0
key ArrowRight | - - - - - y2 0.5 11 0 0 - 0
move 258 30 | - r - - - y2 0.5 11 0 0 - 0
key PageUp | - r - - - y2 0.5 11 0 0 - 0
move 277 23 | - r - - - y2 0.5 11 0 0 - 0
key ArrowLeft | - r - - - y2 0.5 11 0 0 - 0
key PageUp | - r - - - y2 0.5 11 0 0 - 0
move 210 36 | - r - - - y2 0.5 11 0 0 - 0
key ArrowRight | - r - - - y2 0.5 11 0 0 - 0
move 200 135 | - y1 - - - y2 0.5 11 0 0 - 0
key Tab | - y1 a a - y2 0.5 11 0 0 - 0
move 263 39 | - r a a - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - r a a - y2 0.5 11 0 0 - 0
lift Space | - r a a - y2 0.5 11 0 0 - 0
strike Space | a r a a - y2 0.5 11 0 0 - 0
key Tab | - r x1 x1 - y2 0.5 11 0 0 - 0
key Tab | - r b b - y2 0.5 11 0 0 - 0
move 337 84 | - q b b - y2 0.5 11 0 0 - 0
move 70 235 | - b b b - y2 0.5 11 0 0 - 0
move 300 92 | - q b b - y2 0.5 11 0 0 - 0
key PageDown | - q b b - y2 0.5 11 0 0 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key End | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
move 159 36 | - r a a - y2 0.5 11 0 0 - 0
key Home | - r a a - y2 0.5 11 0 0 - 0
strike Space | a r a a - y2 0.5 11 0 0 - 0
key ArrowRight | a r a a - y2 0.5 11 0 0 - 0
key Enter | - r a a - y2 0.5 11 0 0 a 0
wheel 120 | - r a a - y2 0.5 11 0 0 - 0
wheel 120 | - r a a - y2 0.5 11 0 0 - 0
move 324 87 | - q a a - y2 0.5 11 0 0 - 0
lift Space | - q a a - y2 0.5 11 0 0 - 0
move 246 80 | - q a a - y2 0.5 11 0 0 - 0
strike Space | a q a a - y2 0.5 11 0 0 - 0
key End | a q a a - y2 0.5 11 0 0 - 0
move 188 20 | a r a a - y2 0.5 11 0 0 - 0
key Tab | - r x1 x1 - y2 0.5 11 0 0 - 0
lift Space | - r x1 x1 - y2 0.5 11 0 0 - 0
key PageDown | - r x1 x1 - y2 0.5 11 0 0 - 0
key ArrowRight | - r x2 x2 x2 y2 0.5 11 0 0 - 0
wheel 120 | - r x2 x2 x2 y2 0.5 11 0 0 - 0
strike Space | x2 r x2 x2 x2 y2 0.5 11 0 0 - 0
move 200 90 | x2 q x2 x2 x2 y2 0.5 11 0 0 - 0
lift Space | - q x2 x2 x2 y2 0.5 11 0 0 - 0
move 307 36 | - r x2 x2 x2 y2 0.5 11 0 0 - 0
move 200 90 | - q x2 x2 x2 y2 0.5 11 0 0 - 0
key Tab | - q b b x2 y2 0.5 11 0 0 - 0
key Enter | - q b b x2 y2 0.5 11 0 0 b 0
down left | q q q - x2 y2 0.5 -3 0 0 - 0
key Home | q q q q x2 y2 0.5 -10 0 1 - 0
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
key ArrowLeft | - - e e - y2 0.5 11 0 0 - 340
up left | - - e e - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
key End | - - - - - y2 0.5 11 0 0 - 340
key ArrowDown | - - - - - y2 0.5 11 0 0 - 340
key Tab | - - a a - y2 0.5 11 0 0 - 340
key Shift+ArrowRight | - - a a - y2 0.5 11 0 0 - 340
move 284 96 | - - a a - y2 0.5 11 0 0 - 340
move 450 300 | - - a a - y2 0.5 11 0 0 - 340
key Enter | - - a a - y2 0.5 11 0 0 a 340
up left | - - a a - y2 0.5 11 0 0 - 340
move 70 195 | - x4 a a - y2 0.5 11 0 0 - 340
key Tab | - x4 x1 x1 - y2 0.5 11 0 0 - 340
key Tab | - x4 b b - y2 0.5 11 0 0 - 340
down left | x4 x4 x4 - - y2 0.5 11 0 0 - 340
wheel -120 | x4 x4 x4 - - y2 0.5 11 0 0 - 340
move 380 180 | x4 - x4 - - y2 0.5 11 0 0 - 340
move 70 195 | x4 x4 x4 - - y2 0.5 11 0 0 - 340
up left | - x4 x4 - x4 y2 0.5 11 0 0 - 340
move 237 82 | - - x4 - x4 y2 0.5 11 0 0 - 340
move 348 99 | - - x4 - x4 y2 0.5 11 0 0 - 340
key PageUp | - - x4 x4 x4 y2 0.5 11 0 0 - 340
strike Space | x4 - x4 x4 x4 y2 0.5 11 0 0 - 340
key ArrowUp | - - x2 x2 x2 y2 0.5 11 0 0 - 340
move 192 36 | - r x2 x2 x2 y2 0.5 11 0 0 - 340
key Enter | - r x2 x2 x2 y2 0.5 11 0 0 - 340
wheel -120 | - r x2 x2 x2 y2 0.5 11 0 0 - 340
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
move 70 75 | - x1 - - - y2 0.5 11 0 0 - 0
key Enter | - x1 - - - y2 0.5 11 0 0 - 0
key ArrowLeft | - x1 - - - y2 0.5 11 0 0 - 0
down left | x1 x1 x1 - - y2 0.5 11 0 0 - 0
key Tab | - x1 b b - y2 0.5 11 0 0 - 0
move 177 103 | - - b b - y2 0.5 11 0 0 - 0
key Tab | - - r r - y2 0.5 11 0 0 - 0
key End | - - r r - y2 1 11 1 0 - 0
move 320 135 | - y2 r r - y2 1 11 0 0 - 0
up left | - y2 r r - y2 1 11 0 0 - 0
key Shift+Tab | - y2 b b - y2 1 11 0 0 - 0
key Shift+Tab | - y2 x1 x1 - y2 1 11 0 0 - 0
move 200 90 | - q x1 x1 - y2 1 11 0 0 - 0
down left | q q q - - y2 1 -3 0 0 - 0
move 195 33 | q q q - - y2 1 -3 0 0 - 0
key ArrowDown | q q q q - y2 1 -10 0 1 - 0
key ArrowLeft | q q q q - y2 1 -10 0 0 - 0
move 200 135 | q q q q - y2 1 -3 0 0 - 0
up left | - y1 q q - y2 1 -3 0 1 - 0
strike Space | - - q q - y2 1 -3 0 0 - 131
key Tab | - y1 y2 y2 - y2 1 -3 0 0 - 0
key Tab | - e e e - y2 1 -3 0 0 - 340
lift Space | - e e e - y2 1 -3 0 0 - 340
key Tab | - e a a - y2 1 -3 0 0 - 340
move 70 75 | - x1 a a - y2 1 -3 0 0 - 340
move 333 23 | - r a a - y2 1 -3 0 0 - 340
move 189 28 | - r a a - y2 1 -3 0 0 - 340
key Tab | - r x1 x1 - y2 1 -3 0 0 - 340
move 309 86 | - - x1 x1 - y2 1 -3 0 0 - 340
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
key End | - - a a - y2 0.5 11 0 0 - 0
up left | - - a a - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
key Shift+Tab | - - y2 y2 - y2 0.5 11 0 0 - 0
down left | - - - - - y2 0.5 11 0 0 - 0
move 320 82 | - q - - - y2 0.5 11 0 0 - 0
up left | - q - - - y2 0.5 11 0 0 - 0
move 251 34 | - r - - - y2 0.5 11 0 0 - 0
move 245 94 | - q - - - y2 0.5 11 0 0 - 0
key Tab | - q a a - y2 0.5 11 0 0 - 0
key Enter | - q a a - y2 0.5 11 0 0 a 0
move 258 30 | - r a a - y2 0.5 11 0 0 - 0
down left | r r r - - y2 0.5 11 0 0 - 0
key Shift+Tab | r r b b - y2 0.5 11 0 0 - 0
move 287 35 | r r b b - y2 0.645 11 0 0 - 0
key Tab | r r r r - y2 0.645 11 0 0 - 0
move 380 180 | r r r r - y2 1 11 0 0 - 0
up left | - - r r - y2 1 11 1 0 - 0
key ArrowLeft | - - r r - y2 0.99 11 1 0 - 0
down left | - - - - - y2 0.99 11 0 0 - 0
up left | - - - - - y2 0.99 11 0 0 - 0
key ArrowDown | - - - - - y2 0.99 11 0 0 - 40
move 196 75 | - - - - - y2 0.99 11 0 0 - 40
move 450 300 | - - - - - y2 0.99 11 0 0 - 40
disable | - - - - - y2 0.99 11 0 0 - 40
down left | - - - - - y2 0.99 11 0 0 - 40
move 350 95 | - y2 - - - y2 0.99 11 0 0 - 40
# mouse
move 590 390 | - - - - - y2 0.5 11 0 0 - 0
key End | - - - - - y2 0.5 11 0 0 - 0
move 217 20 | - r - - - y2 0.5 11 0 0 - 0
key ArrowRight | - r - - - y2 0.5 11 0 0 - 0
move 318 36 | - r - - - y2 0.5 11 0 0 - 0
key ArrowLeft | - r - - - y2 0.5 11 0 0 - 0
strike Space | - r - - - y2 0.5 11 0 0 - 0
disable | - r - - - y2 0.5 11 0 0 - 0
key Tab | - r a a - y2 0.5 11 0 0 - 0
key Home | - r a a - y2 0.5 11 0 0 - 0
key Shift+Tab | - r e e - y2 0.5 11 0 0 - 340
wheel 120 | - r e e - y2 0.5 11 0 0 - 340
key ArrowRight | - r e e - y2 0.5 11 0 0 - 340
enable | - r e e - y2 0.5 11 0 0 - 340
disable | - r e e - y2 0.5 11 0 0 - 340
move 276 25 | - r e e - y2 0.5 11 0 0 - 340
lift Space | - r e e - y2 0.5 11 0 0 - 340
key ArrowLeft | - r e e - y2 0.5 11 0 0 - 340
move 270 81 | - - e e - y2 0.5 11 0 0 - 340
move 300 92 | - - e e - y2 0.5 11 0 0 - 340
key Home | - q e e - y2 0.5 11 0 0 - 0
key Tab | - q a a - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
up left | - - - - - y2 0.5 11 0 0 - 340
down left | - - - - - y2 0.5 11 0 0 - 340
move 373 102 | - - - - - y2 0.5 11 0 0 - 340
move 336 30 | - r - - - y2 0.5 11 0 0 - 340
up left | - r - - - y2 0.5 11 0 0 - 340
down left | r r r - - y2 0.89 11 0 0 - 340
# finger
slide 204 28 -42 | - - - - - y2 0.23 11 1 0 - 0
key Tab | - - a a - y2 0.23 11 0 0 - 0
key ArrowDown | - - a a - y2 0.23 11 0 0 - 0
tap 70 155 | x3 x3 - - - y2 0.23 11 0 0 - 0
draw 70 75 311 | - x3 - - - y2 0.23 11 0 0 - 0
key PageDown | - x3 - - - y2 0.23 11 0 0 - 0
tap 200 135 | y1 y1 y1 - - y1 0.23 11 0 0 - 0
key Tab | - y1 e e - y1 0.23 11 0 0 - 340
draw 258 30 360 | - y1 e e - y1 1 11 1 0 - 340
key ArrowLeft | - y1 e e - y1 1 11 0 0 - 340
key ArrowDown | - y1 e e - y1 1 11 0 0 - 350
draw 70 35 357 | - y1 e e - y1 1 11 0 0 - 350
tap 168 37 | - y1 e e - y1 0.05 11 1 0 - 350
slide 323 33 63 | - y1 e e - y1 0.825 11 1 0 - 350
tap 183 96 | - - - - - y1 0.825 11 0 0 - 350
key Shift+Tab | - - r r - y1 0.825 11 0 0 - 350
tap 237 103 | e e e - - y1 0.825 11 0 0 e 350
disable | - e e - - y1 0.825 11 0 0 - 350
tap 450 300 | - - - - - y1 0.825 11 0 0 - 350
draw 200 135 354 | - - - - - y1 0.825 11 0 0 - 350
draw 369 92 246 | - - - - - y1 0.825 11 0 0 - 350
tap 383 83 | - - - - - y1 0.825 11 0 0 - 350
tap 321 34 | - - - - - y1 0.815 11 1 0 - 350
tap 258 81 | - - - - - y1 0.815 11 0 0 - 350
key ArrowRight | - - - - - y1 0.815 11 0 0 - 350
tap 70 115 | x2 x2 - - - y1 0.815 11 0 0 - 350
draw 70 195 232 | - x2 - - - y1 0.815 11 0 0 - 350
draw 226 25 277 | - x2 - - - y1 0.595 11 1 0 - 350
key Enter | - x2 - - - y1 0.595 11 0 0 - 350
tap 200 90 | - - - - - y1 0.595 11 0 0 - 350
# finger
strike Space | - - - - - y2 0.5 11 0 0 - 0
key PageUp | - - - - - y2 0.5 11 0 0 - 0
slide 243 79 39 | - - - - - y2 0.5 4 0 1 - 25
key ArrowUp | - - - - - y2 0.5 4 0 0 - 25
tap 300 92 | y2 y2 y2 - - y2 0.5 4 0 0 - 25
key Shift+Tab | - y2 q q - y2 0.5 4 0 0 - 20
key Enter | - y2 q q - y2 0.5 4 0 0 - 20
key ArrowRight | - y2 q q - y2 0.5 11 0 1 - 20
draw 210 30 386 | - y2 q q - y2 1 11 1 0 - 20
tap 320 135 | y2 y2 y2 - - y2 1 11 0 0 - 20
draw 241 92 164 | - y2 y2 - - y2 1 11 0 0 - 20
slide 258 30 60 | - y2 y2 - - y2 0.5 11 1 0 - 20
slide 214 31 -9 | - y2 y2 - - y2 0.28 11 1 0 - 20
draw 258 30 363 | - y2 y2 - - y2 1 11 1 0 - 20
key ArrowDown | - y2 y3 y3 - y3 1 11 0 0 - 240
slide 210 30 -10 | - y2 y3 y3 - y3 0.26 11 1 0 - 240
key ArrowUp | - y2 y2 y2 - y2 0.26 11 0 0 - 0
slide 70 155 115 | - y2 y2 y2 - y2 0.26 11 0 0 - 0
disable | - y2 y2 y2 - y2 0.26 11 0 0 - 0
key Enter | - y2 y2 y2 - y2 0.26 11 0 0 - 0
tap 219 30 | - y2 y2 y2 - y2 0.305 11 1 0 - 0
tap 200 135 | y1 y1 y1 - - y1 0.305 11 0 0 - 0
tap 70 75 | x1 x1 x1 - x1 y1 0.305 11 0 0 - 0
tap 70 35 | a a a - x1 y1 0.305 11 0 0 a 0
draw 210 30 371 | - a a - x1 y1 1 11 1 0 - 0
key Home | - a a a x1 y1 1 11 0 0 - 0
slide 183 97 127 | - a a a x1 y1 1 -10 0 1 - 0
tap 450 300 | - - - - x1 y1 1 -10 0 0 - 0
tap 292 27 | - - - - x1 y1 0.67 -10 1 0 - 0
tap 209 97 | - - - - x1 y1 0.67 -3 0 1 - 0
# finger
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
draw 167 29 291 | - - e e - y2 0.665 11 1 0 - 340
key PageUp | - - e e - y2 0.665 11 0 0 - 209
key PageDown | - - e e - y2 0.665 11 0 0 - 340
key Home | - - e e - y2 0.665 11 0 0 - 0
disable | - - e e - y2 0.665 11 0 0 - 0
key ArrowDown | - - e e - y2 0.665 11 0 0 - 40
draw 363 39 367 | - - e e - y2 1 11 1 0 - 40
draw 320 135 333 | - - - - - y2 1 11 0 0 - 40
slide 210 30 -10 | - - - - - y2 0.26 11 1 0 - 40
key Shift+ArrowRight | - - - - - y2 0.26 11 0 0 - 40
draw 358 30 251 | - - - - - y2 0.465 11 1 0 - 40
tap 70 115 | - - - - - y2 0.465 11 0 0 - 40
tap 380 180 | - - - - - y2 0.465 11 0 0 - 40
slide 310 33 63 | - - - - - y2 0.76 11 1 0 - 40
draw 200 135 306 | - - - - - y2 0.76 11 0 0 - 40
draw 288 28 191 | - - - - - y2 0.165 11 1 0 - 40
draw 175 104 222 | - - - - - y2 0.165 11 0 0 - 40
key ArrowDown | - - - - - y2 0.165 11 0 0 - 80
key PageUp | - - - - - y2 0.165 11 0 0 - 0
draw 238 96 308 | - - - - - y2 0.165 18 0 1 - 0
slide 70 115 75 | - - - - - y2 0.165 18 0 0 - 0
tap 310 33 | - - - - - y2 0.76 18 1 0 - 0
key ArrowRight | - - - - - y2 0.76 18 0 0 - 0
draw 210 30 271 | - - - - - y2 0.565 18 1 0 - 0
tap 320 135 | y2 y2 y2 - - y2 0.565 18 0 0 - 0
key PageDown | - y2 y2 y2 - y2 0.565 18 0 0 - 131
strike Space | y2 y2 y2 y2 - y2 0.565 18 0 0 - 131
slide 192 32 62 | y2 y2 y2 y2 - y2 0.17 18 1 0 - 131
tap 258 30 | y2 y2 y2 y2 - y2 0.5 18 1 0 - 131
# finger
key Enter | - - - - - y2 0.5 11 0 0 - 0
key Home | - - - - - y2 0.5 11 0 0 - 0
key Shift+ArrowRight | - - - - - y2 0.5 11 0 0 - 0
slide 258 30 -10 | - - - - - y2 0.5 11 0 0 - 0
key Tab | - - a a - y2 0.5 11 0 0 - 0
draw 368 103 295 | - - a a - y2 0.5 18 0 1 - 0
key Enter | - - a a - y2 0.5 18 0 0 a 0
key ArrowLeft | - - a a - y2 0.5 18 0 0 - 0
tap 351 26 | - - a a - y2 0.965 18 1 0 - 0
tap 388 79 | - - a a - y2 0.965 25 0 1 - 0
draw 202 85 346 | - - a a - y2 0.965 25 0 0 - 0
key Tab | - - x1 x1 - y2 0.965 25 0 0 - 0
key ArrowLeft | - - x4 x4 x4 y2 0.965 25 0 0 - 0
tap 377 90 | - - x4 x4 x4 y2 0.965 25 0 0 - 0
tap 70 155 | x3 x3 - - x4 y2 0.965 25 0 0 - 0
slide 318 102 62 | - x3 - - x4 y2 0.965 18 0 1 - 25
tap 70 115 | x2 x2 x2 - x2 y2 0.965 18 0 0 - 25
strike Space | x2 x2 x2 x2 x2 y2 0.965 18 0 0 - 25
draw 283 101 363 | x2 x2 x2 x2 x2 y2 0.965 18 0 0 - 25
tap 267 31 | x2 x2 x2 x2 x2 y2 0.545 18 1 0 - 25
key Shift+Tab | - x2 a a x2 y2 0.545 18 0 0 - 25
disable | - x2 a a x2 y2 0.545 18 0 0 - 25
key Tab | - x2 x1 x1 x2 y2 0.545 18 0 0 - 25
tap 197 37 | - x2 x1 x1 x2 y2 0.195 18 1 0 - 25
draw 327 23 375 | - x2 x1 x1 x2 y2 1 18 1 0 - 25
key PageUp | - x2 x1 x1 x2 y2 1 18 0 0 - 25
key Tab | - x2 b b x2 y2 1 18 0 0 - 25
tap 374 81 | - x2 b b x2 y2 1 25 0 1 - 25
tap 326 28 | - x2 b b x2 y2 0.84 25 1 0 - 25
draw 200 90 361 | - x2 b b x2 y2 0.84 25 0 0 - 25
# finger
tap 254 22 | - - - - - y2 0.48 11 1 0 - 0
draw 300 92 247 | - - - - - y2 0.48 4 0 1 - 0
key Tab | - - a a - y2 0.48 4 0 0 - 0
tap 320 135 | y2 y2 y2 - - y2 0.48 4 0 0 - 0
draw 200 90 282 | - y2 y2 - - y2 0.48 11 0 1 - 0
key Tab | - y2 e e - y2 0.48 11 0 0 - 340
tap 181 85 | - - - - - y2 0.48 11 0 0 - 340
key Tab | - - q q - y2 0.48 11 0 0 - 0
slide 70 155 85 | - - q q - y2 0.48 11 0 0 - 0
key ArrowUp | - - q q - y2 0.48 18 0 1 - 0
disable | - - q q - y2 0.48 18 0 0 - 0
tap 70 155 | x3 x3 - - - y2 0.48 18 0 0 - 0
slide 70 75 35 | - x3 - - - y2 0.48 18 0 0 - 0
tap 388 82 | - x3 - - - y2 0.48 25 0 1 - 0
tap 210 30 | - x3 - - - y2 0.26 25 1 0 - 0
tap 70 155 | x3 x3 - - - y2 0.26 25 0 0 - 0
key Tab | - x3 x4 x4 - y2 0.26 25 0 0 - 0
draw 70 115 156 | - x3 x4 x4 - y2 0.26 25 0 0 - 0
key ArrowRight | - x3 x1 x1 x1 y2 0.26 25 0 0 - 0
draw 244 103 277 | - x3 x1 x1 x1 y2 0.26 11 0 1 - 0
key ArrowRight | - x3 x4 x4 x4 y2 0.26 11 0 0 - 0
tap 320 135 | y2 y2 y2 - x4 y2 0.26 11 0 0 - 0
tap 70 155 | x3 x3 - - x4 y2 0.26 11 0 0 - 0
tap 337 34 | - x3 - - x4 y2 0.895 11 1 0 - 0
key Enter | - x3 - - x4 y2 0.895 11 0 0 - 0
draw 210 30 257 | - x3 - - x4 y2 0.495 11 1 0 - 0
tap 450 300 | - - - - x4 y2 0.495 11 0 0 - 0
key Home | - - - - x4 y2 0.495 11 0 0 - 0
draw 212 92 364 | - - - - x4 y2 0.495 25 0 1 - 0
tap 271 90 | - - - - x4 y2 0.495 11 0 1 - 0
# finger
tap 345 31 | - - - - - y2 0.935 11 1 0 - 0
tap 236 89 | - - - - - y2 0.935 4 0 1 - 0
key PageDown | - - - - - y2 0.935 4 0 0 - 0
key Tab | - - a a - y2 0.935 4 0 0 - 0
tap 380 180 | - - - - - y2 0.935 4 0 0 - 0
draw 70 155 222 | - - - - - y2 0.935 4 0 0 - 0
draw 294 81 336 | - - - - - y2 0.935 25 0 1 - 0
draw 70 35 254 | - - - - - y2 0.935 25 0 0 - 0
key PageDown | - - - - - y2 0.935 25 0 0 - 131
slide 70 235 265 | - - - - - y2 0.935 25 0 0 - 131
tap 70 235 | b b b - - y2 0.935 25 0 0 b 131
draw 380 180 158 | - b b - - y2 0.935 25 0 0 - 131
draw 70 35 279 | - b b - - y2 0.935 25 0 0 - 131
draw 70 195 308 | - b b - - y2 0.935 25 0 0 - 131
tap 155 104 | - - - - - y2 0.935 25 0 0 - 131
key Home | - - - - - y2 0.935 25 0 0 - 0
draw 310 33 238 | - - - - - y2 0.4 25 1 0 - 0
key PageDown | - - - - - y2 0.4 25 0 0 - 131
key Shift+Tab | - - r r - y2 0.4 25 0 0 - 131
slide 257 22 52 | - - r r - y2 0.495 25 1 0 - 131
disable | - - r r - y2 0.495 25 0 0 - 131
enable | - - r r - y2 0.495 25 0 0 - 131
key Tab | - - q q - y2 0.495 25 0 0 - 0
draw 200 91 297 | - - q q - y2 0.495 18 0 1 - 0
key ArrowDown | - - q q - y2 0.495 11 0 1 - 0
disable | - - q q - y2 0.495 11 0 0 - 0
slide 200 90 50 | - - q q - y2 0.495 -3 0 1 - 25
slide 70 155 115 | - - q q - y2 0.495 -3 0 0 - 25
tap 70 75 | x1 x1 x1 - x1 y2 0.495 -3 0 0 - 25
key ArrowRight | - x1 x4 x4 x4 y2 0.495 -3 0 0 - 25
# finger
tap 324 84 | - - - - - y2 0.5 18 0 1 - 0
strike Space | - - - - - y2 0.5 18 0 0 - 0
key Tab | - - a a - y2 0.5 18 0 0 - 0
tap 200 135 | y1 y1 y1 - - y1 0.5 18 0 0 - 0
slide 70 75 35 | - y1 y1 - - y1 0.5 18 0 0 - 0
lift Space | - y1 y1 - - y1 0.5 18 0 0 - 0
draw 192 21 335 | - y1 y1 - - y1 0.885 18 1 0 - 0
strike Space | y1 y1 y1 y1 - y1 0.885 18 0 0 - 0
tap 200 135 | y1 y1 y1 y1 - y1 0.885 18 0 0 - 0
tap 258 30 | - y1 y1 y1 - y1 0.5 18 1 0 - 0
tap 372 78 | - y1 y1 y1 - y1 0.5 25 0 1 - 0
lift Space | - y1 y1 y1 - y1 0.5 25 0 0 - 0
tap 200 90 | - y1 y1 y1 - y1 0.5 -3 0 1 - 0
tap 70 35 | a a a - - y1 0.5 -3 0 0 a 0
slide 174 31 -39 | - a a - - y1 0.08 -3 1 0 - 0
strike Space | a a a a - y1 0.08 -3 0 0 - 0
key Shift+ArrowRight | a a a a - y1 0.08 -3 0 0 - 0
draw 179 37 381 | a a a a - y1 1 -3 1 0 - 0
tap 198 20 | a a a a - y1 0.2 -3 1 0 - 0
tap 70 35 | a a a a - y1 0.2 -3 0 0 a 0
tap 240 91 | - a a a - y1 0.2 4 0 1 - 0
slide 210 30 -40 | - a a a - y1 0.26 4 1 0 - 0
draw 365 37 222 | - a a a - y1 0.32 4 1 0 - 0
key PageDown | - a a a - y1 0.32 4 0 0 - 0
key Tab | - a x1 x1 - y1 0.32 4 0 0 - 0
key End | - a x1 x1 - y1 0.32 4 0 0 - 0
draw 327 76 179 | - a x1 x1 - y1 0.32 -10 0 1 - 0
key End | - a x1 x1 - y1 0.32 -10 0 0 - 0
draw 364 32 202 | - a x1 x1 - y1 0.22 -10 1 0 - 0
key Enter | - a x1 x1 - y1 0.22 -10 0 0 - 0
# finger
draw 320 135 183 | - - - - - y2 0.5 11 0 0 - 0
key Shift+Tab | - - e e - y2 0.5 11 0 0 - 340
tap 163 96 | - - - - - y2 0.5 11 0 0 - 340
draw 164 33 233 | - - - - - y2 0.375 11 1 0 - 340
tap 310 33 | - - - - - y2 0.76 11 1 0 - 340
strike Space | - - - - - y2 0.76 11 0 0 - 350
tap 310 33 | - - - - - y2 0.76 11 0 0 - 350
key Shift+ArrowRight | - - - - - y2 0.76 11 0 0 - 350
tap 210 30 | - - - - - y2 0.26 11 1 0 - 350
draw 300 92 182 | - - - - - y2 0.26 11 0 0 - 350
lift Space | - - - - - y2 0.26 11 0 0 - 350
tap 70 75 | x1 x1 x1 - x1 y2 0.26 11 0 0 - 350
draw 70 35 340 | - x1 x1 - x1 y2 0.26 11 0 0 - 350
tap 70 75 | x1 x1 x1 - x1 y2 0.26 11 0 0 - 350
slide 292 81 41 | - x1 x1 - x1 y2 0.26 11 0 0 - 350
key PageDown | - x1 x1 x1 x1 y2 0.26 11 0 0 - 350
disable | - x1 x1 x1 x1 y2 0.26 11 0 0 - 350
draw 279 38 209 | - x1 x1 x1 x1 y2 0.255 11 1 0 - 350
tap 70 235 | b b b - x1 y2 0.255 11 0 0 b 350
key ArrowLeft | - b b b x1 y2 0.255 11 0 0 - 350
key Shift+Tab | - b x1 x1 x1 y2 0.255 11 0 0 - 350
tap 269 101 | e e e - x1 y2 0.255 11 0 0 e 350
key PageDown | - e e e x1 y2 0.255 11 0 0 - 350
key Shift+Tab | - e y2 y2 x1 y2 0.255 11 0 0 - 0
enable | - e y2 y2 x1 y2 0.255 11 0 0 - 0
key Tab | - e e e x1 y2 0.255 11 0 0 - 340
key PageDown | - e e e x1 y2 0.255 11 0 0 - 350
key PageUp | - e e e x1 y2 0.255 11 0 0 - 219
strike Space | e e e e x1 y2 0.255 11 0 0 - 219
tap 152 25 | e e e e x1 y2 0 11 1 0 - 219
# finger
strike Space | - - - - - y2 0.5 11 0 0 - 0
key End | - - - - - y2 0.5 11 0 0 - 0
slide 189 99 129 | - - - - - y2 0.5 -3 0 1 - 0
tap 384 103 | - - - - - y2 0.5 25 0 1 - 0
tap 304 98 | - - - - - y2 0.5 18 0 1 - 0
key Enter | - - - - - y2 0.5 18 0 0 - 0
lift Space | - - - - - y2 0.5 18 0 0 - 0
strike Space | - - - - - y2 0.5 18 0 0 - 0
lift Space | - - - - - y2 0.5 18 0 0 - 0
draw 214 26 226 | - - - - - y2 0.28 18 1 0 - 0
key Tab | - - a a - y2 0.28 18 0 0 - 0
key Shift+Tab | - - e e - y2 0.28 18 0 0 - 340
tap 320 135 | - - - - - y2 0.28 18 0 0 - 340
draw 235 87 261 | - - - - - y2 0.28 18 0 0 - 340
strike Space | - - - - - y2 0.28 18 0 0 - 350
draw 70 115 227 | - - - - - y2 0.28 18 0 0 - 350
slide 310 23 53 | - - - - - y2 0.76 18 1 0 - 350
key Shift+ArrowRight | - - - - - y2 0.76 18 0 0 - 350
slide 258 30 -40 | - - - - - y2 0.5 18 1 0 - 350
key ArrowRight | - - - - - y2 0.5 18 0 0 - 350
tap 70 155 | x3 x3 - - - y2 0.5 18 0 0 - 350
key PageDown | - x3 - - - y2 0.5 18 0 0 - 350
key Shift+Tab | - x3 x2 x2 - y2 0.5 18 0 0 - 350
tap 70 115 | x2 x2 x2 x2 x2 y2 0.5 18 0 0 - 350
key Tab | - x2 b b x2 y2 0.5 18 0 0 - 350
lift Space | - x2 b b x2 y2 0.5 18 0 0 - 350
tap 315 96 | - - - - x2 y2 0.5 18 0 0 - 350
key Shift+Tab | - - r r x2 y2 0.5 18 0 0 - 350
tap 356 96 | - - - - x2 y2 0.5 18 0 0 - 350
strike Space | - - - - x2 y2 0.5 18 0 0 - 350
# finger
tap 184 87 | - - - - - y2 0.5 -10 0 1 - 0
tap 70 75 | x1 x1 x1 - x1 y2 0.5 -10 0 0 - 0
slide 320 135 95 | - x1 x1 - x1 y2 0.5 -10 0 0 - 25
draw 70 75 304 | - x1 x1 - x1 y2 0.5 -10 0 0 - 25
tap 258 30 | - x1 x1 - x1 y2 0.5 -10 0 0 - 25
key Shift+ArrowRight | - x1 x2 x2 x2 y2 0.5 -10 0 0 - 25
key End | - x1 x2 x2 x2 y2 0.5 -10 0 0 - 25
draw 257 34 378 | - x1 x2 x2 x2 y2 1 -10 1 0 - 25
disable | - x1 - - x2 y2 1 -10 0 0 - 25
draw 222 95 226 | - y1 y1 - x2 y1 1 -10 0 0 - 25
draw 179 79 217 | - y1 y1 - x2 y1 1 -3 0 1 - 25
key Shift+Tab | - y1 q q x2 y1 1 -3 0 0 - 20
tap 70 35 | a a a - x2 y1 1 -3 0 0 a 20
key End | - a a a x2 y1 1 -3 0 0 - 20
key Tab | - a x1 x1 x2 y1 1 -3 0 0 - 20
tap 200 135 | y1 y1 y1 - x2 y1 1 -3 0 0 - 20
slide 364 84 114 | - y1 y1 - x2 y1 1 25 0 1 - 5
slide 292 20 -20 | - y1 y1 - x2 y1 0.67 25 1 0 - 5
draw 300 92 222 | - y1 y1 - x2 y1 0.67 4 0 1 - 5
key PageDown | - y1 y1 y1 x2 y1 0.67 4 0 0 - 136
tap 70 115 | x2 x2 - - x2 y1 0.67 4 0 0 - 136
tap 242 77 | - - - - x2 y1 0.67 4 0 0 - 136
tap 300 81 | - - - - x2 y1 0.67 4 0 0 - 136
draw 287 78 188 | - - - - x2 y1 0.67 4 0 0 - 136
tap 200 135 | - - - - x2 y1 0.67 4 0 0 - 136
key ArrowDown | - - - - x2 y1 0.67 4 0 0 - 176
tap 291 24 | - - - - x2 y1 0.665 4 1 0 - 176
key Tab | - - q q x2 y1 0.665 4 0 0 - 0
tap 343 85 | - - q q x2 y1 0.665 25 0 1 - 0
tap 329 97 | - - q q x2 y1 0.665 25 0 0 - 0
# finger
tap 70 115 | x2 x2 x2 - x2 y2 0.5 11 0 0 - 0
slide 306 32 -38 | - x2 x2 - x2 y2 0.74 11 1 0 - 0
key ArrowRight | - x2 x4 x4 x4 y2 0.74 11 0 0 - 0
slide 200 135 165 | - x2 x4 x4 x4 y2 0.74 11 0 0 - 0
key End | - x2 x4 x4 x4 y2 0.74 11 0 0 - 0
draw 265 26 230 | - x2 x4 x4 x4 y2 0.36 11 1 0 - 0
strike Space | x4 x2 x4 x4 x4 y2 0.36 11 0 0 - 0
draw 170 91 225 | x4 x2 x4 x4 x4 y2 0.36 4 0 1 - 0
disable | x4 x2 x4 x4 x4 y2 0.36 4 0 0 - 0
lift Space | - x2 x4 x4 x4 y2 0.36 4 0 0 - 0
slide 194 29 -41 | - x2 x4 x4 x4 y2 0.18 4 1 0 - 0
key Shift+Tab | - x2 a a x4 y2 0.18 4 0 0 - 0
slide 172 20 -50 | - x2 a a x4 y2 0.07 4 1 0 - 0
enable | - x2 a a x4 y2 0.07 4 0 0 - 0
draw 360 37 338 | - x2 a a x4 y2 0.9 4 1 0 - 0
key PageDown | - x2 a a x4 y2 0.9 4 0 0 - 0
key Tab | - x2 x4 x4 x4 y2 0.9 4 0 0 - 0
key ArrowRight | - x2 x1 x1 x1 y2 0.9 4 0 0 - 0
key Shift+Tab | - x2 a a x1 y2 0.9 4 0 0 - 0
key ArrowRight | - x2 a a x1 y2 0.9 4 0 0 - 0
tap 70 75 | x1 x1 x1 - x1 y2 0.9 4 0 0 - 0
tap 327 34 | - x1 x1 - x1 y2 0.845 4 1 0 - 0
draw 252 29 234 | - x1 x1 - x1 y2 0.38 4 1 0 - 0
draw 218 77 192 | - x1 x1 - x1 y2 0.38 -3 0 1 - 0
key Tab | - x1 b b x1 y2 0.38 -3 0 0 - 0
tap 239 29 | - x1 b b x1 y2 0.405 -3 1 0 - 0
strike Space | b x1 b b x1 y2 0.405 -3 0 0 - 0
draw 70 35 300 | b x1 b b x1 y2 0.405 -3 0 0 - 0
tap 310 33 | b x1 b b x1 y2 0.76 -3 1 0 - 0
disable | b x1 b b x1 y2 0.76 -3 0 0 - 0
# finger
key Enter | - - - - - y2 0.5 11 0 0 - 0
tap 210 30 | - - - - - y2 0.26 11 1 0 - 0
tap 277 85 | - - - - - y2 0.26 11 0 0 - 0
draw 300 92 235 | - - - - - y2 0.26 4 0 1 - 0
key ArrowRight | - - - - - y2 0.26 4 0 0 - 0
draw 254 22 206 | - - - - - y2 0.24 4 1 0 - 0
slide 212 23 -47 | - - - - - y2 0.27 4 1 0 - 0
key Tab | - - a a - y2 0.27 4 0 0 - 0
tap 346 33 | - - a a - y2 0.94 4 1 0 - 0
tap 380 180 | - - - - - y2 0.94 4 0 0 - 0
key Tab | - - q q - y2 0.94 4 0 0 - 0
key End | - - q q - y2 0.94 25 0 1 - 0
key Shift+Tab | - - r r - y2 0.94 25 0 0 - 0
draw 320 135 192 | - - r r - y2 0.94 25 0 0 - 0
slide 258 30 -40 | - - r r - y2 0.5 25 1 0 - 0
strike Space | - - r r - y2 0.5 25 0 0 - 0
draw 200 135 249 | - - r r - y2 0.5 25 0 0 - 0
key End | - - r r - y2 1 25 1 0 - 0
disable | - - r r - y2 1 25 0 0 - 0
key End | - - r r - y2 1 25 0 0 - 0
tap 70 75 | x1 x1 x1 - x1 y2 1 25 0 0 - 0
tap 325 39 | - x1 x1 - x1 y2 0.835 25 1 0 - 0
key Shift+Tab | - x1 a a x1 y2 0.835 25 0 0 - 0
draw 310 33 216 | - x1 a a x1 y2 0.29 25 1 0 - 0
key Tab | - x1 x1 x1 x1 y2 0.29 25 0 0 - 0
tap 200 90 | - x1 x1 x1 x1 y2 0.29 -3 0 1 - 0
key PageDown | - x1 x1 x1 x1 y2 0.29 -3 0 0 - 0
draw 70 155 356 | - x1 x1 x1 x1 y2 0.29 -3 0 0 - 0
tap 200 90 | - x1 x1 x1 x1 y2 0.29 -3 0 0 - 0
slide 156 23 53 | - x1 x1 x1 x1 y2 0 -3 1 0 - 0
"""  ## Hold each run, one act to line.
#!fix on

{.experimental: "strictFuncs".}
