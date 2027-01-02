## Hold what screen reader asked of controls of page, and what each of them left there.
##   Chromium 159.0.8154.112 on Linux was asked on 2027-01-02, over bus of system (AT-SPI 2.52).
##     Acts were drawn at random, and keys of person came among them.
##   Each line is one act, and then what page showed after it: what has keyboard, and whether its
##       ring shows. How far part is scrolled comes next, then what was pressed or changed.
##     Last word says whether list stands open.
##   Page has these controls, in order of Tab.
##     `v` is canvas, `a` button, `d` grey one, `l` link and `c` tick. `r` and `q` are one group.
##     `z` stands in part that scrolls. `t` is field, `s` and `u` are sliders, and `e` is list.
##   Left out: press of slider. Chromium puts its handle in middle then, and steps one that has no
##       step by 1. `PROVENANCE.md` says why window does neither.

{.experimental: "strictFuncs".}

const ASKS_PAGE* = """
do v | v plain 0 click:v shut
key Shift+Tab | - plain 0 - shut
lower s | - plain 0 change:s=45 shut
lower s | - plain 0 change:s=40 shut
focus a | a ring 0 - shut
key Tab | l ring 0 - shut
focus c | c ring 0 - shut
key Shift+Tab | l ring 0 - shut
do d | l ring 0 - shut
focus d | l ring 0 - shut
focus v | v ring 0 - shut
do t | t ring 0 click:t shut
do c | c plain 0 click:c,change:c shut
raise s | c plain 0 change:s=45 shut
write u 1.1 | c plain 0 change:u=1 shut
do l | l plain 0 click:l shut
do a | a plain 0 click:a shut
do v | v plain 0 click:v shut
focus v | v plain 0 - shut
write u 1 | v plain 0 - shut
do a | a plain 0 click:a shut
focus q | q plain 0 - shut
focus a | a plain 0 - shut
focus a | a plain 0 - shut
key Tab | l ring 0 - shut
key Shift+Tab | a ring 0 - shut
focus u | u ring 0 - shut
do d | u ring 0 - shut
focus u | u ring 0 - shut
key Shift+Tab | s ring 0 - shut
raise s | s ring 0 change:s=50 shut
do a | a plain 0 click:a shut
focus d | a plain 0 - shut
do q | q plain 0 click:q,change:q shut
do d | q plain 0 - shut
do l | l plain 0 click:l shut
do e | e ring 0 click:e expanded
focus v | v plain 0 - shut
raise s | v plain 0 change:s=55 shut
key Space | v ring 0 - shut
focus t | t ring 0 - shut
key Shift+Tab | z ring 363 - shut
key Space | z ring 363 click:z shut
key Shift+Tab | q ring 363 - shut
do l | l plain 363 click:l shut
lower s | l plain 363 change:s=50 shut
focus t | t ring 363 - shut
write s -17 | t ring 363 change:s=0 shut
do v | v plain 363 click:v shut
key Space | v ring 363 - shut
do e | e ring 363 click:e expanded
focus s | s plain 363 - shut
key Tab | u ring 363 - shut
do l | l plain 363 click:l shut
raise s | l plain 363 change:s=5 shut
do r | r plain 363 click:r,change:r shut
key Space | r ring 363 - shut
key Tab | z ring 363 - shut
do v | v plain 363 click:v shut
do a | a plain 363 click:a shut
do r | r plain 363 click:r shut
key Space | r ring 363 - shut
raise s | r ring 363 change:s=10 shut
focus t | t ring 363 - shut
write s 63 | t ring 363 change:s=65 shut
do r | r plain 363 click:r shut
focus t | t ring 363 - shut
do q | q plain 363 click:q,change:q shut
raise s | q plain 363 change:s=70 shut
raise s | q plain 363 change:s=75 shut
raise s | q plain 363 change:s=80 shut
focus t | t ring 363 - shut
write s 91 | t ring 363 change:s=90 shut
key Tab | s ring 363 - shut
raise s | s ring 363 change:s=95 shut
do l | l plain 363 click:l shut
write s 64 | l plain 363 change:s=65 shut
key Tab | c ring 363 - shut
key Shift+Tab | l ring 363 - shut
focus z | z ring 363 - shut
do r | r plain 363 click:r,change:r shut
do d | r plain 363 - shut
do q | q plain 363 click:q,change:q shut
do c | c plain 363 click:c,change:c shut
focus e | e ring 363 - shut
do q | q plain 363 click:q shut
do a | a plain 363 click:a shut
write u 0.7 | a plain 363 change:u=0.7 shut
key Tab | l ring 363 - shut
do c | c plain 363 click:c,change:c shut
focus l | l plain 363 - shut
focus v | v plain 363 - shut
key Space | v ring 363 - shut
key Shift+Tab | - plain 363 - shut
lower s | - plain 363 change:s=60 shut
key Tab | v ring 363 - shut
do z | z plain 363 click:z shut
lower s | z plain 363 change:s=55 shut
focus z | z plain 363 - shut
key Space | z ring 363 click:z shut
key Space | z ring 363 click:z shut
key Space | z ring 363 click:z shut
do e | e ring 363 click:e expanded
focus u | u plain 363 - shut
focus s | s plain 363 - shut
do l | l plain 363 click:l shut
do r | r plain 363 click:r,change:r shut
focus u | u plain 363 - shut
do v | v plain 363 click:v shut
do t | t ring 363 click:t shut
do a | a plain 363 click:a shut
key Tab | l ring 363 - shut
raise s | l ring 363 change:s=60 shut
lower s | l ring 363 change:s=55 shut
do e | e ring 363 click:e expanded
focus d | e ring 363 - expanded
do q | q plain 363 click:q,change:q shut
do c | c plain 363 click:c,change:c shut
key Tab | q ring 363 - shut
focus v | v ring 363 - shut
do a | a plain 363 click:a shut
key Tab | l ring 363 - shut
do c | c plain 363 click:c,change:c shut
focus e | e ring 363 - shut
do t | t ring 363 click:t shut
write u 0.5 | t ring 363 change:u=0.5 shut
write u 0.7 | t ring 363 change:u=0.7 shut
do z | z plain 363 click:z shut
do d | z plain 363 - shut
write u 0.9 | z plain 363 change:u=0.9 shut
focus e | e ring 363 - shut
focus t | t ring 363 - shut
do r | r plain 363 click:r,change:r shut
write s 29 | r plain 363 change:s=30 shut
do t | t ring 363 click:t shut
focus t | t ring 363 - shut
key Space | t ring 363 - shut
key Shift+Tab | z ring 363 change:t shut
focus d | z ring 363 - shut
do q | q plain 363 click:q,change:q shut
do v | v plain 363 click:v shut
lower s | v plain 363 change:s=25 shut
key Space | v ring 363 - shut
write u 0.9 | v ring 363 - shut
do q | q plain 363 click:q shut
do t | t ring 363 click:t shut
focus d | t ring 363 - shut
focus e | e ring 363 - shut
do v | v plain 363 click:v shut
key Tab | a ring 363 - shut
raise s | a ring 363 change:s=30 shut
do q | q plain 363 click:q shut
do r | r plain 363 click:r,change:r shut
key Tab | z ring 363 - shut
do a | a plain 363 click:a shut
raise s | a plain 363 change:s=35 shut
do c | c plain 363 click:c,change:c shut
raise s | c plain 363 change:s=40 shut
key Shift+Tab | l ring 363 - shut
do l | l ring 363 click:l shut
focus v | v ring 363 - shut
key Space | v ring 363 - shut
do e | e ring 363 click:e expanded
focus t | t ring 363 - shut
do v | v plain 363 click:v shut
do a | a plain 363 click:a shut
key Tab | l ring 363 - shut
write s 53 | l ring 363 change:s=55 shut
do v | v plain 363 click:v shut
raise s | v plain 363 change:s=60 shut
do d | v plain 363 - shut
focus q | q plain 363 - shut
do l | l plain 363 click:l shut
do c | c plain 363 click:c,change:c shut
raise s | c plain 363 change:s=65 shut
do a | a plain 363 click:a shut
raise s | a plain 363 change:s=70 shut
focus z | z plain 363 - shut
do a | a plain 363 click:a shut
do l | l plain 363 click:l shut
do d | l plain 363 - shut
do c | c plain 363 click:c,change:c shut
key Space | c ring 363 click:c,change:c shut
focus l | l ring 363 - shut
do z | z plain 363 click:z shut
focus v | v plain 363 - shut
focus s | s plain 363 - shut
do v | v plain 363 click:v shut
focus c | c plain 363 - shut
key Tab | r ring 363 - shut
do r | r ring 363 click:r shut
do z | z plain 363 click:z shut
write s 38 | z plain 363 change:s=40 shut
write s 9 | z plain 363 change:s=10 shut
do c | c plain 363 click:c,change:c shut
focus a | a plain 363 - shut
key Tab | l ring 363 - shut
key Space | l ring 363 - shut
do z | z plain 363 click:z shut
lower s | z plain 363 change:s=5 shut
write u 0.1 | z plain 363 change:u=0.1 shut
key Space | z ring 363 click:z shut
do q | q plain 363 click:q,change:q shut
do v | v plain 363 click:v shut
raise s | v plain 363 change:s=10 shut
do q | q plain 363 click:q shut
key Tab | z ring 363 - shut
focus v | v ring 363 - shut
focus d | v ring 363 - shut
focus r | r ring 363 - shut
focus v | v ring 363 - shut
lower s | v ring 363 change:s=5 shut
focus u | u ring 363 - shut
focus d | u ring 363 - shut
do q | q plain 363 click:q shut
focus a | a plain 363 - shut
focus t | t ring 363 - shut
do t | t ring 363 click:t shut
focus d | t ring 363 - shut
focus e | e ring 363 - shut
do l | l plain 363 click:l shut
focus u | u plain 363 - shut
lower s | u plain 363 change:s=0 shut
write u 0.8 | u plain 363 change:u=0.8 shut
do c | c plain 363 click:c,change:c shut
focus d | c plain 363 - shut
key Tab | q ring 363 - shut
do z | z plain 363 click:z shut
write s 22 | z plain 363 change:s=20 shut
focus l | l plain 363 - shut
do v | v plain 363 click:v shut
do d | v plain 363 - shut
key Shift+Tab | - plain 363 - shut
do l | l plain 363 click:l shut
do a | a plain 363 click:a shut
key Tab | l ring 363 - shut
key Shift+Tab | a ring 363 - shut
do r | r plain 363 click:r,change:r shut
raise s | r plain 363 change:s=25 shut
write u 0.2 | r plain 363 change:u=0.2 shut
do v | v plain 363 click:v shut
do r | r plain 363 click:r shut
do t | t ring 363 click:t shut
focus s | s plain 363 - shut
do a | a plain 363 click:a shut
do c | c plain 363 click:c,change:c shut
focus u | u plain 363 - shut
lower s | u plain 363 change:s=20 shut
focus s | s plain 363 - shut
raise s | s plain 363 change:s=25 shut
focus t | t ring 363 - shut
focus e | e ring 363 - shut
focus v | v plain 363 - shut
do e | e ring 363 click:e expanded
do e | e ring 363 click:e shut
key Space | e ring 363 - expanded
do e | e ring 363 click:e shut
do v | v plain 363 click:v shut
do v | v plain 363 click:v shut
focus q | q plain 363 - shut
focus z | z plain 363 - shut
key Tab | t ring 363 - shut
do c | c plain 363 click:c,change:c shut
key Shift+Tab | l ring 363 - shut
focus a | a ring 363 - shut
key Shift+Tab | v ring 363 - shut
lower s | v ring 363 change:s=20 shut
do q | q plain 363 click:q,change:q shut
focus a | a plain 363 - shut
do c | c plain 363 click:c,change:c shut
focus z | z plain 363 - shut
key Space | z ring 363 click:z shut
focus q | q ring 363 - shut
do t | t ring 363 click:t shut
focus e | e ring 363 - shut
do e | e ring 363 click:e expanded
do e | e ring 363 click:e shut
raise s | e ring 363 change:s=25 shut
write s 42 | e ring 363 change:s=40 shut
focus a | a ring 363 - shut
focus q | q ring 363 - shut
do a | a plain 363 click:a shut
write u 0.5 | a plain 363 change:u=0.5 shut
key Tab | l ring 363 - shut
do c | c plain 363 click:c,change:c shut
key Space | c ring 363 click:c,change:c shut
do e | e ring 363 click:e expanded
do e | e ring 363 click:e shut
do r | r plain 363 click:r,change:r shut
key Shift+Tab | c ring 363 - shut
focus r | r ring 363 - shut
write s 30 | r ring 363 change:s=30 shut
do z | z plain 363 click:z shut
lower s | z plain 363 change:s=25 shut
lower s | z plain 363 change:s=20 shut
do z | z plain 363 click:z shut
do t | t ring 363 click:t shut
do z | z plain 363 click:z shut
do v | v plain 363 click:v shut
do q | q plain 363 click:q,change:q shut
key Tab | z ring 363 - shut
key Space | z ring 363 click:z shut
raise s | z ring 363 change:s=25 shut
do t | t ring 363 click:t shut
focus v | v ring 363 - shut
do r | r plain 363 click:r,change:r shut
key Space | r ring 363 - shut
do z | z plain 363 click:z shut
do e | e ring 363 click:e expanded
do e | e ring 363 click:e shut
do t | t ring 363 click:t shut
key Shift+Tab | z ring 363 - shut
do c | c plain 363 click:c,change:c shut
do d | c plain 363 - shut
do a | a plain 363 click:a shut
key Space | a ring 363 click:a shut
key Tab | l ring 363 - shut
do l | l ring 363 click:l shut
focus e | e ring 363 - shut
do q | q plain 363 click:q,change:q shut
write s 50 | q plain 363 change:s=50 shut
lower s | q plain 363 change:s=45 shut
do r | r plain 363 click:r,change:r shut
lower s | r plain 363 change:s=40 shut
do z | z plain 363 click:z shut
do e | e ring 363 click:e expanded
focus z | z plain 363 - shut
raise s | z plain 363 change:s=45 shut
write s 25 | z plain 363 change:s=25 shut
do z | z plain 363 click:z shut
focus e | e ring 363 - shut
do v | v plain 363 click:v shut
do c | c plain 363 click:c,change:c shut
do t | t ring 363 click:t shut
raise s | t ring 363 change:s=30 shut
do a | a plain 363 click:a shut
write u 0.1 | a plain 363 change:u=0.1 shut
do z | z plain 363 click:z shut
write s 105 | z plain 363 change:s=100 shut
do l | l plain 363 click:l shut
do a | a plain 363 click:a shut
focus e | e ring 363 - shut
key Shift+Tab | u ring 363 - shut
focus e | e ring 363 - shut
key Tab | - plain 363 - shut
key Tab | v ring 363 - shut
do a | a plain 363 click:a shut
do v | v plain 363 click:v shut
key Space | v ring 363 - shut
do a | a plain 363 click:a shut
focus q | q plain 363 - shut
do v | v plain 363 click:v shut
key Shift+Tab | - plain 363 - shut
do a | a plain 363 click:a shut
do z | z plain 363 click:z shut
focus l | l plain 363 - shut
focus d | l plain 363 - shut
do v | v plain 363 click:v shut
do t | t ring 363 click:t shut
do a | a plain 363 click:a shut
key Shift+Tab | v ring 363 - shut
do q | q plain 363 click:q,change:q shut
do v | v plain 363 click:v shut
do r | r plain 363 click:r,change:r shut
do z | z plain 363 click:z shut
key Tab | t ring 363 - shut
do t | t ring 363 click:t shut
do d | t ring 363 - shut
key Tab | s ring 363 - shut
key Tab | u ring 363 - shut
focus e | e ring 363 - shut
write s 31 | e ring 363 change:s=30 shut
write s 114 | e ring 363 change:s=100 shut
key Shift+Tab | u ring 363 - shut
focus z | z ring 363 - shut
key Space | z ring 363 click:z shut
focus t | t ring 363 - shut
key Shift+Tab | z ring 363 - shut
focus e | e ring 363 - shut
do t | t ring 363 click:t shut
key Shift+Tab | z ring 363 - shut
key Space | z ring 363 click:z shut
key Tab | t ring 363 - shut
write s 35 | t ring 363 change:s=35 shut
key Tab | s ring 363 - shut
key Tab | u ring 363 - shut
key Space | u ring 363 - shut
do l | l plain 363 click:l shut
do z | z plain 363 click:z shut
do e | e ring 363 click:e expanded
do e | e ring 363 click:e shut
key Tab | - plain 363 - shut
focus q | q ring 363 - shut
do v | v plain 363 click:v shut
focus t | t ring 363 - shut
do a | a plain 363 click:a shut
do a | a plain 363 click:a shut
do d | a plain 363 - shut
focus e | e ring 363 - shut
write s 35 | e ring 363 - shut
do e | e ring 363 click:e expanded
do e | e ring 363 click:e shut
do c | c plain 363 click:c,change:c shut
key Tab | r ring 363 - shut
do a | a plain 363 click:a shut
write s 72 | a plain 363 change:s=70 shut
raise s | a plain 363 change:s=75 shut
do v | v plain 363 click:v shut
do c | c plain 363 click:c,change:c shut
key Tab | r ring 363 - shut
focus q | q ring 363 - shut
focus q | q ring 363 - shut
key Space | q ring 363 click:q,change:q shut
do z | z plain 363 click:z shut
do r | r plain 363 click:r,change:r shut
write u 0.7 | r plain 363 change:u=0.7 shut
focus r | r plain 363 - shut
do e | e ring 363 click:e expanded
do e | e ring 363 click:e shut
do l | l plain 363 click:l shut
raise s | l plain 363 change:s=80 shut
write s -15 | l plain 363 change:s=0 shut
focus e | e ring 363 - shut
do a | a plain 363 click:a shut
focus t | t ring 363 - shut
do q | q plain 363 click:q,change:q shut
do z | z plain 363 click:z shut
key Space | z ring 363 click:z shut
raise s | z ring 363 change:s=5 shut
raise s | z ring 363 change:s=10 shut
do c | c plain 363 click:c,change:c shut
do r | r plain 363 click:r,change:r shut
key Shift+Tab | c ring 363 - shut
do v | v plain 363 click:v shut
raise s | v plain 363 change:s=15 shut
key Tab | a ring 363 - shut
key Shift+Tab | v ring 363 - shut
do t | t ring 363 click:t shut
write s -4 | t ring 363 change:s=0 shut
key Tab | s ring 363 - shut
key Tab | u ring 363 - shut
do z | z plain 363 click:z shut
write s 6 | z plain 363 change:s=5 shut
focus s | s plain 363 - shut
write u 0.2 | s plain 363 change:u=0.2 shut
focus e | e ring 363 - shut
do d | e ring 363 - shut
focus l | l plain 363 - shut
do c | c plain 363 click:c,change:c shut
key Shift+Tab | l ring 363 - shut
raise s | l ring 363 change:s=10 shut
write u -0.2 | l ring 363 change:u=0 shut
focus d | l ring 363 - shut
do v | v plain 363 click:v shut
focus e | e ring 363 - shut
lower s | e ring 363 change:s=5 shut
focus d | e ring 363 - shut
do l | l plain 363 click:l shut
do r | r plain 363 click:r shut
write s 91 | r plain 363 change:s=90 shut
raise s | r plain 363 change:s=95 shut
focus t | t ring 363 - shut
do c | c plain 363 click:c,change:c shut
lower s | c plain 363 change:s=90 shut
focus v | v plain 363 - shut
do a | a plain 363 click:a shut
do r | r plain 363 click:r shut
key Tab | z ring 363 - shut
do c | c plain 363 click:c,change:c shut
write u -0.2 | c plain 363 - shut
write s 94 | c plain 363 change:s=95 shut
raise s | c plain 363 change:s=100 shut
raise s | c plain 363 - shut
do t | t ring 363 click:t shut
key Shift+Tab | z ring 363 - shut
lower s | z ring 363 change:s=95 shut
do r | r plain 363 click:r shut
focus s | s plain 363 - shut
do a | a plain 363 click:a shut
do d | a plain 363 - shut
do v | v plain 363 click:v shut
focus u | u plain 363 - shut
do r | r plain 363 click:r shut
do q | q plain 363 click:q,change:q shut
do c | c plain 363 click:c,change:c shut
key Tab | q ring 363 - shut
key Tab | z ring 363 - shut
raise s | z ring 363 change:s=100 shut
focus t | t ring 363 - shut
lower s | t ring 363 change:s=95 shut
key Tab | s ring 363 - shut
focus t | t ring 363 - shut
lower s | t ring 363 change:s=90 shut
key Tab | s ring 363 - shut
lower s | s ring 363 change:s=85 shut
key Tab | u ring 363 - shut
lower s | u ring 363 change:s=80 shut
do d | u ring 363 - shut
focus d | u ring 363 - shut
do q | q plain 363 click:q shut
"""  ## Give acts and states in order.
