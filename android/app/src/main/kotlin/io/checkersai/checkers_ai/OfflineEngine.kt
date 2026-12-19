package io.checkersai.checkers_ai

import android.os.Handler
import android.os.Looper
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors

/**
 * Engine facade for the in-app offline game. It never touches the screen, the
 * overlay, or draughts.io: the user taps moves on our own board and the bot
 * only answers through the same local Go engine.
 */
object OfflineEngine {
    private val main = Handler(Looper.getMainLooper())
    private val lock = Any()
    private val bridge = EngineBridge()
    private val executor = Executors.newSingleThreadExecutor { r ->
        Thread(r, "offline-engine").apply { isDaemon = true }
    }
    private var seq = 0
    private var activeToken: String? = null

    private fun parse(cells: String): Array<Piece>? {
        if (cells.length != 64) return null
        val out = PositionModel.emptyBoard()
        for (i in 0 until 64) {
            val p = Piece.fromCode(cells[i])
            if (p == Piece.UNKNOWN) return null
            out[i] = p
        }
        return out
    }

    private fun error(message: String): String =
        JSONObject().put("ok", false).put("error", message).toString()

    fun legalMoves(cells: String, turn: String): String {
        val logical = parse(cells) ?: return error(NativeStrings.get("errBadPosition"))
        val c = PositionModel.counts(logical)
        if (c.whiteMen + c.whiteKings > 12 || c.blackMen + c.blackKings > 12) {
            return error(NativeStrings.get("errBadPosition"))
        }
        val turnWhite = turn != "black"
        val fen = PositionModel.toFen(logical, turnWhite)
        return try {
            val moves = if (c.total == 0) emptyList() else bridge.legalMoves(fen)
            val arr = JSONArray()
            for (m in moves) {
                arr.put(JSONObject().apply {
                    put("notation", m.notation)
                    put("from", m.from)
                    put("to", m.to)
                    val path = if (m.path.size >= 2) m.path else listOf(m.from, m.to)
                    put("path", JSONArray(path))
                    put("captures", JSONArray(m.captures))
                    put("promoted", m.promoted)
                })
            }
            JSONObject().put("ok", true).put("moves", arr).toString()
        } catch (t: Throwable) {
            error(t.message ?: NativeStrings.get("engineErrorMsg"))
        }
    }

    fun bestMove(cells: String, turn: String, depth: Int, timeMs: Int, callback: (String) -> Unit) {
        val logical = parse(cells)
        if (logical == null) {
            callback(error(NativeStrings.get("errBadPosition")))
            return
        }
        val fen = PositionModel.toFen(logical, turn != "black")
        val maxDepth = depth.coerceIn(1, 30)
        val budget = timeMs.coerceIn(100, 10000)
        val myToken: String
        synchronized(lock) {
            seq++
            activeToken?.let { try { bridge.cancel(it) } catch (_: Throwable) {} }
            myToken = "offline-$seq"
            activeToken = myToken
        }
        executor.execute {
            val result = try {
                bridge.bestMove(fen, maxDepth, budget, myToken)
            } catch (t: Throwable) {
                EngineBestMove(ok = false, error = t.message ?: NativeStrings.get("engineErrorMsg"))
            }
            val out = if (!result.ok) {
                error(result.error ?: NativeStrings.get("engineErrorMsg"))
            } else {
                val path = if (result.path.size >= 2) result.path else listOf(result.from, result.to)
                JSONObject().apply {
                    put("ok", true)
                    put("from", result.from)
                    put("to", result.to)
                    put("notation", result.notation)
                    put("path", JSONArray(path))
                    put("captures", JSONArray(result.captures))
                    put("promoted", result.promoted)
                    put("score", result.score)
                    put("depth", result.depth)
                    put("nodes", result.nodes)
                    put("elapsedMs", result.elapsedMs)
                    put("completed", result.completed)
                }.toString()
            }
            main.post { callback(out) }
        }
    }

    fun cancel() {
        synchronized(lock) {
            activeToken?.let { try { bridge.cancel(it) } catch (_: Throwable) {} }
            activeToken = null
        }
    }
}
