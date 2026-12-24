## Hold passage that speaker reads aloud, so that one reading tests each pair of sounds.
##   Pair is two sounds that stand beside each other inside one word, since each one changes other.
##     Letter stands for sound here, so `bai` holds pairs `ba` and `ai`.
##     `'` stands only between two vowels (3.5), so it makes one pair with both of them.
##   Passage holds each pair that lojban permits, i.e. 423 (`suites/test_passage.nim`).
##   It is story, since speaker reads story as people talk, and reads list as list.
##     Hare and tortoise come from fable of Aesop, which no licence binds.
##     Cost: it takes 576 words, where 124 bare words can hold same pairs but `dl`.
##   Letters name most characters again, as `ry.` for `cicyractu`, since each holds pair with `y`.
##     `.y'y.` is name of `'` itself, and is cough here.
##   What it leaves out, so speech that it scores well can still fail there:
##     Run of three consonants or more, of which it holds few.
##     Pairs that only names hold: `iy`, `uy`, and `'` between `y` and other vowel (3.4, 3.5).
##     Pair across two words, since speaker may pause there or not (4.9).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[sequtils, strutils, tables]

import ./scorer


type  #  Define sentences, and what became of pairs that they hold.
  Sentence* = object  ## Define one sentence with what it means.
    text*, meaning*: string

  PairScore* = object  ## Define how often pair was said, and how often each sound of it was right.
    right*, said*: int

