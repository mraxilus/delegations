## ralte lo prosa pe `Wikipedia` pe la lojban. mu'i lo mupli to `#1382D5 b` toi
##   .i lo selci'a pe `Wikipedia` pe la lojban. seljva `CC BY-SA 4.0`
##   .i `NOTICE.md` noi lamji le vi datnyvei cu cusku lo du'u le datnyveiste poi vasru le vi
##       datnyvei cu seljva le crujva gi'e no roi seljva le crujva pe `delegations`
##   .i `NOTICE.md` cu cusku lo pruce poi zbasu le vi datnyvei
##   .i no samtci pe le vi selgu'a cu ciska le vi datnyvei
##   .i se ki'u bo lo cnino terga'i cu nitcu lo nu rapli le pruce

{.experimental: "strictFuncs".}


const  # le prosa pe `Wikipedia` poi mupli
  TITLE_ARTICLE* = "citri lo glibau"  ## lo cmene be le prosa
  REVISION_ARTICLE* = 113344  ## le terga'i poi le selci'a cu selkra ke'a
  PAGE_ARTICLE* = 1697  ## le namcu pe le papri pe le prosa ne'i `Wikipedia`
  TEXT_ARTICLE* =
    "ni'o ni'o 0 mo'o lo glibau goi ko'a cu se banlanzu loi xinjoiro'o to'u\n" &
    "  .i to'u nai ko'a ce lo do'orbau ku ce lo bangrnederlanda ku ce lo bangrfrizi ku ce lo " &
    "drata poi bangu cu cmima lo'i stici kaurdo'o bangu poi lu'o ke'a klesi loi kaurdo'o bangu " &
    "poi klesi lo xinjoiro'o banlanzu\n" &
    "  .i ku'i so'i lo nunvlafu'i be ze'u lo ko'a citri pu selja'e lo du'u ji'i 60 ce'i lo " &
    "cabna rolvla pu farvi fi lo valsi be fi lo la'orbau\n" &
    "  .i loi tadni cu na'o fendi lo ko'a citri lo'i vo pagbu no'u lo tolci'o glibau to " &
    "lirgli toi ku ce'o lo midju glibau ku ce'o lo purci ke cabna glibau ku ce'o lo cabna " &
    "glibau\n\n" &
    "ni'o 1 pi'e 1 mo'o lo nu lo latmo sosygugje'a pu ca'o turni loi natmrbritono ku jo'u so'e " &
    "lo ritplu cu nanca li ji'i 350\n" &
    "  .i ba zi loi latmo cu co'a vimcu loi sonci lo daplu de'i li 0410 te zu'e lo nu tsaze'a " &
    "badgau fi lo midju be lo sosygugje'a\n" &
    "  .i ba lo nu loi latmo cu cliva kei ku loi natmrbrituru cu cafne gunta loi natmrbritono\n" &
    "  .i se mu'i bo ri cpedu fi loi dzido'o natmi fe lo nu vo'i sidju vo'a lo nu badgau lo " &
    "vo'a tutra de'i ji'i li 0450\n" &
    "  .i lo natmrsaksa cu klama gi'e jinga fi lo natmrbrituru\n" &
    "  .i ku'i nelci lo ritplu\n" &
    "  .i se mu'i bo lo go'i ku joi lo natmrfrizi joi natmrgiutu joi natmrlangla ku cu gunta " &
    "loi natmrbritono\n" &
    "  .i ba'o ponse so'e lo ritplu de'i li ji'i 0650\n" &
    "  .i loi bangu be fe loi gunta cu ze'u selxre lo tolci'o glibau\n\n" &
    "ni'o 1 pi'e 2 mo'o lo tolci'o glibau goi ko'e cu mutce vlatikykai ca lo nu co'a se banta'a\n" &
    "  .i ku'i loi nunvlastika cu ze'u lujyjdika\n" &
    "  .i ri'a bo tu'e pa mai pi so'e lo selbau cu ke se sadgunta je tolselctu ke'e " &
    "natmrbritono tercange\n" &
    "  .i je re mai ko'e cu se banta'a co cabna lo tolci'o berdo'obau noi jibni ko'e lo ka " &
    "ckini zi'e noi bangu lai vikingr. poi ke'a lo gligu'e de'i li 0790 bi'o ji'i 1040 gunta " &
    "ce'o co'arxabju\n" &
    "  .i je ci mai lo drata cu fasnu tu'u\n\n" &
    "ni'o 1 pi'e 3 mo'o lo nu loi glico co'a birti lo xi'ojda de'i li 0597 cu jmina so'i lo " &
    "valsi be fi lo la'orbau ku .e lo xesybau be'o ko'e\n" &
    "  .i je lai vikingr. cu jmina lo valsi be fi lo tolci'o berdo'obau be'o noi so'i lo se " &
    "farvi be fi ke'a cu ca ca'o valsi be fi lo cabna glibau\n\n" &
    "ni'o 1 pi'e 4 mo'o la bE,o,uulf. noi bralisrypemci cu balrai lo'i selfi'i be bau lo " &
    "tolci'o glibau\n\n" &
    "ni'o 2 pi'e 1 mo'o lo natmrnormanda poi klesi lai vikingr. lo ka pu co'arxabju la " &
    "normandIs. gi'e co'a banta'a lo tolci'o fasybau ku'o zi'e poi se turni la uiliym cu " &
    "sadgunta le gligu'e de'i li 1066\n" &
    "  .i lo go'i cu lebna so'a lo kamca'ijibri gi'e ru'i banta'a lo fasybau noi selme'e lu lo " &
    "bangrgliconormanda li'u ne'i lo gligu'e\n" &
    "  .i lu lo midju glibau li'u cu cmene ko'a ba lo nu sadgunta\n\n" &
    "ni'o 2 pi'e 2 mo'o so'a loi glico selbau cu tercange\n" &
    "  .i se ki'u bo lo nu ko'a jai bau se ciska cu tolcafne\n" &
    "  .i se ki'u bo lo nunvlastika po'e ko'a cu ru'i sapyze'a\n" &
    "  .i lo fraso bo selbau ke ciskyseljibri jo'u jdaka'i cu na'o ciska pi so'e loi selci'a " &
    "be bau ko'a\n" &
    "  .i je lo go'i so'i roi ciska matygau lo glico bansna lo fraso lerfu\n" &
    "  .i je smadi be fi lo tolsau ke glico bansna\n" &
    "  .i lo temci pe lo midju glibau cu krasi lo ni lo lerfu pe lo cabna glibau cu to'e " &
    "mapti lo ri bansna\n\n" &
    "ni'o 2 pi'e 3 mo'o lo gligu'e cu jamna lo fasygu'e soi vo'a vo'e de'i li 1202 bi'o 1214\n" &
    "  .i ja'e bo la djon poi glico nolraitru cu po'ecri la normandIs\n" &
    "  .i lo nobli poi ponse lo tumla be lo re tutra poi lamji la glico naxle cu bilga ge lo " &
    "nu cuxna pa lo re gugde poi vo'a ba tcejunri nupre lo nu se turni lo nolraitru be ke'a ku " &
    "gi lo nu po'ecri lo tumla be lo drata gugde\n" &
    "  .i lo si'o glico natmi cu co'a sevzi lo go'i poi cuxna lo gligu'e\n" &
    "  .i je lo ni lo glibau cu se banta'a lo se go'i cu ze'u zenba\n" &
    "  .i ca'o bo lo glico nobli cu jmina su'o re xecto be lo valsi be fi lo fasybau be'o ku " &
    "lo glibau\n" &
    "  .i lo ni lo valsi cu se jmina cu traji ca lo 14moi ctona'a\n\n" &
    "ni'o 2 pi'e 4 mo'o la xekri nunmrobi'o noi terbi'a cu pa re'u se bevri fi lo gligu'e de'i " &
    "li 1348\n" &
    "  .i lo nu lo prenu cu mrobi'o ri'a xy ny cu rinka lo za'i loi gunka cu na'e banzu\n" &
    "  .i lo se go'i cu rinka lo nu loi xanpligu'a poi banta'a lo glico cu rifyze'a\n" &
    "  .i ca bo lo ni lo tcadyxabju vecnu cu banta'a lo glibau cu zenba\n" &
    "  .i lo re nunze'a bi'u nai jo'u lo drata cu rinka lo nu lo ni lo glibau cu se banta'a " &
    "cu zenba\n\n" &
    "ni'o 2 pi'e 5 mo'o lai lisri pe la kAntyrbyrix noi la djefris tcoser tolmulno famgau " &
    "finti de'i me'i li 1400 cu balrai lo'i selfi'i be bau lo midju glibau\n\n" &
    "ni'o 3 pi'e 1 mo'o ca'o lo nu la reneisans cfari ku zenba fa lo ni loi glico prenu cu " &
    "jinvi lo si'o lo ri bangu cu dunli lo la'orbau e lo fasybau lo ka ka'e jai bau cusku ro " &
    "sidbo\n" &
    "  .i se mu'i bo lo re mei cu cabna fasnu\n" &
    "  .i pa mai lo finti cu troci lo nu zbasu lo ve drani be fe lo ka lerfendi e lo ka gerna " &
    "e lo ka valsi se cuxna\n" &
    "  .i re mai zenba fa lo ni lo valsi be lo la'orbau cu se fukpi\n" &
    "  .i lo nunvlafu'i cu cfari ca'o lo nu lo midju glibau cu se banta'a\n" &
    "  .i loi fu'ivla cu cusku lo sidbo poi mapti no valsi be fi lo glibau ku'o na gi'o se " &
    "pilno fi lo nu basti lo ca valsi be lo panra ca'o lo nu junri ja vajni finti\n" &
    "  .i la uiliym ceikspir cu traji lo ka fu'irgau lo valsi be fi lo glibau be'o lo valsi be " &
    "fi lo fange\n" &
    "  .i su'o re vlasrocku be loi cnino je nandu valsi cu co'a se prizba ce'o fatri te zu'e " &
    "lo nu sidju loi finti lo nu pilno ra\n\n" &
    "ni'o 3 pi'e 2 mo'o ca'o lo nu lo purci ke cabna glibau cu se banta'a ku ko'a cu lifri lo " &
    "karsna za'e puvytceficybi'o\n" &
    "  .i zu'u ro tordu je selbasna karsna pe lo purci ke cabna glibau cu mintu ra pe lo cabna " &
    "glibau\n" &
    "  .i zu'u nai ro lo clani karsna co'a mutce ficybi'o de'i lo 15moi ctona'a\n" &
    "  .i ji'a loi to'e selbasna karsna cu binxo lo terle'u be fi me'o y bu\n" &
    "  .i loi lerfu be fi lo karsna cu stodi ca lo nu lo karsna cu ficybi'o\n" &
    "  .i ro da poi lerfu fi lo karsna zo'u ja'e tu'e lo glico terle'u be fi da cu frica lo " &
    "drata ropno terle'u be fi da\n" &
    "  .i je bo lo ni lo selci'a valsi cu mapti lo selbacru panra valsi cu ze'u jdika\n" &
    "  .i zu'u lo nu lo nau selbau cu tcidu loi selfi'i be la ceikspir cu na'e nandu\n" &
    "  .i zu'u nai lo nu ra jimpe tirna lo selbacru be bau lo purci ke cabna glibau cu je'a " &
    "nandu tu'u\n\n" &
    "ni'o 3 pi'e 3 mo'o loi selfi'i be la ceikspir ku jo'u lo xelfanva be lo xi'orcesycku " &
    "be'o pe la djeimyz poi nolraitru ge'u poi se mulgau de'i li 1611 cu balrai lo'i selfi'i " &
    "be bau lo purci ke cabna glibau\n\n" &
    "ni'o 4 pi'e 1 mo'o lo nu pa'ergau lo glibau ku jo'u lo nu zbasu lo ve drani be fo ko'a cu " &
    "se tcegunka ca'o lo so'u bavlamji ctona'a\n" &
    "  .i la'e di'e cu misno nuntoi\n" &
    "  .i tu'e 1 mai la djOnatan suift cu stidi lo nu lo kamni be te zu'e lo nu fe lo glibau " &
    "ku xagmaugau je stogau be'o cu se zbasu\n" &
    "  .i loi fraso e loi natmrtalia pu ba'o zbasu lo panra kamni\n" &
    "  .i je'u loi glico cu zbasu no panra kamni\n" &
    "  .i je ku'i lo nu casnu ri cu ctuca so'i glico ge lo du'u lo bangu ka'e se prali fi lo " &
    "nu troci co xagmaugau ri gi lo du'u la'a no da ka'e fanta lo nu lo'e bangu ba ru'i farvi\n" &
    "  .i 2 mai lo pa moi lo'i cukta be lo selski gerna be lo glibau cu se gubgau de'i li 1734\n" &
    "  .i 3 mai la samiu,yl djonson cu mulgau lo pa moi nuntoi be fi lo nu finti lo mulno ke " &
    "glico vlasrocku be'o ku de'i li 1755\n" &
    "  .i 4 mai lo glico vlasrocku pe la oksford ge'u noi ke mulno je tcilykai ke'e pe'a " &
    "pixra be ro glico valsi be ze'u lo ri citri cu se finti de'i li 1858 bi'o 1928 tu'u\n\n" &
    "ni'o 4 pi'e 2 mo'o ca lo nu lo cabna glibau cu se banta'a ku lo ritygu'e cu zbasu lo ri " &
    "sosygugje'a\n" &
    "  .i pu lo nu lo 19moi ctona'a cu fanmo kei lo ritygu'e cu turni lo tumla be ne'i ro " &
    "braplu\n" &
    "  .i ja'e bo tu'e lo glibau cu binxo lo bangu poi ke pa moi jo nai re moi ke'e tercli " &
    "ne'i lo brito sosygugje'a\n" &
    "  .i je bo lo ka klani cu se zenba lo bangu jo'u banlanzu ku poi krasi lo valsi poi " &
    "ko'a fu'irgau ke'a tu'u\n\n" &
    "ni'o 4 pi'e 3 mo'o lo brito e lo merko cu certu lo gundi e lo saske e lo cemske e lo " &
    "samske\n" &
    "  .i ja'e bo finti so'o xecto valsi poi skicu lo cnino ke sidbo ce mi'irlarcu\n" &
    "  .i je lo banta'a be lo drata bangu cu fu'irgau fi so'i cnino ke glico valsi\n\n" &
    "ni'o 5 pi'e 1 mo'o lo glibau cu nau vajrai lo'i bangu loi vrici selbau poi simxu casnu\n" &
    "  .i ko'a cu pa moi lo'i selcli bangu be ji'i 400 ki'o ki'o prenu\n" &
    "  .i je ko'a cu re moi lo'i selcli bangu be za'u 350 ki'o ki'o prenu\n" &
    "  .i je ko'a cu bangu co truci'e fi za'u 50 gugde\n" &
    "  .i lo'i xa bangu poi selpli fi lo nu zbasu loi lojbo gismu ku cu se cmima ko'a ce lo " &
    "jugbau ku ce lo xinbau ku ce lo sanbau ku ce lo rukybau ku ce lo rabybau"
    ## le selci'a be le prosa
    ##   .i pa jufra cu krasi ro linji
    ##   .i pa kunti linji cu sepli re ju'agri
