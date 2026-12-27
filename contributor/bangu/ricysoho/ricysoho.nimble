# lo skicu be le bakfu be'o noi `Atlas` .e `nimble` tcidu ke'a
#   .i lo seltcu be le bakfu cu zvati vi to `Article II.8` toi
#   .i le vi selgu'a cu nitcu le fadni samtci pe `Nim` po'o
#   .i le vi selgu'a cu zasti mu'i lo nu jimpe la lojban.
#   .i se ki'u bo la lojban. selzba vi fi `CLL` gi'e no roi se cpacu to `Article II.8` toi
#   .i lo papri .e lo cipra po'o cu nitcu `crier` noi ralte le tarmi be lo notci be lo srera
#   .i lo papri po'o cu nitcu `tallier` noi merli lo temci
#   .i se ki'u bo pa `feature` cu cpedu le re bakfu
#   .i pa selgu'a poi nitcu le genturfa'i po'o cu cpedu no `feature` gi'e cpacu no bakfu
#   .i pa cpedu cu ciska le judri be `delegations` noi vasru le re bakfu to `PROVENANCE.md` toi

version = "0.5.10"
author = "Emmanuel M. Smith"
description = "Parse lojban words, as CLL defines them."
license = "Prosperity-3.0.0"
srcDir = "src"

requires "nim == 2.4.4"

feature "page":
  requires "https://github.com/mraxilus/delegations#08fc5359bf931b75cf0c30a13abea67e3efd2448"