const PASSAGE* = [
  Sentence(
    text: "ni'o ni'o ni'o lo cicyractu jo'u lo cakyrespa",
    meaning: "The hare and the tortoise.",
  ),
  Sentence(
    text:
      "ni'o .a'a doi lojbo verba di'e cifylisri lo nu lo cicyractu goi ry. ge'u .e lo " &
      "cakyrespa goi ky. cu bajyjvi",
    meaning:
      "Listen, O Lojban children: the next is a children's story of how a hare (R) and a " &
      "tortoise (K) ran a race.",
  ),
  Sentence(
    text:
      ".i ry. noi xabju lo kevzda lazyzda cu jgira gi'e cusku lu .o'a ba'e mi xagrai bajra " &
      "bu'u ro gugde pe le rolzda .i no da nafxu'a .i .uu doi ky. noi xajmi je juxre je masno " &
      "cadzu zo'o na cumki fa lo nu do jinga li'u",
    meaning:
      "R, who lived in a cave with its family, was proud, and said: \"Ha! I am the best runner " &
      "in every country of the world. Nobody denies it. Poor K, you funny, clumsy, slow " &
      "walker, it is not possible that you win!\"",
  ),
  Sentence(
    text:
      ".i ky. cisma gi'e spuda fi lu .ie mi masno .i ku'i .ia mi stodi je kakne gi'e cilre " &
      "gi'e xagze'a .i .o'o .u'o mi talsa do li'u",
    meaning:
      "K smiled and answered: \"Yes, I am slow. But I believe that I am steady and able, that " &
      "I learn, and that I get better. Patience, and courage: I challenge you.\"",
  ),
  Sentence(
    text:
      "ni'o lo lorxu goi ly. ge'u .e lo kumte .e lo jipci .e lo bifce .e lo toldi .e lo mirli " &
      "goi my. ge'u .e lo labyxu'e ropno xirma goi xy. cu sanli le clani cripu be le blanu " &
      "rirxe",
    meaning:
      "A fox (L), a camel, a hen, a bee, a butterfly, a deer (M) and a pink European horse (X) " &
      "stood on the long bridge over the blue river.",
  ),
  Sentence(
    text: ".i lo melbi pavyseljirna cu pajni gi'e ganzu fi lo kukte sanmi",
    meaning: "A beautiful unicorn was the judge, and organised a delicious meal.",
  ),
  Sentence(
    text:
      ".i le dargu cu pagre le glare sudyfoi .e le cilmo pitytu'a gi'e jibni le caxno xamsi " &
      "gi'e se fanmo le vu barda cindu poi cpana le salpo cmana",
    meaning:
      "The road went through the hot desert and the wet plain, was near the shallow sea, and " &
      "ended at the big oak far off, on the sloping mountain.",
  ),
  Sentence(
    text: "ni'o ca lo lenku cerni ly. kixsku lu .e'e ko bredi li'u .i le nu jivna cu cfari",
    meaning: "On a cold morning L shouted: \"Come on, be ready!\" The contest began.",
  ),
  Sentence(
    text: ".i ry. suksa plipe gi'e bajli'a .i ky. cidydzu ne'a le pezli bitmu",
    meaning: "R suddenly leapt, and ran off. K crawled along the hedge.",
  ),
  Sentence(
    text: "ni'o ba zi ku ry. zgana lo cizra bifmlo noi se pagbu lo ganynalci",
    meaning: "Soon R saw a strange windmill with wide wings.",
  ),
  Sentence(
    text: ".i lo nabzba goi ny. noi dasni lo mapku cu zalvi lo mavji .e lo bavmi",
    meaning: "A baker (N), who wore a cap, was grinding oats and barley.",
  ),
  Sentence(
    text: ".i lo slabu kafpatxu ckafi cu febvi .i lo panci cu pacyxlu ry.",
    meaning: "The coffee of an old coffee pot was boiling. The smell tempted R.",
  ),
  Sentence(
    text:
      ".i ny. cusku lu fi'i li'u gi'e vecnu so'i nanba .e lo pelxu kruji .e lo sovda .e lo " &
      "livga .e lo sobde dembi .e lo tamca salta .e lo guzme .e lo rozgu jduli .e lo vifne " &
      "jisra .e lo titla bu'u lo romge jubme poi lamji le vorme",
    meaning:
      "N said \"Welcome!\" and sold much bread, yellow cream, eggs, liver, soya beans, tomato " &
      "salad, a melon, rose jelly, fresh juice and something sweet, at a chrome table beside " &
      "the door.",
  ),
  Sentence(
    text:
      ".i ry. citka ro le remdja gi'e pinxe lo kurki birje .e lo jinto djacu gi'e cortu lo " &
      "betfu",
    meaning: "R ate all the food, drank bitter beer and well water, and had a pain in the belly.",
  ),
  Sentence(
    text:
      "ni'o ry. noi lazni cu binxo lo tatpi bebgei gi'e dasni lo sipta'u gi'e cupra lo sipyvru " &
      "bu'u lo sudga je sipxau kicymatci ne'i lo cagypre bukmra",
    meaning:
      "R, who was lazy, became tired and giddy, put on pyjamas, and snored on a dry mattress, " &
      "good for sleep, in a farmer's tent.",
  ),
  Sentence(
    text:
      ".i ca lo donri ry. senva lo tepfau .i lo kerfa ruxpre noi dasni lo xekri silka boxfo cu " &
      "jersi ry. gi'e kavbu ry. gi'e jai gau galfi ry. lo sfofa gi'e tikpa sy.",
    meaning:
      "During the day R dreamed of a scary event. A hairy ghost, who wore a black silk sheet, " &
      "chased R, caught R, changed R into a sofa, and kicked it.",
  ),
  Sentence(
    text:
      ".i ca'o bo ky. cadli'u le rufsu rokci sefta be le nadmau dargu gi'e na denpa va'o lo " &
      "carvi .a lo dilnu",
    meaning:
      "Meanwhile K walked the rough rock surface of the harder road, and did not wait, in rain " &
      "or cloud.",
  ),
  Sentence(
    text: ".i lo citno pipybanfi noi limna cu dunda lo bloti jo'u lo limvra ky.",
    meaning: "A young frog, who was swimming, gave K a boat and an oar.",
  ),
  Sentence(
    text: ".i ca lo ctebixtei ky. muvdu fo le xamsi",
    meaning: "At twilight K moved across the sea.",
  ),
  Sentence(
    text: "ni'o ca lo mijycte vlipa lidvru le cagypre cu cikygau ry.",
    meaning: "In the powerful thunder of midnight the farmer woke R.",
  ),
  Sentence(
    text:
      ".i ry. kafke gi'e dapsku lu .y'y. .i .oi dapma .i .ii lerci .i .a'i mi bilga lo nu " &
      "sutra li'u",
    meaning: "R coughed, and cursed: \"H... Oh, damn! Help, it is late. I must be quick.\"",
  ),
  Sentence(
    text:
      ".i ry. terpa gi'e bajykla gi'e farlu lo rigni pesxu gi'e se tcexai bu'u lo cidni .e lo " &
      "jamfu degji",
    meaning:
      "R was afraid, came running, fell into disgusting mud, and was badly hurt at a knee and " &
      "a toe.",
  ),
  Sentence(
    text: ".i ku'i ky. noi tsali cu ragve le fanmo linji gi'e kixsku lu .uo .ui mi jinga li'u",
    meaning:
      "But K, who was strong, was across the finish line, and shouted: \"Done! Hooray, I " &
      "win!\"",
  ),
  Sentence(
    text: "ni'o le zvati girzu cu dansu",
    meaning: "The group that was there danced.",
  ),
  Sentence(
    text: ".i my. cupra lo saxmle zgike se pi'o lo makfa flani .i xy. bevri ky.",
    meaning: "M made harmonious, beautiful music with a magic flute. X carried K.",
  ),
  Sentence(
    text: ".i ry. ckeji gi'e cusku lu .io do drani .i .ua mi jimpe li'u",
    meaning: "R was ashamed, and said: \"With respect, you are right. Ah, I understand!\"",
  ),
  Sentence(
    text: ".i ky. fraxu gi'e cusku lu .iu .o'e .e'o mi'o simxu pendo li'u",
    meaning: "K forgave R, and said: \"Dear one, please let us be friends.\"",
  ),
  Sentence(
    text: ".i ry. spuda fi lu .ue logji sidbo li'u",
    meaning: "R answered: \"Oh! A logical idea.\"",
  ),
  Sentence(
    text: "ni'o le prosa cu ctuca le jboce'u lo du'u lo stodi cu xagmau lo sutra",
    meaning:
      "This prose teaches the community of Lojban that the steady is better than the quick.",
  ),
]
  ## List title, then sentences, in order that speaker reads them.
  ##   `ni'o` opens each paragraph, and three of them open title (19.3).
  ##     Text is written, so single one cancels no letter that `goi` gave; in talk it would.


func text*(sentences: openArray[Sentence]): string = sentences.mapIt(it.text).join(" ")
  ## Join sentences as one text.

func words*(text: string): seq[string] = text.split({' ', '.'}).filterIt(it.len > 0)
  ## List words of text, without pauses that it writes.


func placesPair*(word: string): seq[Slice[int]] =
  ## Give where each pair of neighbours stands in word, `'` with both vowels around it.
  for i in 0..<word.high:
    if word[i] != '\'': result.add i..(if word[i+1] == '\'': i + 2 else: i + 1)


func scorePairs*(heard, said: string): OrderedTable[string, PairScore] =
  ## Count for each pair of text said how often each of its sounds was written right.
  let outcomes = heard.outcomes(said)
  var first = 0  # First letter of word, among letters of whole text.
  for word in said.words:
    for place in word.placesPair:
      let is_right = outcomes[first+place.a..first+place.b].allIt(it == Right)
      result.mgetOrPut(word[place], PairScore()).said += 1
      result[word[place]].right += ord(is_right)
    first += word.len
