## Hold passage that speaker reads aloud, so that one reading tests each pair of sounds.
##   Pair is two sounds that stand beside each other inside one word, since each one changes other.
##     Letter stands for sound here, so `bai` holds pairs `ba` and `ai`.
##     `'` stands only between two vowels (3.5), so it makes one pair with both of them.
##   Passage holds each pair that lojban permits, i.e. 423 (`suites/test_passage.nim`).
##   It is story, since speaker reads story as people talk, and reads list as list.
##     Hare and tortoise come from fable of Aesop, which no licence binds.
##     Cost: it takes 553 words, where bare words that hold same pairs would be about 140.
##   Letters name most characters again, as `ry.` for `cicyractu`, since each holds pair with `y`.
##   What it leaves out, so speech that it scores well can still fail there:
##     Run of three consonants or more, of which it holds few.
##     `iy` and `uy`, which only names hold (3.4).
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
    text:
      ".i .a'a doi lojbo verba di'e cifylisri lo nu lo cicyractu goi ry. ge'u .e lo cakyrespa " &
      "goi ky. cu bajyjvi",
    meaning:
      "Listen, O Lojban children: the next is a children's story of how a hare (R) and a " &
      "tortoise (K) ran a race.",
  ),
  Sentence(
    text:
      ".i ry. noi xabju lo kevzda lazyzda cu jgira gi'e cusku lu .o'a ba'e mi vajrai bajra " &
      "bu'u ro gugde pe le rolzda .i no da nafxu'a .i .uu doi ky. noi xajmi je juxre je masno " &
      "zo'o na cumki fa lo nu do jinga li'u",
    meaning:
      "R, who lived in a cave with its family, was proud, and said: \"Ha! I am the best runner " &
      "in every country of the world. Nobody denies it. Poor funny, clumsy, slow K, it is not " &
      "possible that you win!\"",
  ),
  Sentence(
    text:
      ".i ky. cisma gi'e spuda lu .ie mi masno .i ku'i .ia mi stodi je kakne gi'e cilre gi'e " &
      "xagze'a .i .o'o .u'o mi talsa do li'u",
    meaning:
      "K smiled and answered: \"Yes, I am slow. But I believe that I am steady and able, that " &
      "I learn, and that I get better. Patience, and courage: I challenge you.\"",
  ),
  Sentence(
    text:
      ".i lo lorxu .e lo kumte .e lo jipci .e lo bifce .e lo toldi .e lo mirli .e lo labyxu'e " &
      "ropno xirma cu sanli le clani cripu be le blanu rirxe",
    meaning:
      "A fox, a camel, a hen, a bee, a butterfly, a deer and a pink European horse stood on " &
      "the long bridge over the blue river.",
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
    text: ".i ca lo lenku cerni ly. kixsku lu .e'e ko bredi li'u .i le nu jivna cu cfari",
    meaning: "On a cold morning L (the fox) shouted: \"Come on, be ready!\" The contest began.",
  ),
  Sentence(
    text: ".i ry. suksa plipe gi'e bajli'a .i ky. cidydzu ne'a le pezli bitmu",
    meaning: "R suddenly leapt, and ran off. K crawled along the hedge.",
  ),
  Sentence(
    text: ".i ba zi ry. zgana lo cizra bifmlo noi se pagbu lo ganynalci",
    meaning: "Soon R saw a strange windmill with wide wings.",
  ),
  Sentence(
    text: ".i lo plana nabzba goi ny. noi dasni lo mapku cu zalvi lo mavji .e lo bavmi",
    meaning: "A fat baker (N), who wore a cap, was grinding oats and barley.",
  ),
  Sentence(
    text: ".i lo slabu kafpatxu cu febvi .i lo panci cu pacyxlu ry.",
    meaning: "An old coffee pot was boiling. The smell tempted R.",
  ),
  Sentence(
    text:
      ".i ny. cusku lu fi'i li'u gi'e vecnu so'i nanba .e lo pelxu kruji cirla .e lo sovda .e " &
      "lo livga .e lo sobde dembi .e lo tamca salta .e lo guzme .e lo rozgu jduli .e lo vifne " &
      "jisra .e lo titla perli bu'u lo romge jubme poi lamji le vorme",
    meaning:
      "N said \"Welcome!\" and sold much bread, yellow cream cheese, eggs, liver, soya beans, " &
      "tomato salad, a melon, rose jelly, fresh juice and a sweet pear, at a chrome table " &
      "beside the door.",
  ),
  Sentence(
    text: ".i ry. citka ro remdja gi'e pinxe lo kurki birje .e lo jinto djacu gi'e cortu lo betfu",
    meaning: "R ate all the food, drank bitter beer and well water, and had a pain in the belly.",
  ),
  Sentence(
    text:
      ".i ry. noi lazni cu binxo lo tatpi bebgei gi'e dasni lo sipta'u gi'e gasnu lo sipyvru " &
      "bu'u lo sudga je sipxau kicymatci ne'i lo cagypre bukmra",
    meaning:
      "R, who was lazy, became tired and giddy, put on pyjamas, and snored on a dry mattress, " &
      "good for sleep, in a farmer's tent.",
  ),
  Sentence(
    text:
      ".i ca lo donri ry. senva lo tepfau .i lo kerfa ruxpre noi dasni lo xekri silka boxfo cu " &
      "jersi ry. gi'e kavbu ry. gi'e galfi ry. lo sfofa gi'e tikpa sy.",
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
    text: ".i ca lo ctebixtei ky. muvdu ragve le xamsi",
    meaning: "At twilight K moved across the sea.",
  ),
  Sentence(
    text: ".i ca lo mijycte lo vlipa lidvru cu cikygau ry.",
    meaning: "At midnight powerful thunder woke R.",
  ),
  Sentence(
    text:
      ".i ry. kafke gi'e dapsku lu .y'y. .i .oi dapma .i .ii mi lerci .i .a'i mi bilga lo nu " &
      "sutra li'u",
    meaning: "R coughed, and cursed: \"Uh... Oh, damn! Help, I am late. I must be quick.\"",
  ),
  Sentence(
    text:
      ".i ry. terpa gi'e bajykla gi'e farlu lo rigni pesxu gi'e tcexai lo cidni .e lo jamfu " &
      "degji",
    meaning:
      "R was afraid, came running, fell into disgusting mud, and badly hurt a knee and a toe.",
  ),
  Sentence(
    text: ".i ku'i ky. noi tsali cu ba'o ragve le linji gi'e kixsku lu .uo .ui mi jinga li'u",
    meaning: "But K, who was strong, had crossed the line, and shouted: \"Done! Hooray, I win!\"",
  ),
  Sentence(
    text: ".i le zvati girzu cu dansu",
    meaning: "The group that was there danced.",
  ),
  Sentence(
    text: ".i my. cupra lo saxmle zgike se pi'o lo makfa flani .i xy. lafti ky.",
    meaning:
      "M (the deer) made harmonious, beautiful music with a magic flute. X (the horse) lifted " &
      "K.",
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
    text: ".i ry. spuda lu .ue logji sidbo li'u",
    meaning: "R answered: \"Oh! A logical idea.\"",
  ),
  Sentence(
    text: ".i le prosa cu ctuca le jboce'u lo du'u lo stodi cu xagmau lo sutra",
    meaning:
      "This prose teaches the community of Lojban that the steady is better than the quick.",
  ),
]
  ## List sentences in order that speaker reads them.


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
