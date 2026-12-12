## lo mupli pe le papri poi skari lo valsi gi'e pixra lo linji to `text_layers.nim` toi
##   .i le samtci pe le papri .e le sabji samtci pe le cipra cu pilno le mupli

{.experimental: "strictFuncs".}

import ./wikipedia/citri_lo_glibau


const  # lo mupli pe le papri pe lo nu ciska
  SAMPLES* = [
    ("so'i", "coi la .alis. .i lo melbi zdani poi mi viska ke'a cu barda .i mi djica lo nu " &
        "klama fi lo zarci kei ui .i ko'a pu dunda lo pa plise do"),
    ("tanru", "lo cmalu ke melbi zdani cu se zbasu mi ca lo prulamdei"),
    ("jorne", "lo gerku .e lo mlatu cu sutra bajra .ije mi na nelci lo xekri mlatu"),
    ("be", "la djan. cu tavla be lo glico bei mi"),
    ("lu", "lu coi li'u se cusku la djan."),
    ("la .gendlin.", "ni'o lu\nlo jetnu goi ko'a cu ba'o co'a jetnu\n" &
        ".i lo nu tugni fi ko'a cu na rinka lo nu ko'a zenba lo ka xlali\n" &
        ".i lo nu na stace fi ko'a cu na rinka lo nu ko'a canci\n" &
        ".i je ki'u lo nu ko'a jetnu kei ko'a cu zvati lo nu jikca ko'a\n" &
        ".i no da poi jitfa cu zvati lo nu lifri da\n" &
        ".i lo prenu goi ko'e cu ka'e renvi lo jetnu ki'u lo nu ko'e ba'o co'a renvi ko'a\n" &
        "li'u se cusku la .iudjin.gendlin."),
    ("la .kits.", "ni'o lu xu ro lo makfa cu vofli cliva ca lo nu lo lenku saske cu sampu " &
        "pencu\n.i lo se macte'a tanbargu goi ko'a pu zvati lo tsani\n" &
        ".i ma'a djuno fi lo te jivbu be ko'a ku .e lo tengu be ko'a\n" &
        ".i ko'a se vasru le kandi liste be lo'i fadni\n" &
        "li'u se cusku la .djan.kits. fo la .leimi'as.\n" &
        "ni'o lu no da cu sampu li'u se cusku la .ritcyrd.fainmen.\n" &
        "ni'o lu ganai ma'a na ka'e gleki tu'a lo sampu zasti gi lo nu ma'a jmive cu ro roi " &
        "kunti\nni'o va'i ro da to ro da poi ca'a zasti toi cu ka'e se vasru la'e lu le kandi " &
        "liste be lo'i fadni li'u ba zi ja ba zu ku\n" &
        "ni'o do cuxna pa lo re cumki\n" &
        "ni'o pa cumki cu nu do jdice lo du'u ro da zifre lo nu nalmakfa gi'e ka'e te djuno " &
        "gi'e ka'e se ciksi fo lo saske gi'e to'u zasti kei gi'e ku'i za'o selku'ixau\n" &
        "ni'o lo drata cu nu do ze'e ba ku jmive gi'e dunku lo nu tatpi lo nu zasti kei kei noi " &
        "no da danfu ke'a\n" &
        "to ni'o lo nu sezyticygau cu ka'e se cuxna lo drata be do gi'e ku'i na ka'e se cuxna " &
        "do toi\nli'u se cusku la .eli'ezer.iudykauskis."),
    (TITLE_ARTICLE, TEXT_ARTICLE),
  ]
    ## le cmene .e le selci'a be ro mupli
    ##   .i le papri cu pixra le pamoi mupli ca lo nu cfari
    ##   .i la .gendlin. .e la .kits. cu xe fanva lo se cusku to `D2 a` pe `#1382` toi
    ##   .i le romoi mupli cu se cpacu fi `Wikipedia` to `#1382D5 b` toi
