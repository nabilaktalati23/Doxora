package com.doxora.spike.spike_ocr_tess

import android.content.Context
import android.graphics.Bitmap
import com.googlecode.tesseract.android.TessBaseAPI
import org.json.JSONObject
import java.io.File

/**
 * Tesseract 5.5.1 (Tesseract4Android 4.9.0). The language data is either the `fast`
 * models bundled in the APK assets (copied once to the app's private folder) or the
 * `best` models pushed to the external files folder (to compare accuracy and size).
 */
class TessEngine(private val ctx: Context) : Engine {
    private val apis = HashMap<String, TessBaseAPI>()
    private lateinit var dataDir: File
    private var pageSegMode = TessBaseAPI.PageSegMode.PSM_AUTO

    override fun init(opts: JSONObject) {
        val dataset = opts.optString("dataset", "fast")
        pageSegMode = opts.optInt("psm", TessBaseAPI.PageSegMode.PSM_AUTO)
        if (dataset == "fast") {
            dataDir = File(ctx.filesDir, "tess_fast")
            val tessdata = File(dataDir, "tessdata").apply { mkdirs() }
            for (name in ctx.assets.list("tessdata_fast") ?: emptyArray()) {
                val target = File(tessdata, name)
                if (!target.exists()) {
                    ctx.assets.open("tessdata_fast/$name").use { i -> target.outputStream().use { o -> i.copyTo(o) } }
                }
            }
        } else {
            // The other models are pushed flat as `<dataset>_<lang>.traineddata` into the external
            // files folder and copied into the app's private folder, where Tesseract reads them.
            dataDir = File(ctx.filesDir, "tess_$dataset")
            val tessdata = File(dataDir, "tessdata").apply { mkdirs() }
            val external = ctx.getExternalFilesDir(null)!!
            for (f in external.listFiles { x -> x.name.startsWith("${dataset}_") && x.name.endsWith(".traineddata") } ?: emptyArray()) {
                val target = File(tessdata, f.name.removePrefix("${dataset}_"))
                if (!target.exists() || target.length() != f.length()) f.copyTo(target, overwrite = true)
            }
        }
    }

    private fun api(lang: String): Pair<TessBaseAPI, Long> {
        apis[lang]?.let { return it to 0L }
        val t0 = System.nanoTime()
        val api = TessBaseAPI()
        check(api.init(dataDir.path, lang)) { "Tesseract did not start for $lang" }
        api.pageSegMode = pageSegMode
        apis[lang] = api
        return api to (System.nanoTime() - t0) / 1_000_000
    }

    override fun recognize(bitmap: Bitmap, lang: String): PageOut {
        val (api, loadMs) = api(lang)
        api.setImage(bitmap)
        val t0 = System.nanoTime()
        val text = api.utF8Text ?: ""
        val recognizeMs = (System.nanoTime() - t0) / 1_000_000
        val h0 = System.nanoTime()
        val hocr = api.getHOCRText(0) ?: ""
        val hocrMs = (System.nanoTime() - h0) / 1_000_000
        val meanConf = api.meanConfidence()
        api.clear()
        return PageOut(
            text,
            JSONObject().put("langLoadMs", loadMs).put("recognizeMs", recognizeMs)
                .put("hocrMs", hocrMs).put("meanConf", meanConf).put("hocr", hocr),
        )
    }

    override fun close() {
        apis.values.forEach { it.recycle() }
        apis.clear()
    }
}
