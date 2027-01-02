## Write what Android reads of app before it runs it: its name, its version, and what it may do.
##
##   Android wants it as XML, and repository holds none, so this is its source.
##     Tool `tools/android.nim` writes it into file, which `aapt2` compiles.
##   Each leave says why app asks for it, since person who installs app is asked too.
##   Name of app stands as it did for app that came before this one.
##     So this one takes its place on phone, and keeps leave that person gave.

{.experimental: "strictFuncs".}

import std/xmltree

import ../recorder/words


type  #  Define what app may do, and for which Android it asks.
  Leave = object  ## Define one leave that Android gives app.
    name: string
    until: int  ## Hold last Android that asks for it; nought where each one does.
    promise: string  ## Hold what app promises for it, in word of Android.
    reason: string

  Part = object  ## Define part of phone that app uses.
    name: string
    is_needed: bool

const
  VERSION_APP* = 14  ## Raise with each app that person is given, else phone takes it for old one.
  ANDROID_LEAST* = 29  ## Run on Android 10 and later: earlier ones keep files elsewhere.
  ANDROID_MADE = 34  ## Say for which Android app was made, whose rules it then follows.
  PACKAGE = "dance.recorder"
  SPACE = "http://schemas.android.com/apk/res/android"
  LEAVES = [
    Leave(name: "RECORD_AUDIO", reason: "record music"),
    Leave(name: "CAMERA", reason: "film dance"),
    Leave(name: "BLUETOOTH", until: 30, reason: "link bands"),
    Leave(name: "BLUETOOTH_ADMIN", until: 30, reason: "look for bands"),
    Leave(name: "BLUETOOTH_SCAN", promise: "neverForLocation", reason: "look for bands"),
    Leave(name: "BLUETOOTH_CONNECT", reason: "link bands"),
    Leave(name: "ACCESS_COARSE_LOCATION", reason: "find venue later, where person wants it"),
    Leave(name: "ACCESS_FINE_LOCATION", reason: "same; older Android asks it of Bluetooth too"),
    Leave(name: "POST_NOTIFICATIONS", reason: "show that recording runs"),
    Leave(name: "WAKE_LOCK", reason: "record on while screen is off"),
    Leave(name: "FOREGROUND_SERVICE", reason: "record on while nobody looks"),
    Leave(name: "FOREGROUND_SERVICE_MICROPHONE", reason: "same, for music"),
    Leave(name: "FOREGROUND_SERVICE_CONNECTED_DEVICE", reason: "same, for bands"),
    Leave(name: "FOREGROUND_SERVICE_LOCATION", reason: "same, for place"),
  ]
    ## List each leave that app asks for.
  PARTS = [
    Part(name: "bluetooth_le", is_needed: true), Part(name: "camera", is_needed: false)]
    ## List parts of phone that app uses.
  TURNS = "orientation|screenSize|smallestScreenSize|screenLayout|uiMode|density|keyboard|" &
      "keyboardHidden|navigation"
    ## Name what may change on phone while page stands as it is.


func part(tag: string; attributes: openArray[(string, string)]; inner: varargs[XmlNode]): XmlNode =
  ## Write element whose attributes stand in names of Android.
  result = newElement(tag)
  var named: seq[(string, string)]
  for (name, value) in attributes: named.add ("android:" & name, value)
  result.attrs = named.toXmlAttributes
  for node in inner: result.add node


func manifestApp*(): string =
  ## Write whole manifest.
  let root = newElement("manifest")
  root.attrs = {
    "xmlns:android": SPACE, "package": PACKAGE, "android:versionCode": $VERSION_APP,
    "android:versionName": $VERSION_APP}.toXmlAttributes
  root.add part(
    "uses-sdk", {"minSdkVersion": $ANDROID_LEAST, "targetSdkVersion": $ANDROID_MADE})
  for used in PARTS:
    root.add part(
      "uses-feature",
      {"name": "android.hardware." & used.name, "required": $used.is_needed})
  for leave in LEAVES:
    var attributes = @{"name": "android.permission." & leave.name}
    if leave.until > 0: attributes.add ("maxSdkVersion", $leave.until)
    if leave.promise.len > 0: attributes.add ("usesPermissionFlags", leave.promise)
    root.add part("uses-permission", attributes)

  # Name classes whole, since they stand in shorter package than app does.
  let label = LUT_WORDS_BY_MESSAGE[Message.NameApp][Language.English]
  root.add part(
    "application",
    {"label": label, "icon": "@android:drawable/ic_menu_camera", "allowBackup": "false",
     "theme": "@android:style/Theme.DeviceDefault.DayNight", "extractNativeLibs": "true"},
    part(
      "activity",
      {"name": "dance.Screen", "exported": "true", "launchMode": "singleTask",
       "screenOrientation": "portrait", "configChanges": TURNS},
      part(
        "intent-filter", {:},
        part("action", {"name": "android.intent.action.MAIN"}),
        part("category", {"name": "android.intent.category.LAUNCHER"}))),
    part(
      "service",
      {"name": "dance.Keeper", "exported": "false",
       "foregroundServiceType": "microphone|connectedDevice|location"}))
  xmlHeader & $root
