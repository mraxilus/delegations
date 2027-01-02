# rictaigau

ni'o ni'o ni'o le vi selgu'a cu papri gi'e jarco le tricu be ro jufra poi lo prenu cu ciska ke'a
  .i `ricysoho` cu tcidu le selci'a gi'e zbasu le tricu
  .i le papri cu skari ro valsi gi'e pixra le tricu

ni'o zo rictaigau noi lujvo fo lu tricu tarmi gasnu li'u cu sinxa lo prenu poi dunda lo tarmi lo
    tricu
  .i le vi selgu'a cu se cmene zo rictaigau ki'u lo nu le papri cu dunda lo tarmi le tricu
  .i lo cmene be ro selgu'a pe `bangu` cu sinxa lo gunka poi kurji lo tricu ku'o ja'i `#920`

## ni'o ni'o ni'o lo krasi

ni'o le vi selgu'a cu jersi `The Complete Lojban Language` noi `John Woldemar Cowan` cu ciska ke'a
  .i `Logical Language Group` cu dunda `CLL`
  .i le vi selgu'a cu jersi `1.1` noi selzba de'i li 2016 pi'e 8 pi'e 26 ta'i `ricysoho`
  .i lo cipra poi `CLL` cu casnu ke'a cu selcme lo cmene be le ckupau
  .i ro xusra pe lo javni pe `CLL` cu sitna lo krasi be vo'a

ni'o le smuni be lo valsi cu se cpacu le liste pe `Logical Language Group`
  .i `lojban-common` noi bakfu cu punji le liste le skami
  .i no fukpi be le liste cu zvati le vi selgu'a

ni'o vo mupli pe le papri cu zvati `ricysoho` to `#1605` toi
  .i le mumoi cu du la .alis. noi se cpacu ca lo nu zbasu gi'e na zvati `git`
  .i pa le vo mupli cu du `citri lo glibau` noi seljva `CC BY-SA 4.0` zi'e pe `Wikipedia` pe la
      lojban.
  .i le papri .e `src/ricysoho/samples/NOTICE.md` pe `ricysoho` cu cusku le krasi .e le crujva be
      le selci'a

## ni'o ni'o ni'o lo nu zbasu .e lo nu cipra

```sh
nim r koch check                               # from repository root: every check
nim r koch test contributor/bangu/rictaigau    # this project alone
nim r tools/build.nim translations             # fetch Alice, which page then holds
nim r tools/build.nim page                     # build editor page, one file in build/
nim r tools/build.nim drive                    # run suites of page in Chromium
nim r tools/build.nim system                   # print packages verbs and suites need
```

ni'o lo nu zbasu cu nitcu lo fanva poi `rictaigau.nimble` cu stodi ke'a ku'o .e `ricysoho` noi bakfu
  .i `atlas install` cu punji le bakfu `dependencies/`
  .i ro drata minde cu nitcu le bakfu
  .i ku'i lo minde po'u `system` cu nitcu lo fanva po'o

ni'o lo minde po'u `system` cu cusku ro bakfu poi lo minde .a lo cipra cu nitcu ke'a
  .i `SYSTEM` pe `tools/build.nim` cu cusku lo krinu be ro le bakfu
  .i lo minde po'u `drive` cu nitcu `Chromium` poi selcme `LOJBAN_CHROMIUM`
  .i va'o lo drata le minde cu cpacu `headless shell` pe `Chrome for Testing`
      lo sorcu pe `delegations`
  .i no cipra cu nitcu `node`

## ni'o ni'o ni'o lo papri

| papri | tcini | le se jarco |
| --- | --- | --- |
| [rictaigau: Lojban editor][papri] ![][pixra] | tool | do ciska gi'e viska le smuni .e le tricu |
| `en` | home | `write Lojban, and see its meaning and its tree` |

[papri]: https://claude.ai/artifact/HVbw8sfw6yGWs99EPxjBrn
[pixra]: pages/pictures/rictaigau.svg
[shot]: shot.png

