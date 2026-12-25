## lo mupli pe le papri poi skari lo valsi gi'e pixra lo linji to `text_layers.nim` toi
##   .i le samtci pe le papri .e le sabji samtci pe le cipra cu pilno le mupli

{.experimental: "strictFuncs".}

import ./wikipedia/citri_lo_glibau


const  # lo lisri poi le papri cu jarco ke'a ca lo nu cfari
  TITLE_TALE = "cicyractu .e cakyrespa"  ## le cmene be le lisri
  TEXT_TALE* =
    "ni'o ju'i lojbo verba di'e cifylisri lo nu lo cicyractu goi ry. ge'u .e lo cakyrespa goi " &
    "ky. cu bajyjvi\n" &
    "  .i ry. noi xabju lo kevzda lazyzda cu jgira gi'e cusku lu .o'a ba'e mi xagrai bajra " &
    "bu'u ro gugde pe le rolzda\n" &
    "  .i no da nafxu'a\n" &
    "  .i .uu doi ky. noi xajmi je juxre je masno cadzu zo'o na cumki fa lo nu do jinga li'u\n" &
    "  .i ky. cisma gi'e spuda fi lu .ie mi masno\n" &
    "  .i ku'i .ia mi stodi je kakne gi'e cilre gi'e xagze'a\n" &
    "  .i .o'o .u'o mi talsa do li'u\n\n" &
    "ni'o lo lorxu goi ly. ge'u .e lo kumte .e lo jipci .e lo bifce .e lo toldi .e lo mirli " &
    "goi my. ge'u .e lo labyxu'e ropno xirma goi xy. cu sanli le clani cripu be le blanu rirxe\n" &
    "  .i lo melbi pavyseljirna cu pajni gi'e ganzu fi lo kukte sanmi\n" &
    "  .i le dargu cu pagre le glare sudyfoi .e le cilmo pitytu'a gi'e jibni le caxno xamsi " &
    "gi'e se fanmo le vu barda cindu poi cpana le salpo cmana\n\n" &
    "ni'o ca lo lenku cerni ly. kixsku lu .e'e ko bredi li'u\n" &
    "  .i le nu jivna cu cfari\n" &
    "  .i ry. suksa plipe gi'e bajli'a\n" &
    "  .i ky. cidydzu ne'a le pezli bitmu\n\n" &
    "ni'o ba zi ku ry. zgana lo cizra bifmlo noi se pagbu lo ganynalci\n" &
    "  .i lo nabzba goi ny. noi dasni lo mapku cu zalvi lo mavji .e lo bavmi\n" &
    "  .i lo slabu kafpatxu ckafi cu febvi\n" &
    "  .i lo panci cu pacyxlu ry.\n" &
    "  .i ny. cusku lu fi'i li'u gi'e vecnu so'i nanba .e lo pelxu kruji .e lo sovda .e lo " &
    "livga .e lo sobde dembi .e lo tamca salta .e lo guzme .e lo rozgu jduli .e lo vifne " &
    "jisra .e lo titla bu'u lo romge jubme poi lamji le vorme\n" &
    "  .i ry. citka ro le remdja gi'e pinxe lo kurki birje .e lo jinto djacu gi'e cortu lo " &
    "betfu\n\n" &
    "ni'o ry. noi lazni cu binxo lo tatpi bebgei gi'e dasni lo sipta'u gi'e cupra lo sipyvru " &
    "bu'u lo sudga je sipxau kicymatci ne'i lo cagypre bukmra\n" &
    "  .i ca lo donri ry. senva lo tepfau\n" &
    "  .i lo kerfa ruxpre noi dasni lo xekri silka boxfo cu jersi ry. gi'e kavbu ry. gi'e jai " &
    "gau galfi ry. lo sfofa gi'e tikpa sy.\n" &
    "  .i ca'o bo ky. dzuli'u le rufsu rokci sefta be le nadmau dargu gi'e na denpa va'o lo " &
    "carvi .a lo dilnu\n" &
    "  .i lo citno pipybanfi noi limna cu dunda lo bloti jo'u lo limvra ky.\n" &
    "  .i ca lo ctebixtei ky. muvdu fo le xamsi\n\n" &
    "ni'o ca lo mijycte vlipa lidvru le cagypre cu cikygau ry.\n" &
    "  .i ry. kafke gi'e dapsku lu .y'y.\n" &
    "  .i .oi dapma\n" &
    "  .i .ii lerci\n" &
    "  .i .a'i mi bilga lo nu sutra li'u\n" &
    "  .i ry. terpa gi'e bajykla gi'e farlu lo rigni pesxu gi'e se tcexai bu'u lo cidni .e lo " &
    "jamfu degji\n" &
    "  .i ku'i ky. noi tsali cu ragve le fanmo linji gi'e kixsku lu .uo .ui mi jinga li'u\n\n" &
    "ni'o le zvati girzu cu dansu\n" &
    "  .i my. cupra lo saxmle zgike se pi'o lo makfa flani\n" &
    "  .i xy. bevri ky.\n" &
    "  .i ry. ckeji gi'e cusku lu .io do drani\n" &
    "  .i .ua mi jimpe li'u\n" &
    "  .i ky. fraxu gi'e cusku lu .iu .o'e .e'o mi'o simxu pendo li'u\n" &
    "  .i ry. spuda fi lu .ue logji sidbo li'u\n\n" &
    "ni'o le prosa cu ctuca le jboce'u lo du'u lo stodi cu xagmau lo sutra"
    ## le lisri be lo nu lo cicyractu .e lo cakyrespa cu bajyjvi
    ##   .i `Architect` dunda le lisri
    ##   .i pa linji cu vasru pa jufra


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
    (TITLE_TALE, TEXT_TALE),
    (TITLE_ARTICLE, TEXT_ARTICLE),
  ]
    ## le cmene .e le selci'a be ro mupli
    ##   .i le romoi vo mupli cu porsi ja'i lo ni ri clani
    ##   .i le papri cu jarco `TEXT_TALE` ca lo nu cfari
    ##   .i la .gendlin. .e la .kits. cu xe fanva lo se cusku to `D2 a` pe `#1382` toi
    ##   .i le romoi mupli cu se cpacu fi `Wikipedia` to `#1382D5 b` toi
