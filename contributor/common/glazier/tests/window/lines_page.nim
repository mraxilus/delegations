## Hold what page of Chromium 159 on Linux gave for texts in font faces of store, 2027-01-01.
##   Page asked for `text-rendering: geometricPrecision`, and for each size, room and scale below.
##   Texts were drawn by seed from words, signs and letters of three scripts.
##   Scripts that made this stand in comment of repository issue 2025.

{.experimental: "strictFuncs".}


type  #  Define texts, and what page said of each.
  Face* {.pure.} = enum  ## Define font faces of store that texts are set in.
    Sans, Strong, Bold, Serif, Italic, Mono, Math, Symbols,

  Placed* = object  ## Define text in one line, with place of each letter as page tells it.
    faces*: seq[Face]
    size*, spacing*, scale*: float
    text*: string
    width*: float
    places*: string  ## List them in pixels of layout, parted by blanks.

  Broken* = object  ## Define text in box, with lines that page broke it into, parted by `|`.
    faces*: seq[Face]
    size*, spacing*, scale*, width*: float
    should_cut*: bool
    text*, lines*: string

  Stood* = object  ## Define height of line, and where its baseline stands.
    faces*: seq[Face]
    size*, line*, scale*: float
    text*: string
    height*, baseline*: float


#!fix off
const
  TEXTS_PLACED* = @[
    Placed(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 19.0,
      spacing: -0.01, scale: 1.5, width: 234.0104,
      text: "½ Ъ (a+b)² brown Type \"T\"",
      places: "0.0 15.6667 20.4167 34.0625 38.8125 44.7812 55.7604 66.4375 78.1458 84.1042 " &
        "90.9062 95.6562 107.3646 115.1354 126.2292 141.8125 153.8229 158.5729 168.8333 " &
        "179.0312 190.7396 201.5833 206.3333 215.0417 225.6771",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 19.0,
      spacing: 0.02, scale: 1.0, width: 132.1875,
      text: "[0..9] Ty, quick",
      places: "0.0 6.625 17.875 23.3438 28.8125 40.0625 46.6875 52.0156 62.5781 71.8906 77.3594 " &
        "82.6875 94.75 106.875 112.1562 121.6562",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 11.0,
      spacing: -0.01, scale: 1.25, width: 92.6,
      text: "Type 3.14159 \"T\" –",
      places: "0.0 5.775 11.275 17.9375 24.025 26.775 32.9625 35.8 41.975 48.1625 54.35 60.525 " &
        "66.7125 69.4625 74.0625 80.0625 84.4375 87.1875",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 10.5,
      spacing: 0.0, scale: 1.5, width: 109.3125,
      text: "jumps – ° «ja» 3.14159",
      places: "0.0 2.7083 9.1979 19.0104 25.4688 30.5 33.2292 38.4792 41.2083 45.6979 48.4271 " &
        "53.7708 56.4896 62.375 67.7188 70.4479 76.4583 79.2708 85.2708 91.2812 97.2917 " &
        "103.2917",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 19.0,
      spacing: -0.01, scale: 2.0, width: 140.8516,
      text: "over over Type °",
      places: "0.0 10.9219 20.3828 30.9062 38.5625 43.3125 54.2422 63.7031 74.2266 81.8828 " &
        "86.6328 96.6328 106.1328 117.625 128.1484 132.8984",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 12.0,
      spacing: 0.0, scale: 3.0, width: 140.6667,
      text: "AVATAR Straße over [0..9]",
      places: "0.0 7.1875 13.9062 20.7344 26.5677 34.2344 41.6979 44.8177 51.4062 55.7396 " &
        "60.4531 67.1875 74.7552 81.526 84.6458 91.6667 97.7604 104.5312 109.4844 112.6042 " &
        "116.5521 123.4167 126.6354 129.849 136.7135",
    ),
    Placed(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 13.0,
      spacing: -0.01, scale: 1.0, width: 88.2969,
      text: "«ja» ½ fi quick",
      places: "0.0 7.3438 10.9375 18.4531 25.7969 29.0469 39.7656 43.0156 47.7188 51.3125 " &
        "54.5625 62.5781 70.7969 74.3906 80.7812",
    ),
    Placed(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 15.0,
      spacing: -0.01, scale: 1.25, width: 128.1375,
      text: "c-d -42 jumps 'f' ½",
      places: "0.0 7.3625 12.0375 21.275 25.025 29.7125 38.1375 46.5625 50.3125 54.475 63.95 " &
        "78.2625 87.5 94.7 98.45 102.0625 108.3875 112.0 115.75",
    ),
    Placed(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 9.0,
      spacing: 0.08, scale: 1.5, width: 61.3125,
      text: "ÅÄÖ AVATAR",
      places: "0.0 6.75 13.3333 21.1667 24.2188 30.625 36.6562 42.7917 48.0104 54.7708",
    ),
    Placed(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 12.5,
      spacing: 0.0, scale: 2.0, width: 67.5312,
      text: "dogs → ⇒ fl",
      places: "0.0 7.8203 15.5 23.3203 29.4453 32.6953 42.625 45.875 56.0469 59.2969 63.4062",
    ),
    Placed(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 14.0,
      spacing: 0.0, scale: 3.0, width: 146.7083,
      text: "Το fluffy dogs AVATAR",
      places: "0.0 7.0 15.5938 19.2344 23.8385 28.4479 37.4323 42.625 47.8229 55.4792 59.1198 " &
        "67.8854 76.4792 85.2448 92.1042 95.7448 104.5781 112.8542 121.2656 128.2656 " &
        "137.6615",
    ),
    Placed(
      faces: @[Face.Serif], size: 24.0,
      spacing: 0.0, scale: 1.0, width: 183.4375,
      text: "AVATAR 3.14159",
      places: "0.0 14.9844 29.2656 44.75 58.0312 74.9375 90.6875 96.9219 110.3438 116.3438 " &
        "129.7656 143.1719 156.5938 170.0",
    ),
    Placed(
      faces: @[Face.Serif], size: 12.0,
      spacing: -0.01, scale: 1.25, width: 95.5625,
      text: "dogs «ja» r. Ъ Тут",
      places: "0.0 7.2375 14.05 20.3875 25.675 28.675 34.725 38.2 44.8375 50.8875 53.8875 " &
        "57.8625 60.7375 63.7375 72.2375 75.2375 82.5875 89.3125",
    ),
    Placed(
      faces: @[Face.Serif], size: 10.5,
      spacing: 0.02, scale: 1.5, width: 162.1979,
      text: "“quoted” «ja» it’s Wave affine r.",
      places: "0.0 4.9271 11.5833 18.4688 24.7292 28.6354 34.4688 41.125 46.0625 49.0 54.6042 " &
        "57.9688 64.0833 69.6979 72.6354 76.2083 80.1042 82.4167 87.3646 90.3021 100.7708 " &
        "106.8958 113.1875 119.0104 121.9479 128.0729 132.1562 136.2396 139.8125 146.7917 " &
        "152.625 155.5625 159.3542",
    ),
    Placed(
      faces: @[Face.Serif], size: 15.0,
      spacing: 0.0, scale: 2.0, width: 82.5156,
      text: "brown Vè fl",
      places: "0.0 9.2031 16.2734 24.9297 37.8594 47.5312 51.4297 60.6562 68.6797 72.5781 " &
        "77.5469",
    ),
    Placed(
      faces: @[Face.Serif], size: 11.0,
      spacing: 0.08, scale: 3.0, width: 48.5781,
      text: "Ty, Ty, –",
      places: "0.0 7.6198 13.724 17.3542 21.0938 28.7188 34.8229 38.4531 42.1927",
    ),
    Placed(
      faces: @[Face.Italic], size: 11.0,
      spacing: -0.01, scale: 1.0, width: 161.7656,
      text: "over (a+b)² a_b Привет V. LAZY",
      places: "0.0 6.2031 12.0 17.3125 22.3594 25.1094 28.7969 35.0625 41.0938 47.1719 50.8594 " &
        "55.1562 57.9062 64.1719 69.1094 75.1719 77.9219 86.4688 92.6406 99.0469 104.7656 " &
        "110.0781 119.8125 122.5625 128.6719 131.3125 134.0625 140.7969 148.4531 155.0",
    ),
    Placed(
      faces: @[Face.Italic], size: 13.0,
      spacing: 0.0, scale: 1.25, width: 184.7375,
      text: "Łódź /path/to/file.nim fox fluffy",
      places: "0.0 8.0875 15.55 23.0875 29.725 33.1 36.85 44.35 51.875 56.6625 64.45 68.1875 " &
        "72.975 80.4375 84.175 88.0375 91.9 95.85 102.2625 105.5125 113.3 117.25 128.9 " &
        "132.275 136.4125 143.875 150.975 154.35 158.2125 162.0625 169.85 173.85 177.8625",
    ),
    Placed(
      faces: @[Face.Italic], size: 11.0,
      spacing: 0.0, scale: 1.5, width: 117.5938,
      text: "over Straße Wave dogs",
      places: "0.0 6.3125 12.2292 17.6458 22.8021 25.6562 31.6458 35.6875 40.6146 46.9896 " &
        "53.8854 59.3021 62.1667 73.1146 79.4792 85.3958 90.8229 93.6771 100.0521 106.3646 " &
        "112.4792",
    ),
    Placed(
      faces: @[Face.Italic], size: 16.0,
      spacing: 0.0, scale: 2.0, width: 156.1953,
      text: "To. r. fluffy \"T\" brown",
      places: "0.0 9.3203 18.5078 22.5078 26.6719 31.4375 35.4375 39.5938 44.3438 49.0859 " &
        "58.6719 63.5938 68.5234 76.9688 81.1328 87.6641 97.4688 104.0 108.1562 117.1484 " &
        "124.3125 133.5 146.6016",
    ),
    Placed(
      faces: @[Face.Italic], size: 24.0,
      spacing: 0.0, scale: 3.0, width: 204.4844,
      text: "Vè Œuvre ÅÄÖ the",
      places: "0.0 14.7552 26.5885 32.8281 55.9167 70.2917 83.2031 93.9583 105.7917 112.0312 " &
        "128.9479 145.3906 163.1979 169.4375 178.2708 192.6458",
    ),
    Placed(
      faces: @[Face.Mono, Face.Math], size: 24.0,
      spacing: -0.01, scale: 1.0, width: 339.8438,
      text: "{x} — … AVATAR 'f' naïve",
      places: "0.0 14.1562 28.3125 42.4688 56.625 70.7969 84.9531 99.1094 113.2656 127.4375 " &
        "141.5938 155.75 169.9062 184.0781 198.2344 212.3906 226.5469 240.7188 254.875 " &
        "269.0312 283.1875 297.3594 311.5156 325.6719",
    ),
    Placed(
      faces: @[Face.Mono, Face.Math], size: 10.0,
      spacing: -0.01, scale: 1.25, width: 171.1125,
      text: "— offices café Wave Œuvre -42",
      places: "0.0 5.9 11.8 17.7 23.6 29.5 35.4 41.3 47.2 53.1 59.0 64.9 70.8 76.7 82.6 88.5 " &
        "94.4 100.3 106.2 112.1 118.0 123.9 129.8 135.7 141.6 147.5 153.4 159.3 165.2",
    ),
    Placed(
      faces: @[Face.Mono, Face.Math], size: 15.0,
      spacing: 0.08, scale: 1.5, width: 234.6042,
      text: "offices Vè fi p ∧ q → ⇒",
      places: "0.0 10.1979 20.3958 30.5938 40.7917 51.0 61.1979 71.3958 81.5938 91.7917 102.0 " &
        "112.1979 122.3958 132.5938 142.7917 153.0 163.1979 173.3958 183.5938 193.7917 " &
        "204.0 214.1979 224.3958",
    ),
    Placed(
      faces: @[Face.Mono, Face.Math], size: 12.0,
      spacing: 0.08, scale: 2.0, width: 73.4453,
      text: "fluffy fi",
      places: "0.0 8.1562 16.3125 24.4766 32.6328 40.7969 48.9531 57.1172 65.2734",
    ),
    Placed(
      faces: @[Face.Mono, Face.Math], size: 17.3,
      spacing: 0.0, scale: 3.0, width: 145.2969,
      text: "ffi V. offices",
      places: "0.0 10.375 20.7552 31.1302 41.5104 51.8854 62.2656 72.6458 83.0208 93.401 103.776 " &
        "114.1562 124.5365 134.9115",
    ),
    Placed(
      faces: @[Face.Bold], size: 9.5,
      spacing: 0.0, scale: 1.0, width: 48.625,
      text: "\"T\" αβγ Vè",
      places: "0.0 4.6719 10.1719 14.6562 17.125 23.3594 29.1875 34.5312 37.0 42.9844",
    ),
    Placed(
      faces: @[Face.Bold], size: 9.5,
      spacing: 0.0, scale: 1.25, width: 44.6,
      text: "{x} jumps",
      places: "0.0 3.7375 9.2125 12.95 15.425 18.3125 24.55 33.8625 39.875",
    ),
    Placed(
      faces: @[Face.Bold], size: 12.0,
      spacing: 0.0, scale: 1.5, width: 153.1771,
      text: "jumps brown «ja» ½ LAZY",
      places: "0.0 3.6562 11.5417 23.3229 30.9167 36.8854 40.0 47.5938 52.8021 59.9896 70.2708 " &
        "78.1458 81.2708 88.6458 92.3125 99.5625 106.9375 110.0625 120.5417 123.6667 " &
        "130.4479 138.7292 145.6771",
    ),
    Placed(
      faces: @[Face.Bold], size: 13.0,
      spacing: 0.02, scale: 2.0, width: 195.2656,
      text: "[0..9] /path/to/file.nim — åäö",
      places: "0.0 4.5625 12.2578 16.2188 20.1875 27.8828 32.4453 36.0859 41.7109 50.2031 " &
        "58.3125 64.2188 73.0156 78.6484 84.5469 92.8516 98.4844 103.7734 108.0 112.2266 " &
        "120.1719 124.1328 132.9375 137.1562 150.1875 153.8281 167.0859 170.7266 178.8359 " &
        "186.9453",
    ),
    Placed(
      faces: @[Face.Bold], size: 11.0,
      spacing: 0.02, scale: 3.0, width: 121.2656,
      text: "P, fi Œuvre 3.14159 Tô",
      places: "0.0 5.6979 9.0521 12.1302 16.6094 20.1823 23.2604 34.1875 41.6302 48.1094 53.1042 " &
        "59.8281 62.9062 69.4167 72.7708 79.2865 85.7969 92.3073 98.8229 105.3333 108.4115 " &
        "114.2344",
    ),
    Placed(
      faces: @[Face.Italic], size: 17.3,
      spacing: 0.0, scale: 1.5, width: 220.1979,
      text: "<Y,«\"<@ŒßY'р V+ŒУĳ+д»V",
      places: "0.0 9.6562 19.0833 23.4062 32.2917 39.3542 49.0208 64.9375 81.5729 91.5521 " &
        "102.3646 106.1667 116.0208 120.5208 132.1875 141.8542 158.4896 169.7292 180.0208 " &
        "189.6875 199.625 208.5104",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 9.0,
      spacing: 0.0, scale: 2.0, width: 64.6719,
      text: "!V“öio@ţ;eo€«½",
      places: "0.0 2.4141 7.8203 10.5078 15.9531 18.2734 23.7188 31.8125 35.0625 37.4688 42.5469 " &
        "47.9922 53.1406 57.7188",
    ),
    Placed(
      faces: @[Face.Italic], size: 12.5,
      spacing: 0.0, scale: 1.0, width: 151.0312,
      text: "t@1е²р&“1—}ét;Т—Υ ];_½",
      places: "0.0 4.5938 16.1094 23.0938 29.25 34.25 41.375 50.6562 56.2812 63.2656 75.7656 " &
        "81.125 87.2812 91.875 95.4531 102.75 115.25 123.0625 126.3125 130.8125 134.375 " &
        "140.125",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 24.0,
      spacing: 0.0, scale: 2.0, width: 287.4062,
      text: "V'∧Ä€/&éo[Yž3eA; l$“∨ś^²",
      places: "0.0 14.3984 19.7969 36.9297 52.2656 66.0 74.9219 92.4922 106.0312 120.5469 " &
        "128.4453 141.5469 152.8281 166.5547 180.0938 195.4297 201.8594 208.1016 214.2891 " &
        "228.0234 236.6328 253.7734 265.2656 279.0",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 10.5,
      spacing: 0.0, scale: 1.5, width: 51.4167,
      text: "ß1->ÝöÅ:½",
      places: "0.0 6.625 12.625 16.0104 22.0104 27.4271 33.7812 40.4896 43.3021",
    ),
    Placed(
      faces: @[Face.Bold], size: 12.5,
      spacing: 0.0, scale: 1.0, width: 98.3281,
      text: "A{;½$+'Т@a2~ñ[",
      places: "0.0 8.625 13.5469 17.1094 28.0312 35.1875 42.3281 45.6562 52.8906 64.1094 71.6562 " &
        "78.8125 85.9531 94.1719",
    ),
    Placed(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 11.0,
      spacing: 0.02, scale: 1.0, width: 50.8438,
      text: "Œ”<2ž€(~",
      places: "0.0 10.7344 15.4844 22.0 28.5156 34.0312 40.5312 44.3281",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 12.0,
      spacing: 0.0, scale: 3.0, width: 33.1354,
      text: "Å1“ţ1ł",
      places: "0.0 7.6667 14.5312 18.8385 23.1719 30.0312",
    ),
    Placed(
      faces: @[Face.Mono, Face.Math], size: 11.0,
      spacing: 0.02, scale: 3.0, width: 34.1042,
      text: "ä_[$Å",
      places: "0.0 6.8177 13.6354 20.4583 27.276",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 12.0,
      spacing: 0.0, scale: 1.0, width: 140.25,
      text: "éÄælW?f/?~ž.è&'œ[ĳæl€$",
      places: "0.0 6.7656 14.4219 24.7969 27.8906 39.2969 44.5 48.625 53.0938 58.2969 65.1719 " &
        "70.8125 74.0156 80.7812 89.5781 91.5469 102.9062 106.8594 113.0469 123.4062 " &
        "126.5156 133.375",
    ),
    Placed(
      faces: @[Face.Mono, Face.Math], size: 9.0,
      spacing: 0.0, scale: 1.0, width: 54.0156,
      text: "Aež+ßy]łł2",
      places: "0.0 5.3906 10.7969 16.1875 21.5938 27.0 32.3906 37.7969 43.1875 48.5938",
    ),
    Placed(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 13.0,
      spacing: 0.0, scale: 3.0, width: 49.5052,
      text: "»_×>'ñ”«",
      places: "0.0 6.6146 12.3854 19.8229 27.2604 30.1823 38.2188 42.8854",
    ),
    Placed(
      faces: @[Face.Italic], size: 9.0,
      spacing: 0.0, scale: 1.0, width: 106.2188,
      text: "«*t%Å=Ö’!y–Ä -W@Äaç'V",
      places: "0.0 4.625 9.125 12.4375 20.5 26.8438 31.875 38.5469 40.7969 43.7969 48.5469 " &
        "53.0469 59.3906 61.7344 64.5156 73.9219 82.2188 88.5625 93.7656 98.1562 100.1406",
    ),
    Placed(
      faces: @[Face.Bold], size: 13.0,
      spacing: 0.0, scale: 1.5, width: 155.9375,
      text: "2Ä{3²2ł_½ñьç’ ?а:-<$1WY",
      places: "0.0 7.4271 16.3958 21.5208 28.9583 33.8854 41.3229 45.2917 50.625 61.9896 70.5312 " &
        "78.2188 84.8958 87.7188 91.0938 97.3021 105.0521 108.75 112.9375 120.375 127.8125 " &
        "135.25 147.8229",
    ),
    Placed(
      faces: @[Face.Bold], size: 12.0,
      spacing: 0.0, scale: 1.0, width: 102.3281,
      text: "'=?tT;)+|–y- &e|ła",
      places: "0.0 3.1875 10.0469 15.7656 20.9844 27.9219 31.3438 35.4219 42.2812 48.8906 " &
        "54.8906 61.7188 65.5781 68.7031 77.7031 84.7969 91.4062 95.0625",
    ),
  ]  ## List texts in one line.
  TEXTS_BROKEN* = @[
    Broken(
      faces: @[Face.Italic], size: 13.0,
      spacing: 0.0, scale: 2.0, width: 200.0, should_cut: true,
      text: "“quoted Supercalifragilistic jumps — well-known end.",
      lines: "“quoted Supercalifragilistic|jumps — well-known end.",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 13.0,
      spacing: 0.02, scale: 1.25, width: 120.0, should_cut: true,
      text: "3.14159 dogs /path/to/file.nim i.e. — semi-automatic dogs words” café 10% over brown" &
        " — words” AVATAR",
      lines: "3.14159 dogs|/path/to/file.|nim i.e. —|semi-automatic|dogs words”|café 10% over|bro" &
        "wn — words”|AVATAR",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 13.0,
      spacing: 0.0, scale: 1.5, width: 80.0, should_cut: false,
      text: "3.14159 {x} i.e. end. “quoted A ok; 10% yes! A the Supercalifragilistic long_identif" &
        "ier_name_here (a+b)² –",
      lines: "3.14159|{x} i.e.|end.|“quoted A|ok; 10%|yes! A the|Supercalifragilistic|long_identi" &
        "fier_name_here|(a+b)² –",
    ),
    Broken(
      faces: @[Face.Serif], size: 12.0,
      spacing: 0.0, scale: 1.5, width: 40.0, should_cut: false,
      text: "no: semi-automatic lazy 50° end. i.e. To 50° over {x} café a|b 3.14159 lazy To end. " &
        "well-known {x} 10% fluffy “quoted",
      lines: "no:|semi-|automatic|lazy|50°|end.|i.e. To|50°|over|{x}|café|a¦b|3.14159|lazy|To|end" &
        ".|well-|known|{x}|10%|fluffy|“quoted",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 16.0,
      spacing: 0.0, scale: 1.0, width: 280.0, should_cut: false,
      text: "$5 no: /path/to/file.nim x=1.5e-3 no: naïve well-known",
      lines: "$5 no: /path/to/file.nim|x=1.5e-3 no: naïve well-known",
    ),
    Broken(
      faces: @[Face.Serif], size: 10.0,
      spacing: 0.02, scale: 1.25, width: 280.0, should_cut: true,
      text: "long_identifier_name_here the words” e.g. [0..9] “quoted",
      lines: "long_identifier_name_here the words” e.g. [0..9] “quoted",
    ),
    Broken(
      faces: @[Face.Italic], size: 14.0,
      spacing: 0.0, scale: 2.0, width: 80.0, should_cut: false,
      text: "(a+b)² long_identifier_name_here yes! lazy 10% To 10% lazy end. quick",
      lines: "(a+b)²|long_identifier_name_here|yes! lazy|10% To 10%|lazy end.|quick",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 12.0,
      spacing: 0.0, scale: 1.0, width: 338.0, should_cut: false,
      text: "Supercalifragilistic fluffy and/or well-known and/or brown brown {x} 10% 50° what? a" &
        "|b affine café –",
      lines: "Supercalifragilistic fluffy and/or well-known|and/or brown brown {x} 10% 50° what? " &
        "a¦b|affine café –",
    ),
    Broken(
      faces: @[Face.Serif], size: 14.0,
      spacing: 0.0, scale: 1.5, width: 80.0, should_cut: false,
      text: "3.14159 what? {x} quick A 10% fox 10%",
      lines: "3.14159|what? {x}|quick A|10% fox|10%",
    ),
    Broken(
      faces: @[Face.Serif], size: 13.0,
      spacing: 0.0, scale: 1.25, width: 280.0, should_cut: true,
      text: "quick lazy To well-known To it’s the – -42 3.14159 e.g. dogs semi-automatic $5",
      lines: "quick lazy To well-known To it’s the – -42|3.14159 e.g. dogs semi-automatic $5",
    ),
    Broken(
      faces: @[Face.Italic], size: 12.0,
      spacing: 0.0, scale: 1.0, width: 338.0, should_cut: true,
      text: "lazy 3.14159 /path/to/file.nim i.e. A",
      lines: "lazy 3.14159 /path/to/file.nim i.e. A",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 10.0,
      spacing: 0.0, scale: 1.25, width: 40.0, should_cut: true,
      text: "e.g. 10% AVATAR café and/or ok;",
      lines: "e.g.|10%|AVATAR|café|and/or|ok;",
    ),
    Broken(
      faces: @[Face.Serif], size: 11.0,
      spacing: 0.0, scale: 1.25, width: 40.0, should_cut: true,
      text: "fox café /path/to/file.nim A -42",
      lines: "fox|café|/path/t|o/file.ni|m A -42",
    ),
    Broken(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 10.0,
      spacing: 0.0, scale: 2.0, width: 200.0, should_cut: true,
      text: "semi-automatic e.g. naïve $5 To no: end. no: jumps ok; x=1.5e-3",
      lines: "semi-automatic e.g. naïve $5 To no: end.|no: jumps ok; x=1.5e-3",
    ),
    Broken(
      faces: @[Face.Italic], size: 12.5,
      spacing: 0.02, scale: 2.0, width: 120.0, should_cut: true,
      text: "it’s fluffy a|b fluffy café fluffy a|b {x} 3.14159 50° the i.e. café 10% e.g. affine" &
        " long_identifier_name_here",
      lines: "it’s fluffy a¦b fluffy|café fluffy a¦b {x}|3.14159 50° the i.e.|café 10% e.g. affin" &
        "e|long_identifier_na|me_here",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 14.0,
      spacing: 0.02, scale: 2.0, width: 200.0, should_cut: true,
      text: "3.14159 — dogs – – “quoted 10% i.e. i.e. ok; $5 -42",
      lines: "3.14159 — dogs – –|“quoted 10% i.e. i.e.|ok; $5 -42",
    ),
    Broken(
      faces: @[Face.Strong, Face.Math], size: 16.0,
      spacing: 0.02, scale: 1.0, width: 80.0, should_cut: true,
      text: "quick jumps jumps {x} words” {x} 50° “quoted naïve naïve no: To ok; affine e.g. it’s",
      lines: "quick|jumps|jumps {x}|words”|{x} 50°|“quoted|naïve|naïve no:|To ok;|affine|e.g. it’" &
        "s",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 11.0,
      spacing: 0.02, scale: 1.0, width: 40.0, should_cut: false,
      text: "the long_identifier_name_here end. jumps no: $5 a|b a|b semi-automatic a|b lazy 3.14" &
        "159 x=1.5e-3",
      lines: "the|long_identifier_name_here|end.|jumps|no:|$5|a¦b|a¦b|semi-|automatic|a¦b|lazy|3." &
        "14159|x=1.5e-|3",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 13.0,
      spacing: 0.02, scale: 2.0, width: 338.0, should_cut: true,
      text: "café — café naïve end. end. semi-automatic $5 yes! end. fluffy it’s over 50° AVATAR " &
        "over",
      lines: "café — café naïve end. end. semi-|automatic $5 yes! end. fluffy it’s over|50° AVATA" &
        "R over",
    ),
    Broken(
      faces: @[Face.Strong, Face.Math], size: 12.0,
      spacing: 0.0, scale: 1.5, width: 120.0, should_cut: false,
      text: "50° end. lazy brown — [0..9] 10% -42 A no: ok; ok; Supercalifragilistic [0..9]",
      lines: "50° end. lazy brown|— [0..9] 10% -42 A|no: ok; ok;|Supercalifragilistic|[0..9]",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 14.0,
      spacing: 0.0, scale: 2.0, width: 400.0, should_cut: false,
      text: "it’s quick 50° yes! – Supercalifragilistic jumps {x} /path/to/file.nim jumps fluffy " &
        "and/or naïve",
      lines: "it’s quick 50° yes! – Supercalifragilistic|jumps {x} /path/to/file.nim jumps fluffy" &
        " and/or|naïve",
    ),
    Broken(
      faces: @[Face.Serif], size: 14.0,
      spacing: 0.02, scale: 1.5, width: 80.0, should_cut: true,
      text: "quick — To fluffy well-known it’s",
      lines: "quick — To|fluffy well-|known it’s",
    ),
    Broken(
      faces: @[Face.Serif], size: 12.5,
      spacing: 0.0, scale: 1.25, width: 120.0, should_cut: false,
      text: "jumps 3.14159 long_identifier_name_here quick To A {x} affine fox 10%",
      lines: "jumps 3.14159|long_identifier_name_here|quick To A {x}|affine fox 10%",
    ),
    Broken(
      faces: @[Face.Mono, Face.Math], size: 12.5,
      spacing: 0.02, scale: 1.25, width: 40.0, should_cut: true,
      text: "/path/to/file.nim words” brown A long_identifier_name_here 50° 10% x=1.5e-3 well-kno" &
        "wn",
      lines: "/path|/to/f|ile.n|im|words|”|brown|A|long_|ident|ifier|_name|_here|50°|10%|x=1.5|e-" &
        "3|well-|known",
    ),
  ]  ## List texts in boxes; bar within text is written `¦` among its lines.
  LINES_STOOD* = @[
    Stood(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 14.0,
      line: 2.0, scale: 1.0, text: "x",
      height: 28.0, baseline: 18.0,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 17.3,
      line: 1.0, scale: 3.0, text: "Agj ∧𝐩",
      height: 17.3021, baseline: 14.3333,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 16.0,
      line: 1.2, scale: 1.5, text: "x ∧𝐩",
      height: 19.1979, baseline: 14.6667,
    ),
    Stood(
      faces: @[Face.Serif], size: 19.0,
      line: 2.0, scale: 1.5, text: "Agj",
      height: 38.0, baseline: 25.3333,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 17.3,
      line: 2.0, scale: 1.25, text: "Hp ∧𝐩",
      height: 34.6, baseline: 22.4,
    ),
    Stood(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 24.0,
      line: 1.45, scale: 1.25, text: "Agj",
      height: 34.8, baseline: 26.4,
    ),
    Stood(
      faces: @[Face.Bold], size: 11.5,
      line: 1.4, scale: 1.5, text: "Hp",
      height: 16.0938, baseline: 11.3333,
    ),
    Stood(
      faces: @[Face.Bold], size: 33.3,
      line: 1.5, scale: 1.5, text: "x",
      height: 49.9479, baseline: 37.3333,
    ),
    Stood(
      faces: @[Face.Serif], size: 13.0,
      line: 1.4, scale: 1.5, text: "Agj",
      height: 18.1979, baseline: 14.0,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 10.0,
      line: 1.5, scale: 1.25, text: "Agj",
      height: 15.0, baseline: 10.4,
    ),
    Stood(
      faces: @[Face.Bold], size: 9.5,
      line: 2.0, scale: 1.5, text: "Hp",
      height: 19.0, baseline: 12.0,
    ),
    Stood(
      faces: @[Face.Mono, Face.Symbols], size: 11.0,
      line: 1.5, scale: 1.5, text: "x",
      height: 16.5, baseline: 11.3333,
    ),
    Stood(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 9.0,
      line: 1.35, scale: 1.25, text: "Hp ∧𝐩 ✕▶",
      height: 12.15, baseline: 8.8,
    ),
    Stood(
      faces: @[Face.Bold], size: 14.0,
      line: 0.0, scale: 1.0, text: "Agj",
      height: 19.0, baseline: 14.0,
    ),
    Stood(
      faces: @[Face.Serif], size: 9.0,
      line: 1.5, scale: 3.0, text: "x",
      height: 13.5, baseline: 10.0,
    ),
    Stood(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 11.0,
      line: 1.45, scale: 1.0, text: "Hp",
      height: 15.9375, baseline: 11.0,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 9.0,
      line: 2.0, scale: 1.0, text: "Hp",
      height: 18.0, baseline: 12.0,
    ),
    Stood(
      faces: @[Face.Serif], size: 16.0,
      line: 1.5, scale: 2.0, text: "Hp",
      height: 24.0, baseline: 17.5,
    ),
    Stood(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 9.0,
      line: 0.0, scale: 2.0, text: "x",
      height: 12.0, baseline: 9.0,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 10.5,
      line: 1.45, scale: 1.5, text: "Hp",
      height: 15.2188, baseline: 10.0,
    ),
    Stood(
      faces: @[Face.Serif], size: 11.5,
      line: 1.4, scale: 1.0, text: "x",
      height: 16.0938, baseline: 11.0,
    ),
    Stood(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 16.0,
      line: 2.0, scale: 1.5, text: "Agj ✕▶",
      height: 32.0, baseline: 21.3333,
    ),
    Stood(
      faces: @[Face.Serif], size: 15.0,
      line: 1.4, scale: 1.0, text: "x",
      height: 21.0, baseline: 15.0,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 17.3,
      line: 2.0, scale: 2.0, text: "x ∧𝐩",
      height: 34.5938, baseline: 23.0,
    ),
    Stood(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 9.0,
      line: 2.0, scale: 2.0, text: "Hp",
      height: 18.0, baseline: 12.0,
    ),
    Stood(
      faces: @[Face.Mono, Face.Symbols], size: 9.5,
      line: 0.0, scale: 3.0, text: "x",
      height: 10.6667, baseline: 8.6667,
    ),
    Stood(
      faces: @[Face.Mono, Face.Symbols], size: 13.0,
      line: 0.0, scale: 1.5, text: "Agj",
      height: 14.6667, baseline: 12.0,
    ),
    Stood(
      faces: @[Face.Serif], size: 10.0,
      line: 0.0, scale: 1.25, text: "Agj",
      height: 13.6, baseline: 10.4,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 17.3,
      line: 1.45, scale: 2.0, text: "Hp",
      height: 25.0781, baseline: 18.5,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 17.0,
      line: 1.4, scale: 2.0, text: "x",
      height: 23.7969, baseline: 17.5,
    ),
    Stood(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 11.0,
      line: 1.0, scale: 1.25, text: "Hp",
      height: 11.0, baseline: 8.8,
    ),
    Stood(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 9.0,
      line: 1.6, scale: 2.0, text: "Hp",
      height: 14.3984, baseline: 10.0,
    ),
    Stood(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 9.0,
      line: 1.45, scale: 2.0, text: "Agj",
      height: 13.0469, baseline: 9.5,
    ),
    Stood(
      faces: @[Face.Mono, Face.Symbols], size: 17.3,
      line: 1.4, scale: 1.0, text: "Hp",
      height: 24.2031, baseline: 17.0,
    ),
    Stood(
      faces: @[Face.Strong, Face.Math, Face.Symbols], size: 17.0,
      line: 1.0, scale: 1.0, text: "x ✕▶",
      height: 17.0, baseline: 15.0,
    ),
    Stood(
      faces: @[Face.Serif], size: 16.0,
      line: 1.2, scale: 2.0, text: "Agj",
      height: 19.1953, baseline: 15.0,
    ),
    Stood(
      faces: @[Face.Bold], size: 12.5,
      line: 0.0, scale: 1.0, text: "x",
      height: 17.0, baseline: 13.0,
    ),
    Stood(
      faces: @[Face.Sans, Face.Math, Face.Symbols], size: 11.5,
      line: 0.0, scale: 2.0, text: "Agj ∧𝐩",
      height: 17.5, baseline: 12.5,
    ),
    Stood(
      faces: @[Face.Mono, Face.Symbols], size: 19.0,
      line: 1.2, scale: 1.25, text: "Agj ✕▶",
      height: 22.8, baseline: 17.6,
    ),
    Stood(
      faces: @[Face.Mono, Face.Math], size: 11.0,
      line: 1.4, scale: 3.0, text: "Hp ∧𝐩",
      height: 15.3958, baseline: 11.3333,
    ),
  ]  ## List lines of many heights.
#!fix on
