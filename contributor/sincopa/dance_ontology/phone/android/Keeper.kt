// Run recording on while screen is off: hear, feel and find place, and put all of it on disk; not
//   Nim because Android lets only service, which is class of app, run on unseen.
// Files go to Downloads from their first byte on, so app that dies loses last second alone.

package dance

import android.Manifest
import android.annotation.SuppressLint
import android.app.*
import android.content.*
import android.content.pm.*
import android.hardware.*
import android.location.*
import android.media.*
import android.net.Uri
import android.os.*
import android.provider.MediaStore
import java.io.File
import java.io.IOException
import java.util.TimeZone

class Keeper : Service() {
  companion object {
    /** Hold recording that runs. */
    @Volatile var now: Keeper? = null
    private const val FOLDER = "Download/Dance/"
    private const val HOURS_AWAKE = 14L
    private const val MINUTES_PLACE = 5L
    private val GAUGES = mapOf(
      Sensor.TYPE_ACCELEROMETER to Gauge.PULL, Sensor.TYPE_GYROSCOPE to Gauge.TURN,
      Sensor.TYPE_PRESSURE to Gauge.PRESSURE)
  }

  @Volatile private var isHearing = false
  private var hearing: Thread? = null
  private var awake: PowerManager.WakeLock? = null
  private val motions = HandlerThread("motions")
  private val writer = HandlerThread("writer")
  private var folder = FOLDER

  override fun onBind(intent: Intent): IBinder? = null

