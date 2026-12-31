// Carry each thing that core asks for to part of phone that does it, and tell core what happened;
//   not Nim because Android gives its main thread, and each of its parts, to classes alone.
// Core is asked after each thing that it was told, and few times each second while it is busy.

package dance

import android.Manifest
import android.bluetooth.le.ScanSettings
import android.content.*
import android.os.*
import java.util.TimeZone

/** Hold what lives as long as app does, whether anybody looks or not. */
object House {
  val main = Handler(Looper.getMainLooper())
  lateinit var radio: Radio
  /** Do what needs screen: film, copy and leave of person. None while nobody looks. */
  var screen: Screen? = null
  private var isOpen = false
  private val beat = Runnable { turn() }
  private const val MS_BEAT = 250L
  /** Name each leave that search for bands and links to them need. */
  val LEAVES_RADIO = if (Build.VERSION.SDK_INT >= 31)
      listOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
    else listOf(Manifest.permission.ACCESS_FINE_LOCATION)

  /** Read clock on which phone stamps its sensors, its camera and its sound: nanoseconds. */
  fun now(): Long = SystemClock.elapsedRealtimeNanos()

  /** Get how long phone slept since it started, which Java's own clock leaves out: nanoseconds.
   *  Largest of some tries counts, since time that passes between two reads makes it smaller. */
  fun slept(): Long = (1..9).maxOf { now() - System.nanoTime() }

  /** Start core once, with program that app brings for bands. */
  fun open(context: Context) {
    if (isOpen) return
    isOpen = true
    val app = context.applicationContext
    val millis = System.currentTimeMillis()
    val program = app.assets.open("band.bin").use { it.readBytes() }
    Core.open(now(), app.filesDir.path.toByteArray(), program, millis,
      TimeZone.getDefault().getOffset(millis).toLong())
    keepCrashes()
    radio = Radio(app)
    radio.look()
    app.registerReceiver(object : BroadcastReceiver() {
      override fun onReceive(context: Context, intent: Intent) { radio.look() }
    }, IntentFilter(android.bluetooth.BluetoothAdapter.ACTION_STATE_CHANGED))
  }

  /** Keep what broke app, since nobody else sees it. */
  private fun keepCrashes() = Thread.setDefaultUncaughtExceptionHandler { _, error ->
    Core.broke(now(), error.stackTraceToString().toByteArray())
    Process.killProcess(Process.myPid())
  }

  /** Tell core what happened, on whatever thread phone says it. */
  fun tell(event: Int, number: Int = 0, text: String = "", address: String = "", thing: Int = 0,
           bytes: ByteArray = text.toByteArray(), at: Long = now()) =
    Core.tell(at, event, address.toByteArray(), thing, number, bytes)

  /** Do all that core asks for, on main thread. */
  fun turn() {
    if (Looper.myLooper() != Looper.getMainLooper()) { main.post(beat); return }
    while (true) {
      val bytes = Core.next(now())
      if (bytes.isEmpty()) break
      if (bytes[0].toInt() == 0) radio.carry(
        bytes[1].toInt(), bytes[2].toInt(), String(bytes, 3, 17), bytes.copyOfRange(20, bytes.size))
      else serve(bytes[1].toInt(), String(bytes, 2, bytes.size - 2))
    }
    main.removeCallbacks(beat)
    if (Core.isBusy()) main.postDelayed(beat, MS_BEAT)
  }

  private fun serve(duty: Int, text: String) {
    when (duty) {
      Duty.SEARCH -> radio.search(ScanSettings.SCAN_MODE_LOW_LATENCY)
      Duty.SEARCH_BESIDE -> radio.search(ScanSettings.SCAN_MODE_LOW_POWER)
      Duty.CEASE -> radio.cease()
      Duty.HUSH -> { Keeper.now?.hush(); screen?.closeFilm() }
      Duty.RELEASE -> Keeper.now?.stopSelf()
      Duty.MEASURE -> Keeper.now?.measure()
      else -> screen?.serve(duty, text)
    }
  }

  /** Get words that phone itself shows. */
  fun say(message: Int): String = String(Core.say(message))
}
