## Keep what list of Chromium 159 on Linux left after each act of person, 2027-01-01.
##   Page holds one `<select>` alone, which `test_lists.nim` lays out alike: field at 20, 30, which
##       is 200 wide and 24 high, and each entry 24 high.
##   Browser stood in real window, and pointer and keys came by `xdotool`, since its open list is
##       window of system that no hand of page reaches.
##   Each run gives names, which ones are grey, chosen one, and acts. Each act gives after `>` which
##       entry was chosen then, and whether list stood open.
##     `hover`, `press` and `drag` name entry by its rank among those that show. `other` is press
##         there by right button. `drag` with one number begins on field.
##     `beside` presses beside list, and `away` moves there. `wheel 1` turns away from person.
##     `wait` is time after which next letter begins word of its own.
##   Not covered: right button on shut list, since menu of browser then takes next act.

{.experimental: "strictFuncs".}


#!fix off
const RUNS_LISTS*: seq[(seq[string], string, int, string)] = @[
  (@["ab", "zoo", "ss", "a b"],
    "0001", 2,
    "field > 2 open | key Down > 2 open | key Down > 2 open | key Control+Enter > 2 | " &
      "field > 2 open | type ab > 2 open | type a b > 2 open | hover 1 > 2 open"),
  (@["10", "New York", "ss", "new"],
    "0110", 3,
    "field > 3 open | key Space > 3 open | key Home > 3 open | away > 3 open | press 3 > 3 | " &
      "key Up > 0 | drag 1 > 0 open | key Alt+Up > 0"),
  (@["elm", "blue moon", "new"],
    "100", 1,
    "field > 1 open | hover 1 > 1 open | press 1 > 1 | key Space > 1 open | type ne > 1 open | " &
      "drag 1 0 > 1 open | type b > 1 open | key PageDown > 1 open"),
  (@["ñandu"],
    "0", 0,
    "focus > 0 | key Shift+Down > 0 | key End > 0 | key Home > 0 | drag 0 > 0 | " &
      "key PageUp > 0 | key Alt+Down > 0 open | key Right > 0 open"),
  (@["ss", "ss", "zoo", "ss", "blue moon", "zoo", "Blue", "120", "Blue", "Zebra"],
    "0000011000", 4,
    "focus > 4 | field > 4 open | key Down > 4 open | key Alt+Down > 7 | type b > 8 | " &
      "type bl > 4 | wheel -1 > 4 | key Up > 3"),
  (@["ss", "10", "12"],
    "010", 0,
    "focus > 0 | wheel -1 > 0 | field > 0 open | hover 2 > 0 open | type 10 > 0 open | " &
      "press 2 > 2 | field > 2 open | hover 2 > 2 open"),
  (@["Apricot", "über", "Apricot"],
    "001", 2,
    "field > 2 open | other 0 > 0 | field > 0 open | type b > 0 open | key Alt+Down > 0 | " &
      "type b > 0 | type be > 0 | wheel -1 > 0"),
  (@["no", " ember", "über", "über", "no", "Apricot", "ab", "ñandu", "-5", "10", "a b"],
    "00000000000", 7,
    "focus > 7 | type a > 10 | drag 9 > 9 | type 5 > 9 | key Control+Enter > 9 | type an > 9 | " &
      "field > 9 open | key PageUp > 9 open"),
  (@["Blue", "ñandu", "apple", "apple", "new", "a b", "ñandu", "bean", "Élan", "ab", "10"],
    "00000000000", 1,
    "field > 1 open | beside > 1 | field > 1 open | key Up > 1 open | beside > 0 | " &
      "type a b > 5 | wheel -1 > 5 | drag 0 > 0"),
  (@["10", "blue moon", "Apricot", " ember", "new", "new", "no", "Blue", "elm", "blue moon",
    "Élan", "120"],
    "001111000000", 11,
    "field > 11 open | type ne > 11 open | key Space > 11 open | key Up > 11 open | " &
      "drag 10 0 > 0 | key Alt+Up > 0 open | type n > 0 open | key Alt+Up > 6"),
  (@["new", "ab", "Blue", "Zebra"],
    "0000", 0,
    "focus > 0 | key F4 > 0 open | drag 2 1 > 1 | field > 1 open | key Shift+Down > 1 open | " &
      "hover 3 > 1 open | key Alt+Down > 2 | key Alt+Up > 2 open"),
  (@["-5", "no", "120", "new", "zoo", "Blue", "zoo", "-5", "Élan"],
    "000000100", 4,
    "field > 4 open | key End > 4 open | press 3 > 3 | field > 3 open | " &
      "key Control+Enter > 3 | key F4 > 3 open | hover 1 > 3 open | type la > 3 open"),
  (@["ss", "bean"],
    "00", 0,
    "focus > 0 | type b > 1 | wheel -1 > 1 | type bea > 1 | key Space > 1 | wait > 1 | " &
      "key End > 1 | type ss > 0"),
  (@["120", "cherry", "elm", "new", "120", "blue moon", "ss", "no", "apple", "ss", "12"],
    "00000100000", 1,
    "focus > 1 | wheel -1 > 1 | type ss > 9 | field > 9 open | hover 5 > 9 open | " &
      "type ch > 9 open | other 10 > 10 | key Shift+Down > 10"),
  (@["bean", "bean", "12", "12", "new", "New York", "a b"],
    "0001110", 5,
    "focus > 5 | drag 4 > 5 open | hover 2 > 5 open | type bea > 5 open | hover 6 > 5 open | " &
      "hover 4 > 5 open | type 1 > 5 open | key Up > 5 open"),
  (@["ab", "zoo", "new", "10", "-5", "Élan", "blue moon", "Élan"],
    "00000000", 0,
    "field > 0 open | away > 0 open | key Up > 0 open | drag 0 1 > 1 | key PageDown > 4 | " &
      "key PageUp > 1 | key Alt+Down > 1 open | drag 3 4 > 4"),
  (@["ab", "New York", "zoo", "new", "Blue"],
    "00100", 2,
    "field > 2 open | type n > 2 open | hover 3 > 2 open | key Up > 2 open | " &
      "hover 0 > 2 open | away > 2 open | type zoo > 2 open | press 2 > 2 open"),
  (@["elm", "a b", "bean", "apple", " ember"],
    "01010", 0,
    "focus > 0 | type app > 0 | key Space > 0 | key Down > 2 | wheel -1 > 2 | key Home > 0 | " &
      "type ap > 0 | drag 3 > 0 open"),
  (@["no", "zoo", "120", "apple", "Élan", "12", "a b", "bean", "10"],
    "000000000", 6,
    "field > 6 open | press 5 > 5 | key Space > 5 open | key Shift+Tab > 5 | " &
      "key Shift+Enter > 5 open | key Down > 5 open | key Down > 5 open | key Alt+Up > 7"),
  (@["ss", "10", " ember"],
    "100", 1,
    "focus > 1 | key PageUp > 1 | key Escape > 1 | key F4 > 1 open | drag 1 2 > 2 | " &
      "key Space > 2 open | field > 2 | drag 2 > 2"),
  (@["apple", "Apricot", "ab", "ñandu"],
    "0001", 1,
    "field > 1 open | key PageDown > 1 open | wait > 1 open | key Escape > 2 | " &
      "key Shift+Down > 2 | type a > 0 | type an > 1 | field > 1 open"),
  (@["Apricot", "zoo", "120", "no", "120", "Apricot", "elm", "ñandu", "ss"],
    "000001110", 4,
    "field > 4 open | type e > 4 open | key Shift+Enter > 4 | wheel -1 > 4 | key End > 8 | " &
      "wait > 8 | key Down > 8 | field > 8 open"),
  (@["new"],
    "0", 0,
    "field > 0 open | type new > 0 open | wait > 0 open | wait > 0 open | " &
      "key PageUp > 0 open | type new > 0 open | key Escape > 0 | key PageDown > 0"),
  (@["blue moon", "10", "ss", "blue moon", "blue moon", "Blue", "Élan", "cherry", "Blue", "new",
    "zoo", "no"],
    "000010000000", 9,
    "focus > 9 | field > 9 open | key Alt+Up > 9 | key Left > 8 | drag 9 > 9 | " &
      "key Shift+Down > 9 | key Down > 10 | key Down > 11"),
  (@["Blue", "über", "10", "Blue", "120", "blue moon", "Blue", "no"],
    "00011000", 3,
    "focus > 3 | field > 3 open | key Space > 3 open | hover 0 > 3 open | key Up > 3 open | " &
      "key Home > 3 open | wait > 3 open | key Shift+Tab > 0"),
  (@["Apricot", "Zebra", "zoo", "Zebra", "über", "ñandu", "blue moon"],
    "0000100", -1,
    "focus > -1 | field > -1 open | key Shift+Enter > -1 | key Shift+Down > -1 | " &
      "type blu > 6 | wheel -1 > 6 | type z > 6 | wheel -1 > 6"),
  (@["10", " ember", "no", "ss", "a b", "a b", "über", "ss", "12", "12", "bean", "120"],
    "011010000010", 8,
    "field > 8 open | key Down > 8 open | key Down > 8 open | away > 8 open | press 6 > 6 | " &
      "wheel -1 > 6 | wheel -1 > 6 | key Alt+Up > 6 open"),
  (@["Élan", " ember", "Zebra"],
    "000", 2,
    "focus > 2 | field > 2 open | type z > 2 open | press 0 > 0 | key Shift+Space > 0 open | " &
      "key Shift+Enter > 0 | drag 0 > 0 | field > 0 open"),
  (@["ñandu", "elm", "über", "elm", "new", "blue moon", "ñandu", "-5", "a b"],
    "000000001", -1,
    "focus > -1 | field > -1 open | key Escape > -1 | type a > -1 | field > -1 open | " &
      "type elm > -1 open | type ber > -1 open | other 0 > 0"),
  (@["apple", "Apricot", "apple", "Zebra", "Blue", "apple"],
    "000000", -1,
    "focus > -1 | type a > 1 | type z > 1 | field > 1 open | beside > 1 | wheel -1 > 1 | " &
      "key Up > 0 | key End > 5"),
  (@["10", "zoo", "ss"],
    "010", -1,
    "focus > -1 | field > -1 open | key F4 > -1 open | hover 1 > -1 open | beside > -1 | " &
      "type 1 > 0 | type 10 > 0 | key PageDown > 2"),
  (@["Apricot", "elm", "New York", "über", "a b", "12", "cherry", "no", "Blue", "Zebra"],
    "0000011001", 5,
    "field > 5 open | type n > 5 open | key Enter > 7 | type a > 0 | type elm > 0 | " &
      "key Home > 0 | wheel -1 > 0 | key Control+Enter > 0"),
  (@["Apricot"],
    "0", 0,
    "field > 0 open | key Escape > 0 | wheel -1 > 0 | type a > 0 | key Control+Enter > 0 | " &
      "key End > 0 | wait > 0 | field > 0 open"),
  (@["elm", "a b", "apple", "ab"],
    "0010", 0,
    "field > 0 open | type ab > 0 open | key F4 > 0 open | beside > 3 | wheel -1 > 3 | " &
      "field > 3 open | wait > 3 open | type el > 3 open | key Home > 3 open"),
  (@["10", "ñandu", "10", "elm", "a b", "Blue"],
    "000000", 4,
    "field > 4 open | hover 2 > 4 open | hover 3 > 4 open | wait > 4 open | " &
      "type elm > 4 open | beside > 3 | wheel -1 > 3 | key Shift+Down > 3"),
  (@["10", "a b", "ñandu", "120", "Élan", "ñandu", " ember", "Blue"],
    "01000100", 5,
    "field > 5 open | wait > 5 open | hover 0 > 5 open | key Escape > 5 | key F4 > 5 open | " &
      "type 10 > 5 open | type lan > 5 open | type a b > 5 open"),
  (@["elm", "Apricot", "Blue", "ab", " ember", " ember", "bean"],
    "0010000", 2,
    "focus > 2 | type a > 3 | type emb > 3 | field > 3 open | wait > 3 open | " &
      "key Up > 3 open | key Escape > 1 | key Up > 0"),
  (@["elm", "blue moon", "Élan", "apple", "elm", "apple", "no", "zoo", "Zebra", "Zebra", "-5",
    "bean"],
    "000000000010", 8,
    "field > 8 open | other 0 > 0 | wait > 0 | key Control+Enter > 0 | type zo > 7 | " &
      "key Shift+Down > 7 | field > 7 open | beside > 7"),
  (@[" ember", "ñandu"],
    "00", -1,
    "field > -1 open | hover 0 > -1 open | hover 0 > -1 open | type emb > -1 open | " &
      "key Down > -1 open | wait > -1 open | hover 1 > -1 open | type and > -1 open"),
  (@["blue moon", "Élan"],
    "00", 0,
    "field > 0 open | type b > 0 open | wait > 0 open | press 0 > 0 | key Up > 0 | " &
      "type b > 0 | key Space > 0 | key Up > 0"),
  (@["no", "ñandu", "zoo", "12", "Zebra", "elm", "Blue", "zoo"],
    "00000000", 3,
    "focus > 3 | key Alt+Down > 3 open | press 6 > 6 | wheel -1 > 6 | key Up > 5 | " &
      "type b > 6 | wheel -1 > 6 | field > 6 open"),
  (@["ñandu", "ab", " ember", "ñandu", "12", "Apricot", "ss"],
    "0010000", 2,
    "field > 2 open | key Shift+Enter > 2 | wait > 2 | type ab > 1 | type apr > 1 | " &
      "drag 0 > 0 | key Shift+Down > 0 | key Down > 1"),
  (@["zoo", "10", "ss", "120", "elm"],
    "00000", 4,
    "focus > 4 | type 1 > 1 | drag 1 > 1 | wait > 1 | key Escape > 1 | drag 4 > 4 | " &
      "wheel -1 > 4 | key Right > 4"),
  (@["-5", "Apricot", "apple", "über", "no", "New York", "a b", "New York", "zoo", "elm", "Blue",
    "Apricot"],
    "010110000001", 6,
    "focus > 6 | type bl > 10 | wheel -1 > 10 | key Down > 10 | wheel -1 > 10 | " &
      "key Alt+Up > 10 open | wait > 10 open | type 5 > 10 open | key Down > 10 open"),
  (@["ab", "Blue", "12", "-5", "über", "Zebra", " ember", "Zebra", "Apricot", "no", "New York"],
    "00000010000", 7,
    "field > 7 open | other 8 > 8 | field > 8 open | field > 8 | key Alt+Down > 8 open | " &
      "key Down > 8 open | beside > 9 | key Enter > 9 open"),
  (@["New York", "10", "cherry", "new", "New York", "apple", "Zebra", "Zebra", "10", "elm",
    "ñandu", "a b"],
    "000100101000", 10,
    "field > 10 open | wait > 10 open | drag 6 9 > 9 | drag 1 > 1 | field > 1 open | " &
      "other 2 > 2 | wait > 2 | key F4 > 2 open"),
  (@["Élan", "Zebra", "Apricot"],
    "000", 2,
    "focus > 2 | wait > 2 | key End > 2 | field > 2 open | key Down > 2 open | " &
      "key Down > 2 open | key Control+Enter > 2 | key Shift+Space > 2 open"),
  (@["-5", "ss", "über", "zoo", "bean", "12", "120", "ss", "ñandu", "blue moon"],
    "0100000000", 0,
    "field > 0 open | key Tab > 0 | wheel -1 > 0 | type be > 4 | key Shift+Down > 4 | " &
      "type bea > 4 | key Left > 3 | type 12 > 3"),
  (@["ñandu", "ñandu", "cherry", "bean", "über", "120"],
    "001000", 0,
    "focus > 0 | wheel -1 > 0 | key Escape > 0 | type b > 3 | key Shift+Enter > 3 open | " &
      "wait > 3 open | wait > 3 open | key Up > 3 open"),
  (@[" ember", "bean", "New York", "bean", "apple", "a b", "Élan", "über", "ab", "-5"],
    "0100000001", 8,
    "field > 8 open | beside > 8 | field > 8 open | key Left > 8 open | key Enter > 8 | " &
      "key Up > 7 | key Shift+Space > 7 open | hover 6 > 7 open"),
  (@["apple", "Blue", "zoo", "-5"],
    "0000", 2,
    "focus > 2 | drag 1 > 1 | key End > 3 | wheel -1 > 3 | drag 1 > 1 | key Alt+Up > 1 open | " &
      "key F4 > 1 open | type zo > 1 open"),
  (@["Blue", "ñandu", "Apricot", "10", "new", "Apricot"],
    "001000", 0,
    "focus > 0 | type 1 > 3 | key Right > 4 | field > 4 open | away > 4 open | " &
      "key Up > 4 open | away > 4 open | type a > 4 open"),
  (@["Blue", "über", "apple", "a b", "bean", " ember", "new", "Élan", "ñandu", "ab", "ñandu", "-5"],
    "101001010100", 8,
    "focus > 8 | field > 8 open | field > 8 | key Enter > 8 open | away > 8 open | " &
      "key Right > 8 open | type 5 > 8 open | hover 0 > 8 open"),
  (@["bean", " ember", "apple", "blue moon", "Blue", " ember"],
    "101100", 3,
    "focus > 3 | key Up > 1 | field > 1 open | wait > 1 open | away > 1 open | " &
      "type bea > 1 open | key Space > 1 open | type be > 1 open"),
  (@["über", "elm", "new", "Apricot", "no", "12"],
    "001001", 2,
    "focus > 2 | key Escape > 2 | field > 2 open | type el > 2 open | key Down > 2 open | " &
      "away > 2 open | other 1 > 1 | wheel -1 > 1"),
  (@["a b", "Blue"],
    "10", 1,
    "field > 1 open | drag 1 0 > 1 open | key Right > 1 open | type a b > 1 open | " &
      "key Shift+Down > 1 open | away > 1 open | key Left > 1 open | hover 0 > 1 open"),
  (@[" ember", "Élan", "10"],
    "100", 1,
    "field > 1 open | key PageDown > 1 open | key Right > 1 open | key Home > 1 open | " &
      "field > 1 | field > 1 open | key Down > 1 open | key Shift+Down > 1 open"),
  (@["ss", "ab", "Blue", "10", "über", "12", "cherry", "bean", "New York"],
    "000000110", 7,
    "field > 7 open | wait > 7 open | wait > 7 open | other 0 > 0 | type bea > 2 | " &
      "type blu > 2 | key Shift+Down > 2 | key PageUp > 0"),
  (@["zoo", "ss", "bean", "new", "Blue", "Élan", "Apricot"],
    "0100000", 5,
    "focus > 5 | key PageDown > 6 | field > 6 open | key Control+Enter > 6 | key Left > 5 | " &
      "type bea > 2 | drag 0 > 0 | key Enter > 0 open"),
  (@["Élan", "ss"],
    "00", 1,
    "focus > 1 | field > 1 open | wait > 1 open | type l > 1 open | type ss > 1 open | " &
      "type la > 1 open | type ss > 1 open | key Alt+Up > 1"),
  (@["12", "New York", "ss", "blue moon", "New York", " ember"],
    "000100", -1,
    "focus > -1 | field > -1 open | key Alt+Up > -1 | key Control+Enter > -1 | type ss > 2 | " &
      "type new > 2 | wheel -1 > 2 | wait > 2"),
  (@["zoo", "a b", "ab", "über", "new", "120", "ss", "new", "Apricot", "Zebra", "-5"],
    "01000000000", 6,
    "field > 6 open | type n > 6 open | key Left > 6 open | key Down > 6 open | " &
      "key Control+Enter > 8 | key Right > 9 | type ab > 2 | wait > 2"),
  (@["Zebra", "ab", "Apricot", "-5", "120", "cherry", "bean", "12", "Apricot", "ss", "12", "apple"],
    "000010000001", 9,
    "focus > 9 | type ch > 5 | key Control+Enter > 5 | wait > 5 | type a > 8 | type b > 1 | " &
      "key F4 > 1 open | type 12 > 1 open"),
  (@["über", "zoo", "12", " ember", "ss", "ss", "ñandu", "-5", "apple", "Blue"],
    "1100110010", 9,
    "field > 9 open | away > 9 open | hover 3 > 9 open | type 5 > 9 open | type b > 9 open | " &
      "type 5 > 9 open | key Space > 9 open | key Control+Enter > 3"),
  (@["zoo", "New York", "elm", "120", "120", "120", "ab", "10", "New York", "ñandu", "über",
    "Élan", "New York", "über", "zoo", "12", "New York", "New York", "Élan", "Élan", "blue moon",
    "Apricot", "Blue", "ss", "ss", "ab", "ss", "elm", "no", "a b", "elm", "ab", "-5", "blue moon",
    "10", "blue moon", "zoo", "new", "blue moon", "über"],
    "1001000000100000000000000100000001000000", 25,
    "focus > 25 | wait > 25 | type b > 35 | field > 35 open | type ab > 35 open | " &
      "hover 3 > 35 open | key Shift+Down > 35 open | hover 1 > 35 open"),
  (@["zoo", "ñandu", "120", "bean", "cherry", "new", "über", "Zebra", "cherry", "no", "blue moon",
    "Apricot", "über", "blue moon", "zoo", "elm", "über", "120", "ss", "cherry", "-5", "zoo",
    "New York", "a b", "-5", "Apricot", "New York", "zoo"],
    "0001000001001000000010010000", 1,
    "field > 1 open | key PageDown > 1 open | wait > 1 open | type el > 1 open | other 3 > 5 | " &
      "type ss > 18 | type zoo > 18 | key Down > 19"),
  (@["12", "Apricot", "Élan", " ember", "Blue", "12", "apple", "apple", "New York", "ab",
    "New York", "12", "blue moon", "blue moon", "Zebra", "ñandu", "Élan", "Apricot", "zoo", "a b",
    "new", "elm", "a b", "über", "ss", "New York", "über", " ember", "Apricot", "elm", "Zebra",
    "no", "-5", "cherry", "10", "über", "ss"],
    "0000001101010100010001010010000100000", 9,
    "field > 9 open | hover 6 > 9 open | drag 18 2 > 2 | type a  > 19 | type new > 19 | " &
      "drag 13 > 19 open | key Home > 19 open | wheel 1 > 19 open"),
  (@["10", "ab", "ñandu", "New York", "Zebra", "Apricot", "Blue", "a b", "ñandu", "ab", "zoo",
    "cherry", "120", " ember", "no", "bean", "ab", "12", "ss", "Blue", "ñandu", "12", "10", "zoo",
    "Zebra", "-5", "ab", "apple", "apple"],
    "00000000000010110000011000000", 28,
    "focus > 28 | type c > 11 | drag 6 > 6 | type no > 6 | key Shift+Enter > 6 open | " &
      "beside > 6 | key End > 28 | drag 3 > 28 open"),
  (@["new", "12", "ab", "über", "Élan", "New York", "zoo", "-5", "a b", "Zebra", "new", "zoo",
    "blue moon", "zoo", "Élan", "ñandu", "ss", "no", " ember", "cherry", "New York", "cherry",
    "bean", "cherry", "Élan", "blue moon"],
    "00000010000000000000000000", 4,
    "focus > 4 | type z > 9 | wait > 9 | key PageUp > 5 | drag 16 > 16 | type c > 19 | " &
      "wheel -1 > 19 | type e > 19"),
  (@["120", "Zebra", "Blue", "zoo", "cherry", "New York", "new", "Apricot", "120", "Élan", "ss",
    "New York", "no", "10", "Zebra", "no", "apple", "über", "no", "ñandu", "über", "a b", "elm",
    "10", "elm", "12", "120", "ab", "12", "ñandu", "120", "elm", "cherry", "new", "cherry", "10",
    "über"],
    "1110000000001100100000000000101100100", 0,
    "field > 0 open | key Enter > 0 | type a > 7 | field > 7 open | type l > 7 open | " &
      "press 14 > 14 | type zeb > 14 | field > 14 open"),
  (@["New York", "ñandu", "10", "ab", "Élan", "10", "elm", "Apricot", "new", " ember", "new",
    "Élan", "zoo", "-5", "Élan", "new", "Zebra", "elm", "blue moon", "ab", "über", "New York",
    "-5", "Zebra", "10", "a b"],
    "01000010000000100010000000", 5,
    "field > 5 open | key Down > 5 open | key Shift+Enter > 7 | key Space > 7 open | " &
      "key Up > 7 open | type new > 7 open | type be > 7 open | type new > 7 open"),
  (@["cherry", "elm", " ember", "-5", "new", "new", " ember", "ss", "elm", "cherry", "zoo",
    "Blue", "apple", "Zebra", "12", "12", "a b", "ñandu", "bean", "Zebra", "bean", "new", "elm",
    "Blue", "elm", "Apricot", "Apricot", "apple", "-5", "ñandu", "new", "New York", "12", "no",
    "12", "10"],
    "000000010001000000001000001000010001", 5,
    "field > 5 open | hover 0 > 5 open | away > 5 open | key Shift+Enter > 0 | " &
      "field > 0 open | press 12 > 12 | key PageUp > 9 | key Alt+Up > 9 open"),
  (@["apple", "Élan", "elm", "Élan", "Zebra", "zoo", "new", "über", "120", "10", "Blue", "no",
    "cherry", "120", " ember", "blue moon", "10", "über", "zoo", "ss", "a b", "120", "über",
    "blue moon", "blue moon", "bean", "10", "no", "über", "10", "New York", "ss", "zoo", "über"],
    "0010010000001000100000001101000000", 27,
    "focus > 27 | field > 27 open | type lan > 27 open | key Control+Enter > 27 | " &
      "key Alt+Up > 27 open | key Up > 27 open | type a > 27 open | wheel 1 > 27 open"),
  (@["ss", "new", "-5", "-5", "Blue", "ss", "no", "elm", "cherry", "Blue", "12", "ñandu",
    "Apricot", "Élan", "ñandu", "apple", "new", "12", "über", "no", "blue moon", "-5", "10", "10",
    "120", "Blue", "10", "über", "New York", "bean", "apple", "bean", "10", "cherry"],
    "0000000001011010010000000001010010", 6,
    "field > 6 open | key Right > 6 open | drag 16 13 > 13 | wait > 13 | field > 13 open | " &
      "away > 13 open | press 7 > 7 | type new > 16"),
  (@["new", "new", "cherry", "12", "no", "Blue", "apple", "Zebra", "bean", " ember", "120",
    "Blue", "ab", "Zebra", "Blue", "blue moon", "bean", "ñandu", "12", "bean", "ab", "zoo",
    "apple", "Élan", "zoo", "120", "ab", "Élan", "Élan", "12", "new", "-5", "über", "bean", "ab",
    "ss", "12"],
    "0000000010100100001001000001000010011", 6,
    "field > 6 open | key Tab > 6 | drag 17 > 17 | field > 17 open | key Shift+Enter > 17 | " &
      "drag 6 > 6 | key Shift+Down > 6 | field > 6 open"),
  (@["blue moon", "Apricot", "zoo", " ember", "zoo", "ss", "New York", "a b", "Blue", "new", "-5",
    "Apricot", "zoo", "Blue", "apple", "blue moon", " ember", "Zebra", "Blue", "Zebra", "-5",
    "12", "ab", "no", "a b", "10", "a b", "a b", "bean", "Zebra", "Zebra", "Élan", "Apricot",
    "zoo", "120", "120", "Apricot", "elm"],
    "01000101011100000000000000001010100010", 22,
    "field > 22 open | press 4 > 22 open | press 0 > 3 | drag 7 > 3 open | type ab > 3 open | " &
      "type zeb > 3 open | type ap > 3 open | press 1 > 4"),
  (@["über", "New York", "ab", "new", "Apricot", "Blue", "Apricot", "New York", "ss", "no",
    "cherry", "no", "cherry", "ab", "12", "-5", "apple", "120", "120", "zoo", "Blue", "a b",
    "120", "ab", "new", "ss"],
    "01000000100000100000000000", 8,
    "field > 8 open | type apr > 8 open | type 5 > 8 open | key End > 8 open | " &
      "key Escape > 25 | key Shift+Enter > 25 open | hover 14 > 25 open | key Up > 25 open"),
  (@["zoo", "New York", "Élan", "120", " ember", "New York", "blue moon", "über", "bean", "-5",
    "ñandu", "über", "Zebra", "apple", "Élan", "ñandu", "-5", "-5", "ab", "apple", "zoo", "no",
    "bean", "cherry", "Zebra", "new", "10", "ab", "Élan", "zoo", "-5", "ss", "Zebra", "New York",
    "12", "Blue", "bean", "zoo", "zoo", "Élan"],
    "1000010011010100100000001000000011000101", 28,
    "field > 28 open | key PageUp > 28 open | key Up > 28 open | type bl > 28 open | " &
      "press 12 > 28 | type 5 > 28 | wait > 28 | type zoo > 29"),
  (@["10", "apple", "elm", "new", "New York", "10", " ember", "Apricot", "apple", "elm",
    "blue moon", "120", "12", "zoo", "-5", "cherry", " ember", "10", "cherry", "zoo", "ñandu",
    "120", "elm", "bean", "Blue", "ab", "über", "ab", "zoo", "ñandu", "blue moon", "ab", "ñandu"],
    "100000100010010000000001000000001", 14,
    "focus > 14 | drag 16 > 16 | type 1 > 17 | key F4 > 17 open | key Space > 17 open | " &
      "wheel -1 > 17 open | key Control+Enter > 5 | type 12 > 11"),
  (@[" ember", "a b", "ss", "elm", "new", "bean", "ab", "apple", "10", "12", "-5", "120", "ss",
    "elm", "12", "blue moon", "elm", "a b", "New York", "ab", "a b", " ember", "120", "zoo", "no",
    "blue moon", "ss"],
    "000010010000000001100010100", -1,
    "field > -1 open | key Escape > -1 | key Alt+Up > -1 open | other 18 > -1 open | " &
      "key Home > -1 open | type b > -1 open | type 5 > -1 open | wait > -1 open"),
  ]  #!fix on
  ## Hold what browser did.