  override fun onStartCommand(intent: Intent?, flags: Int, id: Int): Int {
    startForeground(1, notice(), kinds())  // Android wants it after each start.
    if (now != null) return START_NOT_STICKY
    now = this
    val millis = System.currentTimeMillis()
    Core.begin(House.now(), millis, TimeZone.getDefault().getOffset(millis).toLong())
    awake = getSystemService(PowerManager::class.java)
      .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "dance:recording")
      .apply { acquire(HOURS_AWAKE * 60 * 60 * 1000) }
    facts()
    motions.start()
    writer.start()
    Handler(writer.looper).post(storing)
    isHearing = true
    hearing = Thread(::hear, "hearing").apply { start() }
    feel()
    if (isPlaced()) find()
    House.turn()
    return START_NOT_STICKY
  }

  private fun notice(): Notification {
    getSystemService(NotificationManager::class.java).createNotificationChannel(NotificationChannel(
      "going", House.say(Message.RECORDING), NotificationManager.IMPORTANCE_LOW))
    val open = PendingIntent.getActivity(
      this, 0, Intent(this, Screen::class.java), PendingIntent.FLAG_IMMUTABLE)
    return Notification.Builder(this, "going").setSmallIcon(android.R.drawable.ic_btn_speak_now)
      .setContentTitle(House.say(Message.RECORDING))
      .setContentText(House.say(Message.TAP_TO_OPEN))
      .setContentIntent(open).setOngoing(true).build()
  }

  /** Say what service does unseen, which Android asks for by kind. */
  private fun kinds(): Int {
    var kinds = ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
    if (Build.VERSION.SDK_INT >= 30) kinds = kinds or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
    if (isPlaced()) kinds = kinds or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
    return kinds
  }

  private fun isPlaced(): Boolean = Core.isPlaced() && listOf(
    Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION
  ).any { checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }

  private fun fact(name: String, value: Any?) = House.tell(Event.FACT, text = "$name\n$value")

  /** Tell what recording is made with. */
  private fun facts() {
    fact("app", packageManager.getPackageInfo(packageName, 0).versionName)
    fact("phone", Build.MODEL)
    fact("android", Build.VERSION.RELEASE)
    fact("time zone", TimeZone.getDefault().id)
    fact("nanoseconds slept", House.slept())
  }

  /** Tell what recording takes from phone. */
  fun measure() {
    val cell = getSystemService(BatteryManager::class.java)
    val charge = cell.getLongProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER)
    val room = StatFs(Environment.getExternalStorageDirectory().path).availableBytes
    House.tell(Event.BATTERY, cell.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY))
    House.tell(Event.ROOM, (room / 1_000_000).toInt())
    fact("battery microampere hours", charge)
    fact("is charging", cell.isCharging)
    fact("heat", getSystemService(PowerManager::class.java).currentThermalStatus)
    fact("milliseconds since 1970", System.currentTimeMillis())
  }


  // Sound.

  /** Hear all night: microphone that breaks is opened anew, in file of its own. */
  private fun hear() {
    Process.setThreadPriority(Process.THREAD_PRIORITY_URGENT_AUDIO)
    while (isHearing) {
      try { listen() }
      catch (error: Exception) { House.tell(Event.TROUBLE, Notice.SOUND_BROKE, "$error") }
      Core.hush()
      if (isHearing) SystemClock.sleep(1000)
    }
  }

  @SuppressLint("MissingPermission")
  private fun listen() {
    val isRaw = getSystemService(AudioManager::class.java)
      .getProperty(AudioManager.PROPERTY_SUPPORT_AUDIO_SOURCE_UNPROCESSED) == "true"
    val source = if (isRaw) MediaRecorder.AudioSource.UNPROCESSED
      else MediaRecorder.AudioSource.VOICE_RECOGNITION
    val record = AudioRecord(source, Codes.RATE_SOUND, AudioFormat.CHANNEL_IN_MONO,
      AudioFormat.ENCODING_PCM_16BIT, Codes.RATE_SOUND * 8)  // Hold four seconds, for slow phone.
    try {
      if (record.state != AudioRecord.STATE_INITIALIZED) throw IOException("microphone not ready")
      record.startRecording()
      Core.listen()
      val tenth = ShortArray(Codes.RATE_SOUND / 10)
      val stamp = AudioTimestamp()
      var turn = 0
      while (isHearing) {
        val count = record.read(tenth, 0, tenth.size)
        if (count < 0) throw IOException("microphone gave $count")
        Core.hear(tenth, count)
        // Mark twice each second which sample came when, so sound lies on clock of bands.
        if (turn++ % 5 == 0 && record.getTimestamp(stamp, AudioTimestamp.TIMEBASE_BOOTTIME) ==
            AudioRecord.SUCCESS) Core.stamp(stamp.nanoTime, stamp.framePosition)
      }
    } finally { record.release() }
  }


  // Motion and place.

  private val felt = object : SensorEventListener {
    override fun onSensorChanged(event: SensorEvent) {
      GAUGES[event.sensor.type]?.let { Core.feel(event.timestamp, it, event.values) }
    }
    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) { }
  }

  /** Keep how phone itself moves, 200 times each second. */
  private fun feel() {
    val manager = getSystemService(SensorManager::class.java)
    for (kind in GAUGES.keys) manager.getDefaultSensor(kind)?.let {
      val micros = if (kind == Sensor.TYPE_PRESSURE) 40_000 else 5_000
      manager.registerListener(felt, it, micros, 0, Handler(motions.looper))
    }
  }

  private val placed = object : LocationListener {
    override fun onLocationChanged(place: Location) = Core.locate(place.elapsedRealtimeNanos,
      place.latitude, place.longitude, if (place.hasAccuracy()) place.accuracy else 0f,
      (place.provider ?: "").toByteArray())
    override fun onProviderEnabled(source: String) { }
    override fun onProviderDisabled(source: String) { }
    @Deprecated("Phones before Android 10 call this one.")
    override fun onStatusChanged(source: String?, status: Int, extras: Bundle?) { }
  }

  /** Note where phone is, once in few minutes, so that night finds its venue afterwards. */
  @SuppressLint("MissingPermission")
  private fun find() {
    val manager = getSystemService(LocationManager::class.java)
    for (source in manager.getProviders(true) - LocationManager.PASSIVE_PROVIDER) try {
      manager.requestLocationUpdates(
        source, MINUTES_PLACE * 60 * 1000, 0f, placed, Looper.getMainLooper())
      val before = manager.getLastKnownLocation(source) ?: continue
      if (House.now() - before.elapsedRealtimeNanos < 2 * MINUTES_PLACE * 60_000_000_000)
        placed.onLocationChanged(before)
    } catch (error: Exception) { fact("no place from $source", error) }
  }

  /** Stop sound, motion and place; bands go on until core has what they held. */
  fun hush() {
    isHearing = false
    getSystemService(SensorManager::class.java).unregisterListener(felt)
    getSystemService(LocationManager::class.java).removeUpdates(placed)
  }


  // Disk.

  /** Open each file that recording needs, and write what waits, once each second. */
  private val storing = object : Runnable {
    override fun run() {
      while (true) {
        val due = String(Core.due())
        if (due.isEmpty()) break
        val (name, kind) = due.split('\n')
        try { Core.opened(name.toByteArray(), openFile(name, kind).detachFd()) }
        catch (error: Exception) {
          House.tell(Event.TROUBLE, Notice.FILE_BROKE, "$error")
          break  // Core keeps what waits, and asks for this file again.
        }
      }
      for (name in String(Core.store(House.now())).lines()) if (name.isNotEmpty()) show(name)
      House.turn()
      if (now === this@Keeper) Handler(writer.looper).postDelayed(this, 1000)
    }
  }

  /** Open file in Downloads, in folder of its night, for core or for film. */
  fun openFile(name: String, kind: String): ParcelFileDescriptor {
    if (name.endsWith(".bands")) folder = FOLDER + name.removeSuffix(".bands")
    val values = ContentValues().apply {
      put(MediaStore.Downloads.DISPLAY_NAME, name)
      put(MediaStore.Downloads.MIME_TYPE, kind)
      put(MediaStore.Downloads.RELATIVE_PATH, folder)
    }
    val place: Uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
      ?: throw IOException("Downloads took no file $name")
    return contentResolver.openFileDescriptor(place, "rwt")
      ?: throw IOException("Downloads opened no file $name")
  }

  /** Let other apps see how large file is now. */
  fun show(name: String) = MediaScannerConnection.scanFile(applicationContext,
    arrayOf(File(Environment.getExternalStorageDirectory(), "$folder/$name").path), null, null)

  override fun onDestroy() {
    now = null
    if (isHearing) hush()
    motions.quitSafely()
    writer.quitSafely()
    awake?.let { if (it.isHeld) it.release() }
    super.onDestroy()
  }
}
