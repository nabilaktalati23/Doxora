package com.doxora.spike.spike_ocr_paddle

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.content.Context
import android.graphics.Bitmap
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.nio.FloatBuffer
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * PaddleOCR PP-OCRv5 mobile (official ONNX exports) on ONNX Runtime: a text-line detector
 * (DB) and one recognizer (CTC) per script: Arabic (also reads Latin letters and digits) and
 * Latin (Turkish, English). The steps around the models are written here, as the product
 * would have to: DB post-processing, line crops, CTC decoding, the visual-to-logical order of
 * Arabic, reading order.
 *
 * `lang`: "ar" (Arabic recognizer), "latin" (Latin recognizer) or "auto" (both for every line,
 * the better score wins).
 */
class PaddleEngine(private val ctx: Context) : Engine {
    private val env = OrtEnvironment.getEnvironment()
    private val sessions = HashMap<String, OrtSession>()
    private val dicts = HashMap<String, List<String>>()
    private lateinit var dir: File
    private var threads = 4
    private var detLimit = 1600
    private var lowMem = false
    private var splitPx = 0

    private class Line(
        val cx: Float, val cy: Float, val len: Float, val thick: Float, val angle: Float,
        val score: Float,
    ) {
        var text = ""
        var conf = 0f
        var model = ""
    }

    override fun init(opts: JSONObject) {
        threads = opts.optInt("threads", 4)
        detLimit = opts.optInt("detLimit", 1600)
        lowMem = opts.optBoolean("lowMem", false)
        splitPx = opts.optInt("splitPx", 0)
        dir = File(ctx.filesDir, "paddle").apply { mkdirs() }
        for (name in ctx.assets.list("paddle") ?: emptyArray()) {
            val target = File(dir, name)
            if (!target.exists()) {
                ctx.assets.open("paddle/$name").use { i -> target.outputStream().use { o -> i.copyTo(o) } }
            }
        }
        session("det")
    }

    private fun session(key: String): OrtSession = sessions.getOrPut(key) {
        val o = OrtSession.SessionOptions()
        o.setIntraOpNumThreads(threads)
        if (lowMem) {
            // The recognizer sees a different width for every line: without this ORT keeps a memory
            // plan and an arena for each shape.
            o.setMemoryPatternOptimization(false)
            o.setCPUArenaAllocator(false)
        }
        env.createSession(File(dir, "$key.onnx").path, o)
    }

    private fun dict(key: String): List<String> = dicts.getOrPut(key) {
        File(dir, "dict_$key.txt").readLines(Charsets.UTF_8).filter { it.isNotEmpty() }
    }

    override fun recognize(bitmap: Bitmap, lang: String): PageOut {
        val t0 = System.nanoTime()
        val models = when (lang) { "ar" -> listOf("ar"); "latin" -> listOf("latin"); else -> listOf("ar", "latin") }
        var loadMs = 0L
        val l0 = System.nanoTime()
        models.forEach { session("rec_$it"); dict(it) }
        loadMs = (System.nanoTime() - l0) / 1_000_000
        val w = bitmap.width
        val h = bitmap.height
        val pixels = IntArray(w * h)
        bitmap.getPixels(pixels, 0, w, 0, 0, w, h)

        val d0 = System.nanoTime()
        val lines = detect(bitmap, w, h).toMutableList()
        val detMs = (System.nanoTime() - d0) / 1_000_000

        val r0 = System.nanoTime()
        for (line in lines) {
            var best: Triple<String, Float, String>? = null
            for (m in models) {
                val strip = crop(pixels, w, h, line) ?: continue
                val (text, conf) = recognizeLine(m, strip.first, strip.second)
                if (best == null || conf > best.second) best = Triple(text, conf, m)
            }
            if (best != null) { line.text = best.first; line.conf = best.second; line.model = best.third }
        }
        val recMs = (System.nanoTime() - r0) / 1_000_000

        val ordered = readingOrder(lines.filter { it.text.isNotBlank() }, rtl = lang == "ar")
        val text = ordered.joinToString("\n") { it.text }
        val arr = JSONArray()
        for (l in ordered) {
            arr.put(JSONObject().put("t", l.text).put("c", l.conf.toDouble()).put("m", l.model)
                .put("cx", l.cx.toDouble()).put("cy", l.cy.toDouble()).put("len", l.len.toDouble())
                .put("th", l.thick.toDouble()).put("a", l.angle.toDouble()))
        }
        return PageOut(
            text,
            JSONObject().put("langLoadMs", loadMs).put("detMs", detMs).put("recMs", recMs)
                .put("lines", arr).put("boxes", lines.size)
                .put("totalMs", (System.nanoTime() - t0) / 1_000_000),
        )
    }

