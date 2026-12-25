## cmene lo klesi pe le genturfa'i ta'i lo glico .a la lojban. to `XIII.1` toi
##   .i ro papri poi jarco lo klesi cu cpacu le cmene fi le vi datnyvei
##   .i se ki'u bo lo mintu klesi cu ponse lo mintu cmene bu'u ro papri
##
##   |--------------------|------------------------------------------------------------------------|
##   | lo cmene           | lo smuni                                                               |
##   |--------------------|------------------------------------------------------------------------|
##   | `Language`         | le bangu be lo cmene                                                   |
##   | `NAMES_CATEGORY`   | le cmene be ro klesi be lo linji                                       |
##   | `NAMES_GROUP`      | le cmene be ro girzu be lo valsi                                       |
##   | `REASONS_WORD`     | le krinu be lo nu to'e curmi pa valsi                                  |
##   | `REASONS_UNIT`     | le krinu be lo nu no genvla cu vasru pa valsi                          |
##   |--------------------|------------------------------------------------------------------------|
##
## ni'o le selci'a be ro cmima be `Language` cu du le selci'a be `lang` pe `HTML` to `XIII.6` toi

{.experimental: "strictFuncs".}

import ./[layers, prose, tanru]


type Language* {.pure.} = enum  ## le bangu be lo cmene poi lo papri cu jarco ke'a
  English = "en"  ## lo glico
  Lojban = "jbo"  ## la lojban.


const  # lo cmene
  NAMES_CATEGORY*: array[Category, array[Language, string]] = [
    Category.Bridi: ["sentence", "bridi"],
    Category.Tail: ["predicate", "romoi"],
    Category.Sumti: ["argument", "sumti"],
    Category.Selbri: ["relation", "selbri"],
    Category.Tanru: ["compound relation", "tanru"],
    Category.Unit: ["compound part", "tanru pagbu"],
    Category.Clause: ["relative clause", "poi"],
    Category.Abstraction: ["abstraction", "nu"],
    Category.Linked: ["link", "be"],
    Category.Tagged: ["tagged argument", "tcita sumti"],
    Category.Tag: ["tag", "tcita"],
    Category.Number: ["number", "namcu"],
    Category.Free: ["free part", "zifre"],
  ]
    ## le cmene be ro klesi be lo linji
  NAMES_GROUP*: array[Group, array[Language, string]] = [
    Group.Predicate: ["relation word", "selbri valsi"],
    Group.Sumti: ["argument word", "sumti valsi"],
    Group.Number: ["number word", "namcu valsi"],
    Group.Tag: ["tag word", "tcita valsi"],
    Group.Link: ["linking word", "jorne valsi"],
    Group.Free: ["free word", "zifre valsi"],
    Group.Structure: ["structure word", "fendi valsi"],
    Group.Refused: ["refused word", "na valsi"],
  ]
    ## le cmene be ro girzu be lo valsi
  REASONS_WORD*: array[Refusal, array[Language, string]] = [
    Refusal.Empty: ["It holds no letters.", "vasru no lerfu"],
    Refusal.Letter: ["It holds a letter that Lojban does not use.", "vasru pa lerfu poi na lojbo"],
    Refusal.Apostrophe: ["Its apostrophe does not stand between two vowels.",
      "lo denpa bu na jbini re karsna"],
    Refusal.Shape: ["Its letters make no kind of Lojban word.",
      "lo lerfu cu mapti no klesi be lo valsi"],
    Refusal.Hyphen: ["Its parts join with the wrong hyphen letter.", "lo lerjo'e na drani"],
    Refusal.Cluster: ["It holds a pair of consonants that Lojban does not allow.",
      "vasru lo zunsna remei poi na curmi"],
    Refusal.Breakup: ["This name holds la, lai or doi with no consonant before it.",
      "le cmene cu vasru zo la .a zo lai .a zo doi"],
    Refusal.Combination: ["It splits into smaller words, so it is not one brivla.",
      "ka'e se fendi lo cmalu valsi"],
    Refusal.Slinkuhi: ["A short word before it joins it into a lujvo.",
      "lo cmavo cu gunma ri lo lujvo"],
    Refusal.Stream: ["Its marks of stress or pause do not split the words in one way.",
      "lo sinxa be lo porsi be lo valsi cu srera"],
    Refusal.Stress: ["Its capital letters put stress where the word cannot have it.",
      "lo brale'u cu srera"],
    Refusal.Comma: ["Its comma does not stand between two syllables.",
      "lo slakykoi lerfu cu srera"],
    Refusal.Split: ["It splits into words in two or more ways.", "ka'e se fendi fo su'o re tadji"],
    Refusal.Quotation: ["This zoi or la'o quote has no end, or holds its own end word.",
      "le koivla cu srera"],
    Refusal.Foreign: ["zoi or la'o quotes this text, so it need not be Lojban.",
      "zo zoi .a zo la'o sitna le selci'a"],
    Refusal.Faho: ["fa'o ends the text, so the parser reads no more.", "zo fa'o fanmo le selci'a"],
    Refusal.Sign: ["This currency sign touches no number, or two numbers.",
      "le jdini sinxa cu pencu no namcu .a re namcu"],
  ]
    ## le krinu be lo nu to'e curmi pa valsi
  REASONS_UNIT*: array[RefusalText, array[Language, string]] = [
    RefusalText.Stream: ["This is no Lojban word.", "na jbovla"],
    RefusalText.Selmaho: ["The grammar gives this word no class.",
      "le gerna cu dunda no klesi le valsi"],
    RefusalText.Quotation: ["This quotation has no end, or quotes nothing.",
      "le nu sitna cu ponse no fanmo gi'a sitna no da"],
    RefusalText.Construct: ["This word has no word to act on.", "le valsi cu galfi no valsi"],
    RefusalText.Grammar: ["The grammar stops here.", "le gerna cu sisti vi"],
    RefusalText.Depth: ["The parts are nested too deep here.",
      "pa gensu'a cu vasru dukse so'i gensu'a vi"],
    RefusalText.Su: ["su ends the text before it.", "zo su fanmo le selci'a poi lidne ri"],
    RefusalText.Erasure: ["This word is erased.", "le valsi cu se vimcu"],
    RefusalText.Faho: ["fa'o ends the text.", "zo fa'o fanmo le selci'a"],
  ]
    ## le krinu be lo nu no genvla cu vasru pa valsi
