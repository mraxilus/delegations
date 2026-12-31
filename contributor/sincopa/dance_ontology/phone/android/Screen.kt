// Show page of app, and what camera sees above it; not Nim because Android builds each screen of
//   app out of class, and asks person for leave through it.
// Page runs in view of browser, and talks to core alone. So this holds no words, and knows nothing
//   of what page asks.
// Page that nobody sees asks nothing: its timers stand still until somebody looks again.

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
  private val opening = Runnable { openPage() }
  /** Say whether somebody can see app now. */
  private var isShown = false
  private var film: Film? = null
  private var degrees = 0
  /** Runs once person answered what phone asked. */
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
    need(basics()) { House.radio.look() }
  }

  /** Open page; one that breaks is opened anew while somebody looks, and recording goes on. */
  @SuppressLint("SetJavaScriptEnabled", "AddJavascriptInterface")
  private fun openPage() {
    if (page != null) return
    page = WebView(this).apply {
      settings.javaScriptEnabled = true
      addJavascriptInterface(Phone(), "phone")
      setBackgroundColor(Color.TRANSPARENT)
      webViewClient = object : WebViewClient() {
        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
          closePage()
          if (isShown) House.main.postDelayed(opening, MS_ANEW)
          return true
        }
      }
      loadUrl("file:///android_asset/phone.html")
    }
    book.addView(page)
  }

  private fun closePage() {
    book.removeAllViews()
    page?.destroy()  // It is off screen now.
    page = null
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
      Duty.SERVE -> need(basics()) { if (Core.isPlaced()) askPlace() else record() }
      Duty.FILM -> need(listOf(Manifest.permission.CAMERA)) { openFilm() }
      Duty.CUT -> closeFilm()
      Duty.WIDEN -> film?.widen(true)
      Duty.NARROW -> film?.widen(false)
      Duty.COPY -> getSystemService(ClipboardManager::class.java)
        .setPrimaryClip(ClipData.newPlainText(House.say(Message.RECORDER), text))
    }
  }

  private fun record() { startForegroundService(Intent(this, Keeper::class.java)) }

  /** Ask for place, near or exact, and record with it or without. */
  private fun askPlace() {
    fun isMissing() = missing(PLACES).size == PLACES.size
    if (!isMissing()) { record(); return }
    ask(PLACES) {
      if (isMissing()) House.tell(Event.UNPLACED)
      record()
    }
  }


  // Film.

  private fun openFilm() {
    if (stage.childCount > 0) return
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
        // Film that broke goes from screen, so that person can start next one.
        film = Film(getSystemService(CameraManager::class.java), picture) {
          if (film === it) closeFilm()
        }.apply {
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

  private companion object {
    const val MS_ANEW = 2000L  // Browser that breaks for good then leaves processor to bands.
    val PLACES = listOf(
      Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION)
  }

  /** Name each leave without which nothing is recorded, and one for notice, which can lack. */
  private fun basics(): List<String> = listOf(Manifest.permission.RECORD_AUDIO) +
    House.LEAVES_RADIO + (if (Build.VERSION.SDK_INT >= 33)
      listOf(Manifest.permission.POST_NOTIFICATIONS) else emptyList())

  private fun missing(names: List<String>): List<String> =
    names.filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }

  /** Ask for each leave that is missing, and go on once person answered, whatever that was. */
  private fun ask(names: List<String>, then: () -> Unit) {
    val missing = missing(names)
    if (missing.isEmpty()) { then(); return }
    this.then = then
    requestPermissions(missing.toTypedArray(), 1)
  }

  /** Go on once each leave is there, and tell core which one is not.
   *  Question that Android cut short gives no answer, so only what phone holds now counts. */
  private fun need(names: List<String>, then: () -> Unit) = ask(names) {
    val refused = missing(names).firstOrNull { it != Manifest.permission.POST_NOTIFICATIONS }
    if (refused == null) then()
    else House.tell(Event.DENIED, text = refused.substringAfterLast('.'))
  }

  override fun onRequestPermissionsResult(code: Int, names: Array<String>, answers: IntArray) {
    val next = then
    then = null
    next?.invoke()
    House.turn()
  }


  // Life.

  override fun onStart() {
    super.onStart()
    House.screen = this
    isShown = true
    openPage()
    page?.onResume()
    page?.resumeTimers()
    turning.enable()
    House.radio.look()
  }

  override fun onStop() {
    super.onStop()
    isShown = false
    House.main.removeCallbacks(opening)
    page?.onPause()
    page?.pauseTimers()  // `onPause` alone lets page run on, and ask core all night.
    turning.disable()
    if (!isChangingConfigurations) closeFilm()  // Android lets no app film unseen.
    Thread { Core.store(House.now()) }.start()  // Settings and log go to disk, night or none.
  }

  override fun onDestroy() {
    if (House.screen === this) House.screen = null
    closePage()
    super.onDestroy()
  }
}