    // ------------------------------------------------------------------ detection

    private fun detect(bitmap: Bitmap, w: Int, h: Int): List<Line> {
        val ratio = min(1f, detLimit.toFloat() / max(w, h))
        val nw = max(32, ((w * ratio) / 32f).roundToInt() * 32)
        val nh = max(32, ((h * ratio) / 32f).roundToInt() * 32)
        val scaled = Bitmap.createScaledBitmap(bitmap, nw, nh, true)
        val px = IntArray(nw * nh)
        scaled.getPixels(px, 0, nw, 0, 0, nw, nh)
        if (scaled !== bitmap) scaled.recycle()
        val input = FloatArray(3 * nw * nh)
        val mean = floatArrayOf(0.485f, 0.456f, 0.406f)
        val std = floatArrayOf(0.229f, 0.224f, 0.225f)
        val plane = nw * nh
        for (i in 0 until plane) {
            val c = px[i]
            // BGR order, as PaddleOCR feeds its detector.
            input[i] = ((c and 0xFF) / 255f - mean[0]) / std[0]
            input[plane + i] = (((c shr 8) and 0xFF) / 255f - mean[1]) / std[1]
            input[2 * plane + i] = (((c shr 16) and 0xFF) / 255f - mean[2]) / std[2]
        }
        val s = session("det")
        val tensor = OnnxTensor.createTensor(env, FloatBuffer.wrap(input), longArrayOf(1, 3, nh.toLong(), nw.toLong()))
        val prob = FloatArray(plane)
        s.run(mapOf(s.inputNames.first() to tensor)).use { res ->
            (res[0] as OnnxTensor).floatBuffer.get(prob, 0, plane)
        }
        tensor.close()

        // Binarise, then one box for each connected blob (8-neighbourhood).
        val mask = BooleanArray(plane) { prob[it] > 0.3f }
        val seen = BooleanArray(plane)
        val stack = IntArray(plane)
        val out = ArrayList<Line>()
        val sx = w.toFloat() / nw
        val sy = h.toFloat() / nh
        for (start in 0 until plane) {
            if (!mask[start] || seen[start]) continue
            var sp = 0
            stack[sp++] = start
            seen[start] = true
            val xs = ArrayList<Int>()
            val ys = ArrayList<Int>()
            var sum = 0.0
            while (sp > 0) {
                val p = stack[--sp]
                val x = p % nw
                val y = p / nw
                xs.add(x); ys.add(y); sum += prob[p]
                for (dy in -1..1) for (dx in -1..1) {
                    if (dx == 0 && dy == 0) continue
                    val qx = x + dx
                    val qy = y + dy
                    if (qx < 0 || qy < 0 || qx >= nw || qy >= nh) continue
                    val q = qy * nw + qx
                    if (mask[q] && !seen[q]) { seen[q] = true; stack[sp++] = q }
                }
            }
            if (xs.size < 24) continue
            val score = (sum / xs.size).toFloat()
            if (score < 0.5f) continue
            // The principal axis of the blob gives the direction of the line (a minimum-area
            // rectangle for a thin shape).
            var mx = 0.0; var my = 0.0
            for (i in xs.indices) { mx += xs[i]; my += ys[i] }
            mx /= xs.size; my /= xs.size
            var sxx = 0.0; var syy = 0.0; var sxy = 0.0
            for (i in xs.indices) {
                val dx = xs[i] - mx; val dy = ys[i] - my
                sxx += dx * dx; syy += dy * dy; sxy += dx * dy
            }
            var theta = 0.5 * atan2(2 * sxy, sxx - syy)
            if (abs(theta) > PI / 4) theta += if (theta > 0) -PI / 2 else PI / 2
            val c = cos(theta); val sn = sin(theta)
            var minU = Double.MAX_VALUE; var maxU = -Double.MAX_VALUE
            var minV = Double.MAX_VALUE; var maxV = -Double.MAX_VALUE
            for (i in xs.indices) {
                val dx = xs[i] - mx; val dy = ys[i] - my
                val u = dx * c + dy * sn
                val v = -dx * sn + dy * c
                if (u < minU) minU = u; if (u > maxU) maxU = u
                if (v < minV) minV = v; if (v > maxV) maxV = v
            }
            var len = maxU - minU + 1
            var thick = maxV - minV + 1
            if (min(len, thick) < 3) continue
            // Unclip: the detector predicts a shrunk kernel; grow it by area * 1.5 / perimeter.
            val d = len * thick * 1.5 / (2 * (len + thick))
            len += 2 * d; thick += 2 * d
            val midU = (minU + maxU) / 2
            val midV = (minV + maxV) / 2
            val cxm = mx + midU * c - midV * sn
            val cym = my + midU * sn + midV * c
            out.add(Line((cxm * sx).toFloat(), (cym * sy).toFloat(), (len * sx).toFloat(), (thick * sy).toFloat(), theta.toFloat(), score))
        }
        return out
    }

