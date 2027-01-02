// Film with back camera, and tell core when each picture was taken; not Nim because camera and
//   encoder of Android answer by calls into classes that app gives them.
// Camera stamps each picture as its sensor took it, and encoder hands that stamp on.
//   So recording says when each picture of film was taken, on clock of bands.
//   Android gives encoder stamps of clock that stops while phone sleeps, so time slept is added.
// Electronic steadying is off, since it bends pictures in way that nobody can take back.
// Sound goes to files of its own. Film goes on in new file every few minutes, at picture that needs
//   none before it, so app that dies costs last file alone.

package dance

import android.annotation.SuppressLint
import android.graphics.SurfaceTexture
import android.hardware.camera2.*
import android.hardware.camera2.params.*
import android.media.*
import android.os.*
import android.util.Range
import android.util.Size
import android.view.Surface

class Film(
  private val manager: CameraManager, private val picture: SurfaceTexture,
  /** Runs on main thread once film broke, which then has to be closed. */
  private val over: (Film) -> Unit
) {
  private companion object {
    val SIZE_MOST = Size(1920, 1080)
    const val MICROS_FILE = 5 * 60 * 1_000_000L
    /** Look so often, each tenth of second, whether camera is open, and whether film is written. */
    const val TRIES = 40
    const val TRIES_END = 300
  }

  private val thread = HandlerThread("film").apply { start() }
  private val hand = Handler(thread.looper)
  private val hands = java.util.concurrent.Executor { hand.post(it) }
  private var facts: CameraCharacteristics? = null
  private var camera: CameraDevice? = null
  private var session: CameraCaptureSession? = null
  private var shown: Surface? = null
  private var zoom = 1f
  /** Hold focal length of each lens that this film told of. */
  private val lenses = mutableSetOf<Float>()
  private var isClosed = false

  private var encoder: MediaCodec? = null
  private var filmed: Surface? = null
  private var muxer: MediaMuxer? = null
  private var file: ParcelFileDescriptor? = null
  private var name = ""
  private var form: MediaFormat? = null
  private var track = -1
  private var first = -1L
  private var turned = 0
  private var held = 0
  private var isNew = true
  private var tries = 0
  @Volatile private var isGoing = false
  /** Hold time that phone slept; none is added while recording keeps it awake. */
  private val slept = House.slept()

  private fun trouble(what: Any?) = House.tell(Event.TROUBLE, Notice.FILM_BROKE, "$what")

  /** Say what went wrong, end film, and let screen close it: film without pictures is none. */
  private fun fail(what: Any?) {
    trouble(what)
    drop()
    House.main.post { over(this) }
  }

  /** Turn stamp of clock that stops in sleep into one of `House.now`.
   *  One that lies ahead of that clock is of `House.now` already, as some phones give it. */
  private fun awake(at: Long): Long = if (at > System.nanoTime()) at else at + slept

  /** Open back camera, and show what it sees. */
  @SuppressLint("MissingPermission")
  fun open() = hand.post {
    try {
      val id = manager.cameraIdList.firstOrNull {
        manager.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) ==
          CameraMetadata.LENS_FACING_BACK
      }
      if (id == null) {
        House.tell(Event.TROUBLE, Notice.NO_CAMERA)
        House.main.post { over(this) }
        return@post
      }
      facts = manager.getCameraCharacteristics(id)
      House.tell(Event.WIDENABLE, if (zooms().lower < 0.95f) 1 else 0)
      manager.openCamera(id, hands, object : CameraDevice.StateCallback() {
        override fun onOpened(device: CameraDevice) {
          if (isClosed) device.close() else { camera = device; begin() }
        }
        override fun onDisconnected(device: CameraDevice) = lose(device, "taken away")
        override fun onError(device: CameraDevice, error: Int) = lose(device, error)
        /** Save what was filmed until camera went; one that was let go already is no news. */
        private fun lose(device: CameraDevice, why: Any) {
          device.close()
          camera = null
          if (isClosed) return
          trouble(why)
          finish()
          House.main.post { over(this@Film) }
        }
      })
    } catch (error: Exception) { fail(error) }
  }

  /** Give least and most zoom; below 1 stands for wide lens. */
  private fun zooms(): Range<Float> = (if (Build.VERSION.SDK_INT < 30) null
    else facts?.get(CameraCharacteristics.CONTROL_ZOOM_RATIO_RANGE)) ?: Range(1f, 1f)

  fun widen(isWide: Boolean) = hand.post {
    zoom = if (isWide) zooms().lower else 1f
    repeat()
  }

  /** Lay camera on screen, and on encoder too where one runs. */
  private fun begin() {
    val device = camera ?: return
    try {
      session?.close()
      session = null
      picture.setDefaultBufferSize(1280, 720)
      val surface = shown ?: Surface(picture).also { shown = it }
      val outputs = listOfNotNull(surface, filmed).map { OutputConfiguration(it) }
      device.createCaptureSession(SessionConfiguration(
        SessionConfiguration.SESSION_REGULAR, outputs, hands,
        object : CameraCaptureSession.StateCallback() {
          override fun onConfigured(made: CameraCaptureSession) { session = made; repeat() }
          override fun onConfigureFailed(made: CameraCaptureSession) = fail("settings refused")
        }))
    } catch (error: Exception) { fail(error) }
  }

  /** Pick largest size that camera gives to encoder, of shape of screen and not past full HD. */
  private fun size(): Size = facts?.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
    ?.getOutputSizes(MediaCodec::class.java).orEmpty()
    .filter { it.width * 9 == it.height * 16 && it.width <= SIZE_MOST.width }
    .maxByOrNull { it.width } ?: SIZE_MOST

  /** Pick pace of pictures: 60 each second where light allows, and fewer in dark. */
  private fun pace(): Range<Int> {
    val its = facts ?: return Range(30, 30)
    val isQuick = try {
      its.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!
        .getOutputMinFrameDuration(MediaCodec::class.java, size()) <= 1_000_000_000L / 59
    } catch (error: Exception) { false }  // Size is unknown there, so slow pace stands.
    return its.get(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES).orEmpty()
      .filter { it.upper <= (if (isQuick) 60 else 30) && it.lower <= 30 }
      .maxByOrNull { it.upper * 100 + it.lower } ?: Range(30, 30)
  }

  private fun repeat() {
    val device = camera ?: return
    val its = session ?: return
    try {
      val wish = device.createCaptureRequest(CameraDevice.TEMPLATE_RECORD)
      listOfNotNull(shown, filmed).forEach { wish.addTarget(it) }
      wish.set(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, pace())
      wish.set(CaptureRequest.CONTROL_VIDEO_STABILIZATION_MODE,
        CaptureRequest.CONTROL_VIDEO_STABILIZATION_MODE_OFF)
      wish.set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_VIDEO)
      if (Build.VERSION.SDK_INT >= 30) wish.set(CaptureRequest.CONTROL_ZOOM_RATIO, zoom)
      its.setRepeatingRequest(wish.build(), taken, hand)
    } catch (error: Exception) { fail(error) }
  }

  private val taken = object : CameraCaptureSession.CaptureCallback() {
    override fun onCaptureCompleted(
      session: CameraCaptureSession, wish: CaptureRequest, result: TotalCaptureResult
    ) {
      val stamp = result.get(CaptureResult.SENSOR_TIMESTAMP) ?: return
      val isAwake = facts?.get(CameraCharacteristics.SENSOR_INFO_TIMESTAMP_SOURCE) ==
        CameraMetadata.SENSOR_INFO_TIMESTAMP_SOURCE_REALTIME
      if (isGoing) tell(result)
      if (isGoing) Core.shoot(if (isAwake) stamp else awake(stamp),
        result.get(CaptureResult.SENSOR_EXPOSURE_TIME) ?: 0,
        result.get(CaptureResult.SENSOR_ROLLING_SHUTTER_SKEW) ?: 0,
        result.get(CaptureResult.LENS_FOCAL_LENGTH) ?: 0f,
        result.get(CaptureResult.LENS_FOCUS_DISTANCE) ?: 0f, zoomed(result),
        result.get(CaptureResult.LENS_INTRINSIC_CALIBRATION) ?: FloatArray(0))
    }
  }

  /** Give zoom of this picture, since lens follows wish some pictures later. */
  private fun zoomed(result: TotalCaptureResult): Float = (if (Build.VERSION.SDK_INT < 30) null
    else result.get(CaptureResult.CONTROL_ZOOM_RATIO)) ?: zoom

  /** Tell how lens bends and where it sits, once in each film for each lens that takes pictures. */
  private fun tell(result: TotalCaptureResult) {
    val lens = result.get(CaptureResult.LENS_FOCAL_LENGTH) ?: return
    if (Build.VERSION.SDK_INT < 28 || !lenses.add(lens)) return
    val from = facts?.get(CameraCharacteristics.LENS_POSE_REFERENCE)
    val place = result.get(CaptureResult.LENS_POSE_TRANSLATION)
    listOf(
      "bends of lens $lens" to result.get(CaptureResult.LENS_DISTORTION)?.joinToString(),
      "place of lens $lens" to place?.let { "$from, ${it.joinToString()}" },
      "turn of lens $lens" to result.get(CaptureResult.LENS_POSE_ROTATION)?.joinToString(),
      "mending of lens $lens" to result.get(CaptureResult.DISTORTION_CORRECTION_MODE)
    ).forEach { (name, value) -> House.tell(Event.FACT, text = "$name\n$value") }
  }

  /** Film from now on, held as phone is held; camera that still opens begins once it is there. */
  fun start(degrees: Int) { hand.post {
    if (isGoing || isClosed) return@post
    if (camera == null) {
      if (tries++ < TRIES) hand.postDelayed({ start(degrees) }, 100) else fail("not open")
      return@post
    }
    try {
      val sensor = facts?.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 90
      held = degrees
      turned = (sensor + degrees) % 360
      track = -1
      isNew = true
      form = null
      encoder = encoder().also {
        filmed = it.createInputSurface()
        it.start()
      }
      isGoing = true
      House.tell(Event.FILMING, 1)
      lenses.clear()
      tell(sensor)
      begin()
    } catch (error: Exception) { fail(error) }
  } }

  /** Tell what camera says of itself, which reader needs to know its lens. */
  private fun tell(sensor: Int) = listOf(
    "film size" to size(), "film pace" to pace(), "sensor turned" to sensor,
    "sensor size in mm" to facts?.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE),
    "sensor points" to facts?.get(CameraCharacteristics.SENSOR_INFO_ACTIVE_ARRAY_SIZE),
    "clock of camera" to facts?.get(CameraCharacteristics.SENSOR_INFO_TIMESTAMP_SOURCE),
    "lens" to facts?.get(CameraCharacteristics.LENS_INTRINSIC_CALIBRATION)?.joinToString(),
    "zooms" to zooms()
  ).forEach { (name, value) -> House.tell(Event.FACT, text = "$name\n$value") }

  /** Make encoder: newer form where phone has one, since it needs half room, and older one else. */
  private fun encoder(): MediaCodec {
    var last: Exception? = null
    val size = size()
    for ((kind, bits) in listOf(
      MediaFormat.MIMETYPE_VIDEO_HEVC to 10_000_000, MediaFormat.MIMETYPE_VIDEO_AVC to 16_000_000
    )) {
      var made: MediaCodec? = null
      try {
        val format = MediaFormat.createVideoFormat(kind, size.width, size.height)
        format.setInteger(MediaFormat.KEY_COLOR_FORMAT,
          MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
        format.setInteger(MediaFormat.KEY_BIT_RATE, bits)
        format.setInteger(MediaFormat.KEY_FRAME_RATE, pace().upper)
        format.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        made = MediaCodec.createEncoderByType(kind)
        made.setCallback(written, hand)
        made.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        return made
      } catch (error: Exception) { last = error; made?.release() }
    }
    throw last!!
  }

  private val written = object : MediaCodec.Callback() {
    override fun onInputBufferAvailable(codec: MediaCodec, index: Int) { }  // Camera fills surface.
    override fun onOutputFormatChanged(codec: MediaCodec, format: MediaFormat) { form = format }
    override fun onError(codec: MediaCodec, error: MediaCodec.CodecException) = fail(error)
    override fun onOutputBufferAvailable(
      codec: MediaCodec, index: Int, info: MediaCodec.BufferInfo
    ) = try {
      val isSetting = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
      if (!isSetting && info.size > 0 && form != null) {
        val isKey = info.flags and MediaCodec.BUFFER_FLAG_KEY_FRAME != 0
        val isDue = muxer == null || info.presentationTimeUs - first > MICROS_FILE
        if (isKey && isDue) roll(info.presentationTimeUs)
        muxer?.let {
          val along = info.presentationTimeUs - first
          Core.picture(awake(info.presentationTimeUs * 1000), along, info.size)
          info.presentationTimeUs = along
          it.writeSampleData(track, codec.getOutputBuffer(index)!!, info)
        }
      }
      codec.releaseOutputBuffer(index, false)
      if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) drop()
      Unit
    } catch (error: Exception) { fail(error) }
  }

  /** Open next file of film. */
  private fun roll(at: Long) {
    shut()
    val keeper = Keeper.now ?: return
    name = String(Core.film(isNew, turned, held))
    if (name.isEmpty()) return
    isNew = false
    file = keeper.openFile(name, Codes.KIND_FILM)
    muxer = MediaMuxer(file!!.fileDescriptor, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4).apply {
      setOrientationHint(turned)
      track = addTrack(form!!)
      start()
    }
    first = at
  }

  /** Close file that film goes to now. */
  private fun shut() {
    val its = muxer ?: return
    muxer = null
    try { its.stop(); its.release(); file?.close() } catch (error: Exception) { trouble(error) }
    Keeper.now?.show(name)
  }

  /** Ask encoder for its last pictures; file closes once they are written. */
  private fun finish() {
    if (!isGoing) return
    isGoing = false
    try { session?.stopRepeating() } catch (error: Exception) { }  // Camera that is gone has ended.
    try { encoder?.signalEndOfInputStream() }
    catch (error: Exception) { trouble(error); drop() }
  }

  private fun drop() {
    isGoing = false
    shut()
    encoder?.release()
    filmed?.release()
    encoder = null
    filmed = null
    House.tell(Event.FILMING, 0)
    House.turn()
  }

  /** Let camera go; film that runs is closed first, which core waits for. */
  fun close() { hand.post {
    isClosed = true
    if (isGoing) finish()
    leave(TRIES_END)
  } }

  private fun leave(tries: Int) {
    if (encoder != null && tries > 0) { hand.postDelayed({ leave(tries - 1) }, 100); return }
    if (encoder != null) drop()  // File that nobody ends has no index, and no player opens it.
    camera?.close()
    camera = null
    shown?.release()
    picture.release()
    thread.quitSafely()
  }
}
