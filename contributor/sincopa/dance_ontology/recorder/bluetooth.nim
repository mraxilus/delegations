## Reach bands over Bluetooth from page, through interface that browser gives for it.
##
##   Browser reaches radio, and Nim has no library that does so in page (Article II.8).
##   Chromium alone has this interface, on computers and on Android.
##     Page that claude.ai serves may not use it, so recorder is file that person opens.
##     Page from file counts as safe context there, and so gets it. Read on Chromium 141.
##   Browser itself asks person which band, and page learns of no other device.
##   Everything here is one call, and holds no decision of its own.

{.experimental: "strictFuncs".}

import std/asyncjs


type
  Device* {.importjs: "BluetoothDevice".} = ref object  ## Define band that person chose.
    id*, name*: cstring
  Server* {.importjs: "BluetoothRemoteGATTServer".} = ref object  ## Define link to band.
  Service* {.importjs: "BluetoothRemoteGATTService".} = ref object  ## Define what band offers.
  Characteristic* {.importjs: "BluetoothRemoteGATTCharacteristic".} = ref object
    ## Define one thing that band tells, or that it is told.
  Data* {.importjs: "Uint8Array".} = ref object  ## Define bytes as browser hands them over.


proc isOffered*(): bool {.importjs: "('bluetooth' in navigator)@".}
  ## Say whether browser reaches Bluetooth from pages at all.

proc availability*(): Future[bool] {.importjs: "navigator.bluetooth.getAvailability(@)".}
  ## Ask whether radio is there and on.

proc ask*(service: cstring): Future[Device] {.
  importjs: "navigator.bluetooth.requestDevice({filters: [{services: [#]}]})"
.}
  ## Let person choose one of bands around; fails where person chooses none.

proc connect*(device: Device): Future[Server] {.importjs: "#.gatt.connect()".}
  ## Link to band, whether for first time or again.

proc release*(device: Device) {.importjs: "#.gatt.disconnect()".}
  ## Let band go.

proc service*(server: Server, name: cstring): Future[Service] {.
  importjs: "#.getPrimaryService(#)"
.}
  ## Find what band offers under this name.

proc characteristic*(service: Service, name: cstring): Future[Characteristic] {.
  importjs: "#.getCharacteristic(#)"
.}
  ## Find one thing among them.

proc startTelling*(characteristic: Characteristic): Future[Characteristic] {.
  importjs: "#.startNotifications()"
.}
  ## Ask band to tell each new value.

proc write*(characteristic: Characteristic, value: uint8): Future[void] {.
  importjs: "#.writeValueWithResponse(Uint8Array.of(#))"
.}
  ## Tell band one byte.

proc write*(characteristic: Characteristic, bytes: seq[uint8]): Future[void] {.
  importjs: "#.writeValueWithResponse(Uint8Array.from(#))"
.}
  ## Tell band some bytes.

proc onValue*(characteristic: Characteristic, does: proc(data: Data)) {.importjs: """
#.addEventListener('characteristicvaluechanged', ({ target: { value } }) =>
  (#)(new Uint8Array(value.buffer, value.byteOffset, value.byteLength)))""".}
  ## Give each value that band tells to routine.

proc onLost*(device: Device, does: proc()) {.
  importjs: "#.addEventListener('gattserverdisconnected', #)"
.}
  ## Say when link breaks, whoever broke it.

proc toBytes*(data: Data): seq[byte] {.importjs: "Array.from(#)".}
  ## Copy bytes to form that Nim reads.

proc toData*(bytes: string): Data {.importjs: "Uint8Array.from(#)".}
  ## Copy bytes to form that browser keeps small.