    // ---------------------------------------------------------------- recognition

    /** The line as an upright strip 48 pixels high (bilinear), or null if it is degenerate. */
    private fun crop(px: IntArray, w: Int, h: Int, l: Line): Pair<FloatArray, Int>? {
        val outH = 48
        var outW = (l.len * outH / l.thick).roundToInt()
        outW = outW.coerceIn(16, 3200)
        val data = FloatArray(3 * outH * outW)
        val c = cos(l.angle.toDouble()).toFloat()
        val s = sin(l.angle.toDouble()).toFloat()
        val plane = outH * outW
        for (y in 0 until outH) {
            val v = ((y + 0.5f) / outH - 0.5f) * l.thick
            for (x in 0 until outW) {
                val u = ((x + 0.5f) / outW - 0.5f) * l.len
                val fx = l.cx + u * c - v * s - 0.5f
                val fy = l.cy + u * s + v * c - 0.5f
                val x0 = floor(fx).toInt(); val y0 = floor(fy).toInt()
                val ax = fx - x0; val ay = fy - y0
                var b = 0f; var g = 0f; var r = 0f
                for (j in 0..1) for (i in 0..1) {
                    val xx = (x0 + i).coerceIn(0, w - 1); val yy = (y0 + j).coerceIn(0, h - 1)
                    val wt = (if (i == 0) 1 - ax else ax) * (if (j == 0) 1 - ay else ay)
                    val p = px[yy * w + xx]
                    b += wt * (p and 0xFF); g += wt * ((p shr 8) and 0xFF); r += wt * ((p shr 16) and 0xFF)
                }
                val o = y * outW + x
                data[o] = (b / 255f - 0.5f) / 0.5f
                data[plane + o] = (g / 255f - 0.5f) / 0.5f
                data[2 * plane + o] = (r / 255f - 0.5f) / 0.5f
            }
        }
        return data to outW
    }

    /**
     * A line as one strip, or, when [splitPx] is set and the strip is wider, as pieces cut at the
     * gaps between words (the recognizer reads long lines badly). Pieces of an Arabic line are put
     * back from right to left.
     */
    private fun recognizeLine(model: String, data: FloatArray, w: Int): Pair<String, Float> {
        if (splitPx <= 0 || w <= splitPx) return recognizeStrip(model, data, w)
        val plane = 48 * w
        // A column is ink if one of its pixels is clearly darker than the strip's mean (green plane).
        var mean = 0f
        for (i in 0 until plane) mean += data[plane + i]
        mean /= plane
        val ink = BooleanArray(w)
        for (x in 0 until w) {
            for (y in 0 until 48) if (data[plane + y * w + x] < mean - 0.3f) { ink[x] = true; break }
        }
        // Gap centres: runs of at least 6 columns without ink.
        val centres = ArrayList<Int>()
        var x = 0
        while (x < w) {
            if (!ink[x]) {
                var e = x
                while (e < w && !ink[e]) e++
                if (e - x >= 6 && x > 0 && e < w) centres.add((x + e) / 2)
                x = e
            } else x++
        }
        val cuts = ArrayList<Int>()
        var start = 0
        while (w - start > splitPx) {
            val limit = start + splitPx
            val cut = centres.lastOrNull { it in (start + 48)..limit } ?: limit
            cuts.add(cut); start = cut
        }
        val bounds = listOf(0) + cuts + listOf(w)
        val pieces = ArrayList<Pair<String, Float>>()
        var weighted = 0f
        for (i in 0 until bounds.size - 1) {
            val a = bounds[i]; val b = bounds[i + 1]
            val pw = b - a
            if (pw < 16) continue
            val sub = FloatArray(3 * 48 * pw)
            for (c in 0 until 3) for (y in 0 until 48) System.arraycopy(data, c * plane + y * w + a, sub, c * 48 * pw + y * pw, pw)
            val r = recognizeStrip(model, sub, pw)
            pieces.add(r); weighted += r.second * pw
        }
        val ordered = if (model == "ar") pieces.reversed() else pieces
        return ordered.joinToString(" ") { it.first.trim() } to weighted / w
    }

