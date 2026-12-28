## Say which four limbs cards of recorder stand for.
##
##   Card is place on page, and never limb, so person moves four bands to other limbs at once.
##   Places go as limbs lie on body, as each dancer sees own hands: left of page is left of dancer.
##     Upper row is lead where both wear bands, and wrists where lead alone does.
##   Page and script both read this module, so neither names limb of card by itself.

{.experimental: "strictFuncs".}

import ./words
import ../capture/bands


type  #  Define places, and what they can stand for.
  Place* {.pure.} = enum  ## Define place of card.
    UpperLeft, UpperRight, LowerLeft, LowerRight

  Wearing* {.pure.} = enum  ## Define where four bands are worn.
    WristsOfBoth, LeadAlone


const
  LUT_LIMBS_BY_WEARING*: array[Wearing, array[Place, Limb]] = [
    Wearing.WristsOfBoth: [
      Limb.LeadWristLeft, Limb.LeadWristRight, Limb.FollowWristLeft, Limb.FollowWristRight],
    Wearing.LeadAlone: [
      Limb.LeadWristLeft, Limb.LeadWristRight, Limb.LeadAnkleLeft, Limb.LeadAnkleRight],
  ]
    ## Name limb of each place.
  LUT_MESSAGE_BY_WEARING*: array[Wearing, Message] = [
    Wearing.WristsOfBoth: Message.WristsOfBoth, Wearing.LeadAlone: Message.LeadAlone]
    ## Name each choice that person has.


func id*(place: Place, part: string): string = "card-" & $ord(place) & "-" & part
  ## Name element of card, as page writes it and script finds it.


func light*(limb: Limb): string =
  ## Write light of band on limb as colour of style sheet.
  let light = LUT_LIGHT_BY_LIMB[limb]
  "rgb(" & $light.red & ", " & $light.green & ", " & $light.blue & ")"
