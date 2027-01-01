// Link bands over Bluetooth, just as core asks, and tell it each answer; not Nim because Android
//   tells of its radio by calls into classes that app gives it.

package dance

import android.annotation.SuppressLint
import android.bluetooth.*
import android.bluetooth.le.*
import android.content.Context
import android.content.pm.PackageManager
import android.location.LocationManager
import android.os.*
import java.util.UUID

@SuppressLint("MissingPermission")
class Radio(private val context: Context) {
  private val adapter: BluetoothAdapter? =
    context.getSystemService(BluetoothManager::class.java)?.adapter
  /** Hold links by address of band. Main thread alone reaches them. */
  private val links = HashMap<String, BluetoothGatt>()
  private val service = UUID.fromString(Codes.SERVICE)
  private val names = Codes.NAMES.map { if (it.isEmpty()) null else UUID.fromString(it) }
  /** Name what Android itself has for wish to be told of each new value. */
  private val wish = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")

  /** Say whether radio is on, and app may use it. */
  fun look() {
    val isAllowed = House.LEAVES_RADIO.all {
      context.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED
    }
    House.tell(Event.RADIO, if (isAllowed && adapter?.isEnabled == true) 1 else 0)
    House.turn()
  }


  // Search.

  private val found = object : ScanCallback() {
    override fun onScanResult(kind: Int, result: ScanResult) {
      val record = result.scanRecord
      val isBand = record?.serviceUuids?.contains(ParcelUuid(service)) == true
      House.tell(Event.SEEN, result.rssi, record?.deviceName ?: "", result.device.address,
        if (isBand) Thing.PACKETS else Thing.NONE)
    }
    override fun onScanFailed(error: Int) = House.tell(Event.TROUBLE, Notice.NO_RADIO, "$error")
  }

  /** Hear every device around, since filters of some phones fail; mode is share of time. */
  fun search(mode: Int) {
    // Android before 12 finds nothing while location is off, and says nothing of it.
    if (Build.VERSION.SDK_INT < 31 &&
        !context.getSystemService(LocationManager::class.java).isLocationEnabled)
      House.tell(Event.TROUBLE, Notice.NO_LOCATION)
    val often = ScanSettings.Builder().setScanMode(mode).build()
    adapter?.bluetoothLeScanner?.startScan(null, often, found)
  }

  fun cease() { if (adapter?.isEnabled == true) adapter.bluetoothLeScanner?.stopScan(found) }


  // Links.

  /** Do one thing that core asks of band. */
  fun carry(order: Int, thing: Int, address: String, bytes: ByteArray) {
    if (order == Order.OPEN || order == Order.AWAIT) {
      val gatt = adapter?.getRemoteDevice(address)?.connectGatt(
        context, order == Order.AWAIT, events, BluetoothDevice.TRANSPORT_LE)
      if (gatt == null) House.tell(Event.BROKE, address = address) else links[address] = gatt
      return
    }
    val gatt = links[address] ?: return
    val isTaken = when (order) {
      Order.HURRY -> {
        gatt.requestConnectionPriority(BluetoothGatt.CONNECTION_PRIORITY_HIGH)
        gatt.requestMtu(Codes.BYTES_MESSAGE)
        true  // Core goes on by itself where phone never says how large messages may be.
      }
      Order.FIND -> gatt.discoverServices()
      Order.WRITE -> write(gatt, thing, bytes)
      Order.READ -> part(gatt, thing)?.let { gatt.readCharacteristic(it) } ?: false
      Order.LISTEN -> listen(gatt)
      Order.WEIGH -> gatt.readRemoteRssi()
      Order.CUT -> { gatt.disconnect(); true }
      Order.CLOSE -> { links.remove(address); gatt.disconnect(); gatt.close(); true }
      else -> true
    }
    if (!isTaken) House.tell(Event.BUSY, address = address)
  }

  private fun part(gatt: BluetoothGatt, thing: Int): BluetoothGattCharacteristic? =
    names[thing]?.let { gatt.getService(service)?.getCharacteristic(it) }

  @Suppress("DEPRECATION")
  private fun write(gatt: BluetoothGatt, thing: Int, bytes: ByteArray): Boolean {
    val part = part(gatt, thing) ?: return false
    val kind = BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
    if (Build.VERSION.SDK_INT >= 33)
      return gatt.writeCharacteristic(part, bytes, kind) == BluetoothStatusCodes.SUCCESS
    part.value = bytes
    return gatt.writeCharacteristic(part)
  }