    private fun recognizeStrip(model: String, data: FloatArray, w: Int): Pair<String, Float> {
        val s = session("rec_$model")
        val tensor = OnnxTensor.createTensor(env, FloatBuffer.wrap(data), longArrayOf(1, 3, 48, w.toLong()))
        var steps = 0
        var classes = 0
        var flat = FloatArray(0)
        s.run(mapOf(s.inputNames.first() to tensor)).use { res ->
            val t = res[0] as OnnxTensor
            val shape = t.info.shape
            steps = shape[1].toInt(); classes = shape[2].toInt()
            flat = FloatArray(steps * classes)
            t.floatBuffer.get(flat)
        }
        tensor.close()
        val dict = dict(model)
        // Labels: blank, the dictionary, then the space (as `use_space_char` does).
        val sb = StringBuilder()
        var prev = -1
        var sum = 0f
        var n = 0
        for (t in 0 until steps) {
            var best = 0
            var bestV = flat[t * classes]
            for (k in 1 until classes) { val v = flat[t * classes + k]; if (v > bestV) { bestV = v; best = k } }
            if (best != 0 && best != prev) {
                val ch = when {
                    best - 1 < dict.size -> dict[best - 1]
                    best - 1 == dict.size -> " "
                    else -> ""
                }
                sb.append(ch); sum += bestV; n++
            }
            prev = best
        }
        var text = sb.toString()
        if (model == "ar") text = visualToLogical(text)
        return text to (if (n == 0) 0f else sum / n)
    }

    /**
     * The Arabic recognizer writes a line as it looks (left to right). PaddleOCR turns it into
     * logical order by reversing the whole string while keeping runs of Latin letters, digits
     * and the punctuation of numbers together.
     */
    private fun visualToLogical(s: String): String {
        val units = ArrayList<String>()
        val run = StringBuilder()
        for ((i, ch) in s.withIndex()) {
            // A comma between digits (2,450) belongs to the number.
            val numberComma = ch == ',' && i > 0 && i < s.length - 1 && s[i - 1] in '0'..'9' && s[i + 1] in '0'..'9'
            if (ch in 'a'..'z' || ch in 'A'..'Z' || ch in '0'..'9' || ch in " :*./%+-" || numberComma) {
                run.append(ch)
            } else {
                if (run.isNotEmpty()) { units.add(run.toString()); run.clear() }
                units.add(ch.toString())
            }
        }
        if (run.isNotEmpty()) units.add(run.toString())
        return units.reversed().joinToString("")
    }

    private fun readingOrder(lines: List<Line>, rtl: Boolean): List<Line> {
        if (lines.isEmpty()) return lines
        var wsum = 0.0; var asum = 0.0
        for (l in lines) { wsum += l.len; asum += l.angle * l.len }
        val phi = (asum / wsum).toFloat()
        val c = cos(phi.toDouble()).toFloat(); val s = sin(phi.toDouble()).toFloat()
        fun y(l: Line) = -l.cx * s + l.cy * c
        fun x(l: Line) = l.cx * c + l.cy * s
        val sorted = lines.sortedBy { y(it) }
        val rows = ArrayList<MutableList<Line>>()
        for (l in sorted) {
            val row = rows.lastOrNull()
            if (row != null && abs(y(l) - y(row.first())) < 0.5f * min(l.thick, row.first().thick)) row.add(l) else rows.add(mutableListOf(l))
        }
        return rows.flatMap { row -> if (rtl) row.sortedByDescending { x(it) } else row.sortedBy { x(it) } }
    }

    override fun close() {
        sessions.values.forEach { it.close() }
        sessions.clear()
    }
}
