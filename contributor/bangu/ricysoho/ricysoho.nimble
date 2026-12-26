# lo skicu be le bakfu be'o noi `Atlas` .e `nimble` tcidu ke'a
#   .i lo seltcu be le bakfu cu zvati vi to `Article II.8` toi
#   .i le vi selgu'a cu nitcu le fadni samtci pe `Nim` po'o
#   .i le vi selgu'a cu zasti mu'i lo nu jimpe la lojban.
#   .i se ki'u bo la lojban. selzba vi fi `CLL` gi'e no roi se cpacu to `Article II.8` toi
#   .i le papri pe lo tricu po'o cu nitcu `tallier` noi merli lo temci
#   .i se ki'u bo pa `feature` cu cpedu `tallier`
#   .i pa selgu'a poi nitcu le genturfa'i cu cpedu no `feature` gi'e na cpacu `tallier`
#   .i le cpedu cu ciska le judri be `delegations` to `PROVENANCE.md` toi

version = "0.5.9"
author = "Emmanuel M. Smith"
description = "Parse lojban words, as CLL defines them."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"

feature "speed":
  requires "https://github.com/mraxilus/delegations#08fc5359bf931b75cf0c30a13abea67e3efd2448"
