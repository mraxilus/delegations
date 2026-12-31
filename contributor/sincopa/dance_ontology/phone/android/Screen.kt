// Show page of app, and what camera sees above it; not Nim because Android builds each screen of
//   app out of class, and asks person for leave through it.
// Page runs in view of browser, and talks to core alone. So this holds no words, and knows nothing
//   of what page asks.

package dance

import android.Manifest
import android.annotation.SuppressLint
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.SurfaceTexture
import android.hardware.camera2.CameraManager
import android.os.*
import android.view.*
import android.webkit.*
import android.widget.*

class Screen : Activity() {
  private lateinit var stage: FrameLayout
  private lateinit var book: FrameLayout
  private var page: WebView? = null
  private var film: Film? = null
  private var degrees = 0
  /** Runs once person gave leave. */
  private var then: (() -> Unit)? = null
  private lateinit var turning: OrientationEventListener

  override fun onCreate(state: Bundle?) {
    super.onCreate(state)
    requestWindowFeature(Window.FEATURE_NO_TITLE)
    House.open(this)
    stage = FrameLayout(this).apply { setBackgroundColor(Color.BLACK); visibility = View.GONE }
    book = FrameLayout(this)
    val full = ViewGroup.LayoutParams.MATCH_PARENT
    setContentView(LinearLayout(this).apply {
      orientation = LinearLayout.VERTICAL
      fitsSystemWindows = true
      addView(stage, LinearLayout.LayoutParams(full, 0, 1f))
      addView(book, LinearLayout.LayoutParams(full, 0, 1f))
    })
    turning = object : OrientationEventListener(this) {
      override fun onOrientationChanged(at: Int) {
        if (at != ORIENTATION_UNKNOWN) degrees = (at + 45) / 90 * 90 % 360
      }
    }
    openPage()
    allow(basics()) { House.radio.look() }
  }

  /** Open page; one that breaks is opened anew, and recording never notices. */
  @SuppressLint("SetJavaScriptEnabled", "AddJavascriptInterface")
  private fun openPage() {
    book.removeAllViews()
    page = WebView(this).apply {
      settings.javaScriptEnabled = true
      addJavascriptInterface(Phone(), "phone")
      setBackgroundColor(Color.TRANSPARENT)
      webViewClient = object : WebViewClient() {
        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
          openPage()
          view.destroy()  // It is off screen now.
          return true
        }
      }
      loadUrl("file:///android_asset/phone.html")
    }
    book.addView(page)
  }

  /** Pass what page asks to core, one letter for each byte, as `talks` lays it; browser calls this
   *  on thread of its own. */
  class Phone {
    @JavascriptInterface fun ask(line: String): String {
      val answer = Core.ask(House.now(), ByteArray(line.length) { line[it].code.toByte() })
      House.turn()
      return String(CharArray(answer.size) { (256 + (answer[it].toInt() and 255)).toChar() })
    }
  }

  /** Do what core asks of screen. */
  fun serve(duty: Int, text: String) {
    when (duty) {
      Duty.SERVE -> allow(basics()) {
        // Person who said no once is asked no more.
        val isAsked = Core.isPlaced() && places().none { shouldShowRequestPermissionRationale(it) }
        if (isAsked) allow(places(), isNeeded = false) { record() } else record()
      }
      Duty.FILM -> allow(listOf(Manifest.permission.CAMERA)) { openFilm() }
      Duty.CUT -> closeFilm()
      Duty.WIDEN -> film?.widen(true)
      Duty.NARROW -> film?.widen(false)
      Duty.COPY -> getSystemService(ClipboardManager::class.java)
        .setPrimaryClip(ClipData.newPlainText(House.say(Message.RECORDER), text))
    }
  }

  private fun record() { startForegroundService(Intent(this, Keeper::class.java)) }


  // Film.

  private fun openFilm() {
    if (film != null) return
    stage.visibility = View.VISIBLE
    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    setShowWhenLocked(true)  // Whoever takes phone to film needs no code.
    val view = object : TextureView(this) {
      override fun onMeasure(width: Int, height: Int) {  // Picture stands upright, 9 to 16.
        val (wide, high) = MeasureSpec.getSize(width) to MeasureSpec.getSize(height)
        if (wide * 16 > high * 9) setMeasuredDimension(high * 9 / 16, high)
        else setMeasuredDimension(wide, wide * 16 / 9)
      }
    }
    view.surfaceTextureListener = object : TextureView.SurfaceTextureListener {
      override fun onSurfaceTextureAvailable(picture: SurfaceTexture, width: Int, height: Int) {
        film = Film(getSystemService(CameraManager::class.java), picture).apply {
          open()
          start(degrees)
        }
      }
      override fun onSurfaceTextureSizeChanged(picture: SurfaceTexture, width: Int, height: Int) { }
      override fun onSurfaceTextureDestroyed(picture: SurfaceTexture) = false  // Film lets it go.
      override fun onSurfaceTextureUpdated(picture: SurfaceTexture) { }
    }
    val fit = ViewGroup.LayoutParams.WRAP_CONTENT
    stage.addView(view, FrameLayout.LayoutParams(fit, fit, Gravity.CENTER))
  }

  /** End film, whose last pictures still go to its file. */
  fun closeFilm() {
    film?.close()
    film = null
    stage.removeAllViews()
    stage.visibility = View.GONE
    setShowWhenLocked(false)
    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
  }


  // Leave of person.

  private fun basics(): List<String> = listOf(Manifest.permission.RECORD_AUDIO) +
    (if (Build.VERSION.SDK_INT >= 31)
      listOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
    else listOf(Manifest.permission.ACCESS_FINE_LOCATION)) +
    (if (Build.VERSION.SDK_INT >= 33) listOf(Manifest.permission.POST_NOTIFICATIONS)
    else emptyList())

  private fun places() = listOf(
    Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION)

  private var isNeeded = true

  /** Ask for leave that is missing, and go on once it is there, or where it is not needed. */
  private fun allow(names: List<String>, isNeeded: Boolean = true, then: () -> Unit) {
    val missing = names.filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
    if (missing.isEmpty()) { then(); return }
    this.then = then
    this.isNeeded = isNeeded
    requestPermissions(missing.toTypedArray(), 1)
  }

  override fun onRequestPermissionsResult(code: Int, names: Array<String>, answers: IntArray) {
    val next = then
    then = null
    val refused = names.indices.map { names[it] to answers[it] }.firstOrNull { (name, answer) ->
      answer != PackageManager.PERMISSION_GRANTED && isNeeded &&
        name != Manifest.permission.POST_NOTIFICATIONS  // Recording runs without notice.
    }
    if (refused == null) next?.invoke()
    else House.tell(Event.DENIED, text = refused.first.substringAfterLast('.'))
    House.turn()
  }


  // Life.

  override fun onStart() {
    super.onStart()
    House.screen = this
    page?.onResume()
    turning.enable()
    House.radio.look()
  }

  override fun onStop() {
    super.onStop()
    page?.onPause()  // Page that nobody sees asks for nothing, and core records on.
    turning.disable()
    if (!isChangingConfigurations) closeFilm()  // Android lets no app film unseen.
    Thread { Core.store(House.now()) }.start()  // Settings and log go to disk, night or none.
  }

  override fun onDestroy() {
    if (House.screen === this) House.screen = null
    super.onDestroy()
  }
}
