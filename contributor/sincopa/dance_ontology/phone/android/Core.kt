// Reach core of app, which is library that Nim makes; not Nim because Java loads library by class
//   of its own, and calls each routine of it by name of that class.
// Nothing is decided here: `phone/bridge.nim` says what each call means, under same name.

package dance

/** Name each routine of library, and load it as first one is called. */
object Core {
  init { System.loadLibrary("dance") }

  @JvmStatic external fun open(
    at: Long, folder: ByteArray, program: ByteArray, number: Int, millis: Long, offset: Long
  )
  @JvmStatic external fun tell(
    at: Long, event: Int, address: ByteArray, thing: Int, number: Int, bytes: ByteArray
  )
  @JvmStatic external fun next(at: Long): ByteArray
  @JvmStatic external fun isBusy(): Boolean
  @JvmStatic external fun ask(at: Long, line: ByteArray): ByteArray
  @JvmStatic external fun say(message: Int): ByteArray
  @JvmStatic external fun begin(at: Long, millis: Long, offset: Long)
  @JvmStatic external fun listen()
  @JvmStatic external fun hush()
  @JvmStatic external fun hear(samples: ShortArray, count: Int)
  @JvmStatic external fun stamp(at: Long, count: Long)
  @JvmStatic external fun feel(at: Long, gauge: Int, values: FloatArray)
  @JvmStatic external fun locate(
    at: Long, latitude: Double, longitude: Double, within: Float, teller: ByteArray
  )
  @JvmStatic external fun isPlaced(): Boolean
  @JvmStatic external fun film(isNew: Boolean, turn: Int, held: Int): ByteArray
  @JvmStatic external fun picture(at: Long, along: Long, bytes: Int)
  @JvmStatic external fun shoot(
    at: Long, exposure: Long, skew: Long, focal: Float, focus: Float, zoom: Float, lens: FloatArray
  )
  @JvmStatic external fun due(): ByteArray
  @JvmStatic external fun opened(name: ByteArray, handle: Int)
  @JvmStatic external fun store(at: Long): ByteArray
  @JvmStatic external fun broke(at: Long, text: ByteArray)
}
