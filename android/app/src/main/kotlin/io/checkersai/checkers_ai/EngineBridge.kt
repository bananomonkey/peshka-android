package io.checkersai.checkers_ai

import mobileengine.Mobileengine
import org.json.JSONObject

data class EngineMove(
    val from: Int,
    val to: Int,
    val notation: String,
    val path: List<Int>,
    val captures: List<Int>,
    val promoted: Boolean
)

data class EngineBestMove(
    val ok: Boolean,
    val error: String? = null,
    val from: Int = 0,
    val to: Int = 0,
    val fromName: String = "",
    val toName: String = "",
    val notation: String = "",
    val path: List<Int> = emptyList(),
    val captures: List<Int> = emptyList(),
    val promoted: Boolean = false,
    val score: Int = 0,
    val depth: Int = 0,
    val nodes: Long = 0,
    val elapsedMs: Long = 0,
    val completed: Boolean = false
)

/** Thin Kotlin bridge to the vendored KapaSique Go engine (gomobile AAR). */
class EngineBridge {
    private val engine = Mobileengine.newEngine()

    @Synchronized
    fun initialize(): Boolean = engine.initialize()

    fun cancel(token: String) {
        try {
            engine.cancel(token)
        } catch (_: Throwable) {
        }
    }

    fun legalMoves(fen: String): List<EngineMove> {
        val raw = engine.legalMoves(fen)
        val root = JSONObject(raw)
        if (!root.optBoolean("ok", false)) return emptyList()
        val arr = root.optJSONArray("moves") ?: return emptyList()
        val out = ArrayList<EngineMove>(arr.length())
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            out.add(
                EngineMove(
                    from = o.getInt("from"),
                    to = o.getInt("to"),
                    notation = o.optString("notation"),
                    path = intList(o, "path"),
                    captures = intList(o, "captures"),
                    promoted = o.optBoolean("promoted", false)
                )
            )
        }
        return out
    }

    fun bestMove(fen: String, depth: Int, timeMs: Int, token: String): EngineBestMove {
        val raw = engine.bestMove(fen, depth.toLong(), timeMs.toLong(), token)
        val o = JSONObject(raw)
        if (!o.optBoolean("ok", false)) {
            return EngineBestMove(ok = false, error = o.optString("error", "engine error"))
        }
        return EngineBestMove(
            ok = true,
            from = o.optInt("from"),
            to = o.optInt("to"),
            fromName = o.optString("fromName"),
            toName = o.optString("toName"),
            notation = o.optString("notation"),
            path = intList(o, "path"),
            captures = intList(o, "captures"),
            promoted = o.optBoolean("promoted", false),
            score = o.optInt("score"),
            depth = o.optInt("depth"),
            nodes = o.optLong("nodes"),
            elapsedMs = o.optLong("elapsedMs"),
            completed = o.optBoolean("completed", false)
        )
    }

    private fun intList(o: JSONObject, key: String): List<Int> {
        val a = o.optJSONArray(key) ?: return emptyList()
        val out = ArrayList<Int>(a.length())
        for (i in 0 until a.length()) out.add(a.getInt(i))
        return out
    }
}
