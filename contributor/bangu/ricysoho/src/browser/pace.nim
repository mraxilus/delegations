## cuxna le temci poi jbini re valsi ca lo nu le papri cu benji to `#1873D1` toi
##
##   |-----------------|---------------------------------------------------------------------------|
##   | lo cmene        | lo smuni                                                                  |
##   |-----------------|---------------------------------------------------------------------------|
##   | `Pace`          | le prenu poi le papri cu simsa ke'a lo ka sutra                           |
##   | `RATES`         | le te kancu be lo valsi poi pa prenu cu pilno ke'a ca pa mentu            |
##   | `PACE_FASTEST`  | le prenu poi traji lo ka sutra                                            |
##   | `pause`         | le temci be pa valsi                                                      |
##   |-----------------|---------------------------------------------------------------------------|
##
## ni'o la'o gy. Guinness World Records .gy. krasi ro namcu
##   .i le tavla cu cusku 260 valsi ze'a `23.8 s` de'i li 1995
##   .i le ciska cu ciska 360 valsi ca pa mentu de'i li 2004
##   .i le ciska cu pilno lo cabra poi pa nu danre ke'a cu ka'e ciska pa mulno valsi
##   .i le re judri cu zvati `#1873D2`
##
## ni'o se to'e cuxna fa pa temci poi no prenu cu krasi ke'a
##   .i ki'u bo pa linji pe le pagbu po'u `speed` cu cusku lo du'u xu kau le papri cu jersi pa prenu

{.experimental: "strictFuncs".}

import std/[math, sequtils]


type Pace* {.pure.} = enum  ## le prenu poi le papri cu simsa ke'a lo ka sutra ca lo nu benji
  Speaker = "speaker"
  Typist = "typist"


const
  RATES*: array[Pace, int] = [655, 360]
    ## le te kancu be lo valsi poi pa prenu cu pilno ke'a ca pa mentu
  PACE_FASTEST* = Pace(RATES.maxIndex)
    ## le prenu poi traji lo ka sutra
    ##   .i le papri cu simsa ri va'o lo nu no da cuxna
  MILLISECONDS_MINUTE = 60_000


func pause*(pace: Pace): int = int(round(MILLISECONDS_MINUTE / RATES[pace]))
  ## le temci poi jbini re valsi ta'i lo milti snidu