ni'o le papri cu skari ro valsi ja'i le girzu be le selma'o be le valsi
  .i ri pixra lo linji pe le tricu ne'i le selci'a ji'a
  .i lo prenu cu ciska ne'i le se ciska poi skari
  .i le papri cu jarco le stuzi poi ro sumti cu zvati ke'a
  .i pa sumti cu jarco le cmene be le stuzi be vo'a
  .i pa tcita pe `FA` cu jarco le namcu be le stuzi
  .i le sumti poi le tcita cu lidne ke'a cu jarco le cmene be le stuzi po'o
  .i pa tanru cu jarco le selci'a be ro pagbu be vo'a mu'u `beautiful nest`
  .i pa jorne valsi .e pa cmavo poi natfe cu jmina lo glico valsi mu'u `and` .e `not`
  .i pa selbri .e pa tcita .e pa namcu cu jarco le glico selci'a .a le namcu be vo'a
  .i pa bridi cu jarco le selbri .e `›` .e pa sinxa ro stuzi mu'u `claim › see › ●●○`
  .i le se cuxna bridi cu jarco ro stuzi pa roi ta'i le sinxa .e le namcu .e le cmene mu'u
      `see › ● v1 seer ● v2 seen thing ○ v3 conditions`
  .i ca lo nu no da cu se cuxna kei pa culno stuzi cu jarco le sinxa po'o mu'u `●● ○ v3 conditions`
  .i ku'i le stuzi cu jarco le cmene va'o lo nu le linji be le sumti be le stuzi cu katna le cmene
  .i pa linji pe zo be cu jarco `of` .e le selci'a be le valsi poi zo be cu jorne ke'a mu'u
      `of friend`
  .i le linji poi zo be cu jorne ke'a cu simsa pa bridi va'o lo nu no bridi cu jarco le stuzi
  .i lo kunti selci'a cu jmina no sinxa mu'u `claim › ●` pe lu mi me la djan. li'u
  .i le se skicu cu culno le pamoi stuzi be le selbri pe pa sumti pe `LE` mu'u `friend › ●●`
  .i ku'i le pamoi stuzi be pa seltau cu kunti mu'u `beautiful › ○●○○`
  .i le ctuca be pa brivla cu liste ro stuzi be ri .e lo sumti poi zvati ke'a
  .i ro namcu be pa stuzi cu se lidne le lerfu be le valsi poi ralju le selbri mu'u `k1` pe zo klama
  .i pa cmavo be `SE` cu galfi le porsi .e le namcu be ro stuzi mu'u `k1 destination` pe zo mi
      ne'i lu mi se klama li'u
  .i pa lujvo cu jarco le glico valsi .e ro pagbu poi le jvoste cu ciska ke'a
  .i le ctuca be pa lerfu .a pa sinxa cu jarco le smuni be ro valsi poi le lerfu .a le sinxa cu
      sinxa ke'a
  .i pa mlana cu vasru le ctuca .e le tricu gi'e jarco va'o lo nu da cu se cuxna .a lo nu le prenu
      cu kalri le tricu
  .i ro linji be le se ciska cu ganra le mulno se viska va'o lo nu le mlana cu ganlo
  .i le papri cu ciska ro cmene ta'i lo glico .a la lojban.
  .i le batke po'u `/` cu kalri le liste be ro se zukte
  .i so'e se zukte cu ponse pa batke poi pilno `Alt`
  .i ro se cuxna .e ro batke cu linji be pa selci'a poi le prenu cu ka'e galfi ke'a ne'i le liste

ni'o lo minde po'u `page` zbasu le papri `pages/editor.html`
  .i ko rapli gubgau le papri fi `build/editor.html` ba ro cenba poi galfi lo selja'o be le papri
  .i ko punji `URL` ne'i `pull request` .e lo notci poi cusku lo du'u le selgu'a cu bredi

## ni'o ni'o ni'o lo ca ckaji be le vi selgu'a

ni'o le ci vreji .e ro pinka pe le samtci .e le papri cu me lo jboselci'a poi le genturfa'i cu tcidu
    ke'a
  .i `suites/test_prose_own.nim` cu tcidu ro le selci'a sepi'o le genturfa'i gi'e fliba va'o ro
      srera
  .i no prenu cu tcidu ro lo jufra pe le vi selci'a
