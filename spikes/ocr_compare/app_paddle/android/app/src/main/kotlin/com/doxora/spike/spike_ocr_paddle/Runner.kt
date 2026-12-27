package com.doxora.spike.spike_ocr_paddle

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Debug
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/** What an engine gives back for one page. [extra] is added to the page record as it is. */
class PageOut(val text: String, val extra: JSONObject = JSONObject())

interface Engine {
    /** Loads what every run needs (a model that is used by every page). */
    fun init(opts: JSONObject)

    /** Reads one page. [lang] is the engine's own notion of the language set. */
    fun recognize(bitmap: Bitmap, lang: String): PageOut

    fun close()
}

/** Samples the process's PSS (the memory the person's phone really spends on it). */
class MemSampler : Thread() {
    @Volatile var peakKb = 0
    @Volatile private var stop = false
    private val info = Debug.MemoryInfo()

    override fun run() {
        while (!stop) {
            Debug.getMemoryInfo(info)
            if (info.totalPss > peakKb) peakKb = info.totalPss
            try { sleep(60) } catch (_: InterruptedException) { }
        }
    }

    fun end() { stop = true; interrupt() }
}

fun pssKb(): Int {
    val info = Debug.MemoryInfo()
    Debug.getMemoryInfo(info)
    return info.totalPss
}

/**
 * Runs a plan: `plan_<id>.json` in the app's external files folder, pictures in `corpus/`.
 * Writes `results/<id>.jsonl` (one JSON per line) and `results/<id>.done`.
 */
class Runner(private val ctx: Context, private val engine: Engine) {
    private val root: File = ctx.getExternalFilesDir(null)!!

    fun run(planName: String) {
        val plan = JSONObject(File(root, planName).readText())
        val id = plan.getString("id")
        val out = File(root, "results").apply { mkdirs() }
        val log = File(out, "$id.jsonl")
        log.writeText("")
        File(out, "$id.done").delete()
        fun emit(o: JSONObject) { log.appendText(o.toString() + "\n") }
        try {
            val sampler = MemSampler().also { it.start() }
            val before = pssKb()
            val t0 = System.nanoTime()
            engine.init(plan.optJSONObject("opts") ?: JSONObject())
            val initMs = (System.nanoTime() - t0) / 1_000_000
            emit(JSONObject().put("type", "init").put("initMs", initMs)
                .put("pssBeforeKb", before).put("pssAfterInitKb", pssKb()).put("peakKb", sampler.peakKb))
            val items = plan.getJSONArray("items")
            val total0 = System.nanoTime()
            for (i in 0 until items.length()) {
                val item = items.getJSONObject(i)
                val page = item.getString("page")
                val lang = item.getString("lang")
                // The pictures are pushed flat into the app's own folder (a folder made by adb
                // belongs to the shell user and the app cannot read it).
                val file = File(root, "c_$page.jpg")
                check(file.canRead()) { "cannot read ${file.path}" }
                val d0 = System.nanoTime()
                val bmp = BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply {
                    inPreferredConfig = Bitmap.Config.ARGB_8888
                }) ?: error("cannot decode ${file.path}")
                val decodeMs = (System.nanoTime() - d0) / 1_000_000
                val pssBefore = pssKb()
                sampler.peakKb = pssBefore
                val r0 = System.nanoTime()
                val res = engine.recognize(bmp, lang)
                val ms = (System.nanoTime() - r0) / 1_000_000
                val rec = JSONObject().put("type", "page").put("page", page).put("lang", lang)
                    .put("w", bmp.width).put("h", bmp.height)
                    .put("decodeMs", decodeMs).put("ms", ms)
                    .put("pssBeforeKb", pssBefore).put("peakKb", sampler.peakKb).put("pssAfterKb", pssKb())
                    .put("text", res.text)
                val keys = res.extra.keys()
                while (keys.hasNext()) { val k = keys.next(); rec.put(k, res.extra.get(k)) }
                emit(rec)
                bmp.recycle()
                Log.i(TAG, "$id $page [$lang] ${ms}ms peak=${sampler.peakKb}KB")
            }
            emit(JSONObject().put("type", "end").put("totalMs", (System.nanoTime() - total0) / 1_000_000)
                .put("pssEndKb", pssKb()))
            sampler.end()
        } catch (e: Throwable) {
            Log.e(TAG, "run failed", e)
            emit(JSONObject().put("type", "error").put("message", e.toString()))
        } finally {
            engine.close()
            File(out, "$id.done").writeText("done")
        }
    }

    companion object { const val TAG = "OCRSPIKE" }
}
