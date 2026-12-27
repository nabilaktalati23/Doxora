package com.doxora.app

import android.app.Activity
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import com.googlecode.leptonica.android.AdaptiveMap
import com.googlecode.leptonica.android.Binarize
import com.googlecode.leptonica.android.Enhance
import com.googlecode.leptonica.android.Pix
import com.googlecode.leptonica.android.ReadFile
import com.googlecode.leptonica.android.Scale
import com.googlecode.leptonica.android.Skew
import com.googlecode.leptonica.android.WriteFile
import com.googlecode.tesseract.android.TessBaseAPI
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Tesseract 5 (Tesseract4Android) for the text reading of Phase 9. The language
 * data (Arabic `best`, Turkish and English `fast`) is in the APK assets and is
 * copied once to the app's private folder, where Tesseract reads it. Nothing
 * here touches the network: a page is read on the phone and stays there (the
 * INTERNET permission of the app is for the Document Assistant alone).
 *
 * One page is read at a time, on one background thread. Dart sends the page as
 * 8-bit grey pixels and gets the text and the mean confidence back.
 *
 * With `layout` the page is read the way the layout study settled on (a page
 * photographed askew is straightened first, the page's resolution is told to the
 * engine, its noise filter that drops whole lines of Arabic is off), and the reply
 * also carries the engine's hOCR (where every word stands) and a second reading of
 * the foot of the page, which the engine's own analysis often leaves out (a lone
 * page number). With `noLatin` the Latin letters are forbidden for that reading:
 * Dart asks for it a second time on an Arabic page where the engine wrote Latin
 * letters for Arabic words. Without `layout` nothing changes: the measurements of
 * earlier phases stay comparable.
 *
 * Cancelling answers the waiting call at once with `cancelled`, so the screen is
 * free without waiting for Tesseract (its `stop()` ends a page only when the
 * page is done). The page still being read is stopped, its result is thrown
 * away, and the engine is dropped when it ends; a new read waits in the same
 * queue behind it, so it never shares the engine with it.
 */
class OcrChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    /** One call of `recognize`. It is answered once, by whoever comes first. */
    private inner class Job(private val result: MethodChannel.Result) {
        private val answered = AtomicBoolean(false)
        @Volatile var cancelled = false
        @Volatile var running = false
        @Volatile var finished = false

        fun success(value: Map<String, Any>) = answer { it.success(value) }

        fun error(code: String, message: String?) = answer { it.error(code, message, null) }

        private fun answer(send: (MethodChannel.Result) -> Unit) {
            if (answered.compareAndSet(false, true)) main.post { send(result) }
        }
    }

    @Volatile private var api: TessBaseAPI? = null
    @Volatile private var current: Job? = null
    private var loadedLanguages: String? = null

    init {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "recognize" -> {
                    val gray = call.argument<ByteArray>("gray")
                    val width = call.argument<Int>("width")
                    val height = call.argument<Int>("height")
                    val languages = call.argument<String>("languages")
                    if (gray == null || width == null || height == null || languages == null ||
                        !LANGUAGES.matches(languages) || gray.size < width * height
                    ) {
                        result.error("bad_args", "Invalid recognise request", null)
                        return@setMethodCallHandler
                    }
                    // Optional settings for the measurements of the accuracy study
                    // (roadmap AC1). Without them the page is read exactly as before.
                    val tuning = Tuning(
                        psm = call.argument<Int>("psm") ?: DEFAULT_PSM,
                        scale = (call.argument<Double>("scale") ?: 1.0).toFloat(),
                        prep = call.argument<String>("prep") ?: "none",
                        layout = call.argument<Boolean>("layout") == true,
                        noLatin = call.argument<Boolean>("noLatin") == true,
                        dpi = call.argument<Int>("dpi") ?: 0,
                    )
                    if (!tuning.valid()) {
                        result.error("bad_args", "Invalid tuning", null)
                        return@setMethodCallHandler
                    }
                    val job = Job(result)
                    current = job
                    worker.execute { run(job, gray, width, height, languages, tuning) }
                }
                "cancel" -> {
                    val job = current
                    if (job != null && !job.finished) {
                        job.cancelled = true
                        // Stop Tesseract only if this very page is being read;
                        // a page still waiting in the queue is skipped later.
                        if (job.running) {
                            try {
                                api?.stop()
                            } catch (_: Throwable) {
                                // The page ended and the engine was let go of meanwhile.
                            }
                        }
                        job.error("cancelled", "Cancelled")
                    }
                    result.success(null)
                }
                "close" -> {
                    worker.execute { release() }
                    result.success(null)
                }
                "keepAwake" -> {
                    val on = call.argument<Boolean>("on") == true
                    if (on) {
                        activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** How a page is prepared and segmented before it is read. */
    private class Tuning(
        val psm: Int,
        val scale: Float,
        val prep: String,
        val layout: Boolean,
        val noLatin: Boolean,
        val dpi: Int,
    ) {
        val isDefault get() = psm == DEFAULT_PSM && scale == 1f && prep == "none" && !layout

        fun valid() = psm in PSMS && scale in 0.5f..3f && (dpi == 0 || dpi in 50..600) &&
            prep.split('+').all { it in PREP_STEPS }
    }

    private fun run(job: Job, gray: ByteArray, width: Int, height: Int, languages: String, tuning: Tuning) {
        if (job.cancelled) {
            // Cancelled while it waited: it never starts.
            job.finished = true
            return
        }
        job.running = true
        try {
            val out = recognize(job, gray, width, height, languages, tuning)
            job.finished = true
            if (job.cancelled) job.error("cancelled", "Cancelled") else job.success(out)
        } catch (e: Throwable) {
            job.finished = true
            job.error(if (job.cancelled) "cancelled" else "ocr_failed", e.javaClass.simpleName)
        }
    }

    private fun recognize(
        job: Job,
        gray: ByteArray,
        width: Int,
        height: Int,
        languages: String,
        tuning: Tuning,
    ): Map<String, Any> {
        val engine = engineFor(languages)
        engine.pageSegMode = tuning.psm
        // Set every time: the engine is kept between pages, and a page read for a
        // measurement must not inherit what a page read for the app set.
        // The resolution is told only when it is true (a PDF page drawn at a known scale).
        engine.setVariable("user_defined_dpi", if (tuning.layout && tuning.dpi > 0) tuning.dpi.toString() else "0")
        engine.setVariable("textord_noise_rejrows", if (tuning.layout) "0" else "1")
        engine.setVariable("tessedit_char_blacklist", if (tuning.noLatin) LATIN_LETTERS else "")
        var prepared: Pix? = null
        try {
            // The bytes the foot of the page is cut from: the page as the engine sees it.
            var page = gray
            if (tuning.isDefault) {
                engine.setImage(gray, width, height, 1, width)
            } else {
                prepared = prepare(gray, width, height, tuning)
                engine.setImage(prepared)
                if (tuning.layout) {
                    val bytes = WriteFile.writeBytes8(prepared)
                    if (bytes != null && bytes.size >= width * height) page = bytes
                }
            }
            val text = engine.utF8Text ?: ""
            if (job.cancelled) throw InterruptedException("cancelled")
            val confidence = engine.meanConfidence()
            val out = mutableMapOf<String, Any>("text" to text, "confidence" to confidence)
            if (tuning.layout) {
                out["hocr"] = engine.getHOCRText(0) ?: ""
                if (job.cancelled) throw InterruptedException("cancelled")
                val top = Math.round(height * MARGIN_START).toInt()
                // The reading with the Latin letters forbidden is only compared with the
                // first one word by word: it needs no foot of the page.
                val strip = if (tuning.noLatin) null else readFoot(engine, page, width, height, top)
                if (strip != null) {
                    out["marginHocr"] = strip
                    out["marginTop"] = top
                }
            }
            return out
        } catch (e: Throwable) {
            // After a stop or a failure the engine is not trusted again.
            release()
            throw e
        } finally {
            api?.clear()
            prepared?.recycle()
        }
    }

    /**
     * The foot of the page (the rows from [top] down) read alone, as a block, and
     * returned as hOCR with its boxes relative to the cut; null if nothing came.
     */
    private fun readFoot(
        engine: TessBaseAPI,
        page: ByteArray,
        width: Int,
        height: Int,
        top: Int,
    ): String? {
        val rows = height - top
        if (rows < MIN_STRIP_ROWS) return null
        val cut = page.copyOfRange(top * width, height * width)
        try {
            engine.clear()
            engine.pageSegMode = TessBaseAPI.PageSegMode.PSM_SINGLE_BLOCK
            engine.setImage(cut, width, rows, 1, width)
            val hocr = engine.getHOCRText(0)
            return if (hocr.isNullOrBlank()) null else hocr
        } finally {
            engine.pageSegMode = TessBaseAPI.PageSegMode.PSM_AUTO
        }
    }

    /** The picture of the page after the steps of [tuning]: the scale first, then each step in order. */
    private fun prepare(gray: ByteArray, width: Int, height: Int, tuning: Tuning): Pix {
        var pix = ReadFile.readBytes8(gray, width, height) ?: throw IllegalStateException("no picture")
        fun next(made: Pix?): Pix {
            val old = pix
            val fresh = made ?: throw IllegalStateException("a step failed")
            if (fresh !== old) old.recycle()
            return fresh
        }
        if (tuning.scale != 1f) pix = next(Scale.scale(pix, tuning.scale))
        // A page read for the app is straightened first if it is askew.
        val steps = (if (tuning.layout) listOf("deskew") else emptyList()) + tuning.prep.split('+')
        for (step in steps) {
            when (step) {
                "deskew" -> pix = next(straightened(pix))
                "bgnorm" -> pix = next(AdaptiveMap.backgroundNormMorph(pix))
                "otsu" -> pix = next(Binarize.otsuAdaptiveThreshold(pix))
                "sauvola" -> pix = next(Binarize.sauvolaBinarizeTiled(pix))
                "unsharp" -> pix = next(Enhance.unsharpMasking(pix))
                else -> {}
            }
        }
        return pix
    }

    /**
     * [pix] turned straight when it is clearly askew, else [pix] itself. The tilt must
     * be between 1 and 10 degrees and found with some confidence: a page whose lines
     * cannot be followed (a photograph of a table, a few words) gives no angle to
     * trust, and a turn always smooths the thin strokes a little.
     */
    private fun straightened(pix: Pix): Pix {
        val found = FloatArray(2)
        val turned = try {
            Skew.deskew(pix, found)
        } catch (_: RuntimeException) {
            return pix
        }
        val angle = Math.abs(found[0])
        return if (angle >= SKEW_MIN_DEGREES && angle <= SKEW_MAX_DEGREES && found[1] >= SKEW_MIN_CONFIDENCE) {
            turned
        } else {
            if (turned !== pix) turned.recycle()
            pix
        }
    }

    private fun engineFor(languages: String): TessBaseAPI {
        val current = api
        if (current != null && loadedLanguages == languages) return current
        release()
        val dataDir = File(activity.filesDir, "tess")
        val tessdata = File(dataDir, "tessdata").apply { mkdirs() }
        // The models are copied again after every install or update of the app
        // (the assets are compressed, so their size cannot be compared).
        val stamp = File(dataDir, "installed")
        val installed = activity.packageManager.getPackageInfo(activity.packageName, 0).lastUpdateTime.toString()
        val names = activity.assets.list("tessdata") ?: emptyArray()
        val upToDate = stamp.exists() && stamp.readText() == installed &&
            names.all { File(tessdata, it).exists() }
        if (!upToDate) {
            for (name in names) {
                val temp = File(tessdata, "$name.part")
                activity.assets.open("tessdata/$name").use { i ->
                    temp.outputStream().use { o -> i.copyTo(o) }
                }
                if (!temp.renameTo(File(tessdata, name))) throw IllegalStateException("model copy failed")
            }
            stamp.writeText(installed)
        }
        val created = TessBaseAPI()
        if (!created.init(dataDir.path, languages)) {
            created.recycle()
            throw IllegalStateException("Tesseract did not start")
        }
        created.pageSegMode = TessBaseAPI.PageSegMode.PSM_AUTO
        api = created
        loadedLanguages = languages
        return created
    }

    private fun release() {
        api?.recycle()
        api = null
        loadedLanguages = null
    }

    companion object {
        const val CHANNEL = "com.doxora.app/ocr"

        /** Tesseract's automatic page segmentation, what every page is read with. */
        private const val DEFAULT_PSM = 3

        /** The second reading covers the last 12 % of the page (same value as `MarginPass` in Dart). */
        private const val MARGIN_START = 0.88
        private const val MIN_STRIP_ROWS = 24

        /** A page is straightened only for a tilt in this range, found with this confidence. */
        private const val SKEW_MIN_DEGREES = 1.0f
        private const val SKEW_MAX_DEGREES = 10.0f
        private const val SKEW_MIN_CONFIDENCE = 15.0f

        /** The letters the engine may not write for the second reading of an Arabic page. */
        private const val LATIN_LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

        /** The segmentation modes and the preparation steps the measurements may ask for. */
        private val PSMS = setOf(3, 4, 6, 7, 11, 12)
        private val PREP_STEPS = setOf("none", "bgnorm", "otsu", "sauvola", "unsharp")

        /** One to three of the bundled languages, joined by `+`. */
        private val LANGUAGES = Regex("^(ara|tur|eng)(\\+(ara|tur|eng)){0,2}$")
    }
}