  @Suppress("DEPRECATION")
  private fun listen(gatt: BluetoothGatt): Boolean {
    val part = part(gatt, Thing.PACKETS) ?: return false
    val told = part.getDescriptor(wish) ?: return false
    val on = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
    gatt.setCharacteristicNotification(part, true)
    if (Build.VERSION.SDK_INT >= 33)
      return gatt.writeDescriptor(told, on) == BluetoothStatusCodes.SUCCESS
    told.value = on
    return gatt.writeDescriptor(told)
  }

  /** Tell core of link that is still that of band, and do what it asks next. */
  private fun tell(gatt: BluetoothGatt, event: Int, number: Int = 0, thing: Int = 0,
                   bytes: ByteArray = ByteArray(0), at: Long = House.now()) {
    House.main.post {
      val address = gatt.device.address
      if (links[address] === gatt) {
        if (event == Event.BROKE) { links.remove(address); gatt.close() }
        House.tell(event, number, address = address, thing = thing, bytes = bytes, at = at)
        House.turn()
      }
    }
  }

  private fun thing(part: BluetoothGattCharacteristic) = names.indexOf(part.uuid)

  private val events = object : BluetoothGattCallback() {
    override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, state: Int) {
      if (state == BluetoothProfile.STATE_CONNECTED) tell(gatt, Event.STOOD)
      else if (state == BluetoothProfile.STATE_DISCONNECTED) tell(gatt, Event.BROKE, status)
    }

    /** Tell how often band and phone talk; Android calls this by name, and hides that name. */
    @Suppress("unused")
    fun onConnectionUpdated(gatt: BluetoothGatt, steps: Int, missed: Int, wait: Int, status: Int) =
      tell(gatt, Event.PACED, steps, bytes =
        ", may miss $missed, ends after ${wait * 10} ms, status $status".toByteArray())

    override fun onMtuChanged(gatt: BluetoothGatt, size: Int, status: Int) =
      tell(gatt, Event.SIZED, size)

    override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
      val offers = names.indices.filter { part(gatt, it) != null }.map { it.toByte() }
      tell(gatt, Event.FOUND, status, bytes = offers.toByteArray())
    }

    override fun onReadRemoteRssi(gatt: BluetoothGatt, loud: Int, status: Int) =
      tell(gatt, Event.WEIGHED, loud)

    override fun onDescriptorWrite(
      gatt: BluetoothGatt, wish: BluetoothGattDescriptor, status: Int
    ) = tell(gatt, Event.ANSWERED, status, Thing.PACKETS)

    override fun onCharacteristicWrite(
      gatt: BluetoothGatt, part: BluetoothGattCharacteristic, status: Int
    ) = tell(gatt, Event.ANSWERED, status, thing(part))

    @Deprecated("Phones before Android 13 call this one.")
    @Suppress("DEPRECATION")
    override fun onCharacteristicRead(
      gatt: BluetoothGatt, part: BluetoothGattCharacteristic, status: Int
    ) = answer(gatt, part, part.value, status)

    override fun onCharacteristicRead(
      gatt: BluetoothGatt, part: BluetoothGattCharacteristic, value: ByteArray, status: Int
    ) = answer(gatt, part, value, status)

    private fun answer(
      gatt: BluetoothGatt, part: BluetoothGattCharacteristic, value: ByteArray?, status: Int
    ) = tell(gatt, Event.ANSWERED, status, thing(part), value ?: ByteArray(0))

    @Deprecated("Phones before Android 13 call this one.")
    @Suppress("DEPRECATION")
    override fun onCharacteristicChanged(
      gatt: BluetoothGatt, part: BluetoothGattCharacteristic
    ) { if (Build.VERSION.SDK_INT < 33) take(gatt, part.value ?: return) }

    override fun onCharacteristicChanged(
      gatt: BluetoothGatt, part: BluetoothGattCharacteristic, value: ByteArray
    ) = take(gatt, value)

    /** Hand packet to core at once, since moment at which it came is part of it. */
    private fun take(gatt: BluetoothGatt, value: ByteArray) =
      House.tell(Event.CAME, address = gatt.device.address, bytes = value)
  }
}
