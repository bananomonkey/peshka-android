package io.checkersai.checkers_ai

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject
import java.util.Locale
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.roundToInt

private fun Context.dp(value: Float): Float = value * resources.displayMetrics.density
private fun Context.dpInt(value: Float): Int = dp(value).roundToInt()

/**
 * Full-screen transparent overlay drawing the recommended move as a thick
 * rounded arrow. Coordinates come from the capture frame and are scaled to the
 * overlay view; path squares are canonical engine squares and are rotated by
 * the `flipped` flag for the board currently visible on screen.
 */
class ArrowOverlayView(context: Context) : View(context) {
    private var board: BoardRect? = null
    private var pathSquares: List<Int> = emptyList()
    private var flipped = false
    private var arrow = ArrowSettings()
    private var captureW = 0
    private var captureH = 0
    private var visible = false

    private val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
    private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }

    init {
        setWillNotDraw(false)
        isClickable = false
        isFocusable = false
    }

    fun update(update: OverlayUpdate) {
        val newVisible = update.active && update.showArrow && update.board != null && update.pathSquares.size >= 2
        val changed = visible != newVisible ||
            board != update.board ||
            pathSquares != update.pathSquares ||
            flipped != update.flipped ||
            arrow != update.arrow
        if (!changed) return
        board = update.board
        pathSquares = update.pathSquares
        flipped = update.flipped
        arrow = update.arrow
        visible = newVisible
        invalidate()
    }

    fun setCaptureSize(width: Int, height: Int) {
        if (width > 0 && height > 0 && (captureW != width || captureH != height)) {
            captureW = width
            captureH = height
            if (visible) invalidate()
        }
    }

    fun clear() {
        if (!visible && board == null && pathSquares.isEmpty()) return
        board = null
        pathSquares = emptyList()
        visible = false
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val b = board
        if (!visible || b == null || pathSquares.size < 2 || width <= 0 || height <= 0) return
        val srcW = if (captureW > 0) captureW.toFloat() else width.toFloat()
        val srcH = if (captureH > 0) captureH.toFloat() else height.toFloat()
        val sx = width / srcW
        val sy = height / srcH
        val cellLogical = b.size / 8f
        val cellPx = cellLogical * sx
        val points = toPoints(pathSquares, b, sx, sy, cellLogical)
        if (points.size < 2) return
        drawArrow(canvas, points, cellPx)
    }

    private fun toPoints(
        squares: List<Int>,
        board: BoardRect,
        sx: Float,
        sy: Float,
        cellLogical: Float
    ): List<PointF> {
        val points = ArrayList<PointF>(squares.size)
        for (sq in squares) {
            val mapped = logicalToPhysicalPair(sq, flipped)
            val cx = (board.left + (mapped.second + 0.5f) * cellLogical) * sx
            val cy = (board.top + (mapped.first + 0.5f) * cellLogical) * sy
            points.add(PointF(cx, cy))
        }
        return points
    }

    private fun drawArrow(canvas: Canvas, points: List<PointF>, cellPx: Float) {
        if (points.size < 2) return
        val end = points.last()
        val prev = points[points.size - 2]
        val dx = end.x - prev.x
        val dy = end.y - prev.y
        val len = hypot(dx, dy)
        if (len < 0.01f) return
        val ux = dx / len
        val uy = dy / len
        val nx = -uy
        val ny = ux

        val headLen = max(cellPx * 0.26f, context.dp(6f))
        val headHalf = max(cellPx * 0.17f, context.dp(4.5f))
        val baseX = end.x - ux * headLen
        val baseY = end.y - uy * headLen
        val tipX = end.x + ux * cellPx * 0.08f
        val tipY = end.y + uy * cellPx * 0.08f

        val thickness = context.dp(arrow.thicknessDp.coerceIn(2f, 16f))
        val alpha = (arrow.alpha.coerceIn(0.15f, 1f) * 255f).roundToInt().coerceIn(0, 255)
        val color = arrow.color

        // Single clean stroke: the polyline stops at the arrowhead base so
        // semi-transparent pixels do not double up under the head.
        val line = Path()
        line.moveTo(points[0].x, points[0].y)
        for (i in 1 until points.size - 1) {
            line.lineTo(points[i].x, points[i].y)
        }
        line.lineTo(baseX, baseY)

        val head = Path()
        head.moveTo(tipX, tipY)
        head.lineTo(baseX + nx * headHalf, baseY + ny * headHalf)
        head.lineTo(baseX - nx * headHalf, baseY - ny * headHalf)
        head.close()

        strokePaint.strokeWidth = thickness
        strokePaint.color = Color.argb(alpha, Color.red(color), Color.green(color), Color.blue(color))
        canvas.drawPath(line, strokePaint)
        fillPaint.color = Color.argb(alpha, Color.red(color), Color.green(color), Color.blue(color))
        canvas.drawPath(head, fillPaint)
    }

    private fun logicalToPhysicalPair(sq: Int, flipped: Boolean): Pair<Int, Int> {
        val (r, c) = PositionModel.sqToRowCol(sq)
        return if (flipped) (7 - r) to (7 - c) else r to c
    }
}

/**
 * Draggable and collapsible translucent mini-panel showing status, side, turn,
 * recommended move, evaluation and search depth. The service controls its
 * window position; the header drag handle forwards touch events through
 * [onDragTouch].
 */
class PanelView(
    context: Context,
    private val panelListener: Listener,
    private val onDragTouch: (View, MotionEvent) -> Boolean
) : LinearLayout(context) {
    interface Listener {
        fun onToggleCollapsed(collapsed: Boolean)
        fun onStop()
        fun onOpenApp()
        fun onFlipTurn()
        fun onRestart()
    }

    private val titleView: TextView
    private val collapseButton: TextView
    private val body: LinearLayout
    private val statusView: TextView
    private val sideView: TextView
    private val turnView: TextView
    private val moveView: TextView
    private val evalView: TextView
    private val depthView: TextView
    private var collapsed = false
    private var summary = ""

    init {
        orientation = VERTICAL
        setPadding(context.dpInt(12f), context.dpInt(8f), context.dpInt(12f), context.dpInt(10f))
        background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = context.dp(16f)
            setColor(0xD91A1D24.toInt())
            setStroke(context.dpInt(1f), 0x33FFFFFF)
        }
        elevation = context.dp(8f)
        isClickable = true
        clipToOutline = true

        val header = LinearLayout(context).apply {
            orientation = HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            minimumHeight = context.dpInt(36f)
        }
        val handle = iconText(context, "⋮⋮", 0xFFB8C0CC.toInt()).apply {
            setPadding(context.dpInt(4f), 0, context.dpInt(8f), 0)
            contentDescription = NativeStrings.get("cdDrag")
            setOnTouchListener { v, e -> onDragTouch(v, e) }
        }
        titleView = TextView(context).apply {
            text = "Peshka"
            setTextColor(0xFFFFFFFF.toInt())
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            typeface = Typeface.DEFAULT_BOLD
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            setOnTouchListener { v, e -> onDragTouch(v, e) }
        }
        collapseButton = iconText(context, "▾", 0xFFFFFFFF.toInt()).apply {
            contentDescription = NativeStrings.get("cdCollapse")
            setOnClickListener {
                setCollapsed(!collapsed)
                panelListener.onToggleCollapsed(collapsed)
            }
        }
        val flipButton = iconText(context, "⇄", 0xFFB8C0CC.toInt()).apply {
            contentDescription = NativeStrings.get("cdFlip")
            setOnClickListener { panelListener.onFlipTurn() }
        }
        val openButton = iconText(context, "↗", 0xFFFFC857.toInt()).apply {
            contentDescription = NativeStrings.get("cdOpen")
            setOnClickListener { panelListener.onOpenApp() }
        }
        val restartButton = iconText(context, "↻", 0xFF4FC3F7.toInt()).apply {
            contentDescription = NativeStrings.get("cdRestart")
            setOnClickListener { panelListener.onRestart() }
        }
        val stopButton = iconText(context, "■", 0xFFFF6B6B.toInt()).apply {
            contentDescription = NativeStrings.get("cdStop")
            setOnClickListener { panelListener.onStop() }
        }
        header.addView(handle, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.MATCH_PARENT))
        header.addView(titleView, LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f))
        header.addView(collapseButton, LayoutParams(context.dpInt(28f), context.dpInt(32f)))
        header.addView(flipButton, LayoutParams(context.dpInt(28f), context.dpInt(32f)))
        header.addView(openButton, LayoutParams(context.dpInt(28f), context.dpInt(32f)))
        header.addView(restartButton, LayoutParams(context.dpInt(28f), context.dpInt(32f)))
        header.addView(stopButton, LayoutParams(context.dpInt(28f), context.dpInt(32f)))
        addView(header, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))

        body = LinearLayout(context).apply {
            orientation = VERTICAL
            setPadding(0, context.dpInt(4f), 0, 0)
        }
        statusView = bodyText(context, 12f, 0xFFE6E9EF.toInt()).apply {
            typeface = Typeface.DEFAULT_BOLD
            maxLines = 2
            ellipsize = TextUtils.TruncateAt.END
        }
        sideView = bodyText(context, 12f, 0xFFB8C0CC.toInt())
        turnView = bodyText(context, 12f, 0xFFB8C0CC.toInt())
        moveView = bodyText(context, 16f, 0xFFFFD166.toInt()).apply {
            typeface = Typeface.DEFAULT_BOLD
            setPadding(0, context.dpInt(4f), 0, context.dpInt(2f))
            maxLines = 3
        }
        evalView = bodyText(context, 12f, 0xFFB8C0CC.toInt())
        depthView = bodyText(context, 12f, 0xFFB8C0CC.toInt())
        body.addView(statusView)
        body.addView(sideView)
        body.addView(turnView)
        body.addView(moveView)
        body.addView(evalView)
        body.addView(depthView)
        addView(body, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT))
    }

    private fun iconText(ctx: Context, textValue: String, color: Int): TextView =
        TextView(ctx).apply {
            text = textValue
            setTextColor(color)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            gravity = Gravity.CENTER
            isClickable = true
            isFocusable = false
        }

    private fun bodyText(ctx: Context, sizeSp: Float, color: Int): TextView =
        TextView(ctx).apply {
            setTextColor(color)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
            maxLines = 2
            ellipsize = TextUtils.TruncateAt.END
        }

    fun setCollapsed(value: Boolean) {
        collapsed = value
        body.visibility = if (value) GONE else VISIBLE
        collapseButton.text = if (value) "▸" else "▾"
        updateTitle()
    }

    private fun updateTitle() {
        val next = if (collapsed && summary.isNotEmpty()) "Peshka · $summary" else "Peshka"
        if (titleView.text.toString() != next) titleView.text = next
    }

    private fun setText(view: TextView, value: String) {
        if (view.text.toString() != value) view.text = value
    }

    fun updateState(state: JSONObject) {
        val status = state.optString("statusText", "—")
        val confidence = state.optDouble("confidence", 0.0).let { if (it.isNaN()) 0.0 else it }
        setText(
            statusView,
            if (confidence > 0.0) "$status · ${(confidence * 100).roundToInt()}%" else status
        )

        val userSide = state.optString("userSide", "auto")
        val resolved = state.optString("resolvedUserSide", "white")
        val sideText = NativeStrings.side(resolved)
        setText(
            sideView,
            if (userSide == "auto") NativeStrings.format("panelSideAuto", sideText)
            else NativeStrings.format("panelSide", sideText)
        )

        val turn = state.optString("turn", "unknown")
        val needsManual = state.optBoolean("needsManualTurn", false)
        setText(
            turnView,
            if (needsManual || turn == "unknown") NativeStrings.get("turnChoose")
            else NativeStrings.format("turnLabel", NativeStrings.side(turn))
        )

        val rec = state.optJSONObject("recommendation")
        val engineStatus = state.optString("engineStatus", "idle")
        val hintHidden = state.optBoolean("hintHidden", false)
        if (hintHidden && rec == null) {
            setText(moveView, NativeStrings.get("moveHidden"))
            summary = NativeStrings.get("summaryOpponent")
        } else if (rec != null) {
            val display = rec.optString("display", rec.optString("notation", "—"))
            setText(moveView, NativeStrings.format("moveLabel", display))
            summary = display
        } else {
            setText(
                moveView,
                when (engineStatus) {
                    "searching" -> NativeStrings.get("moveSearch")
                    "error" -> NativeStrings.get("moveEngineError")
                    else -> NativeStrings.get("moveNone")
                }
            )
            summary = when {
                engineStatus == "searching" -> NativeStrings.get("summarySearch")
                status.isNotEmpty() -> status
                else -> ""
            }
        }
        updateTitle()

        val evalText = if (rec == null || hintHidden) {
            NativeStrings.get("evalNone")
        } else if (rec.optBoolean("mate", false)) {
            NativeStrings.get("evalMate")
        } else {
            val pawns = rec.optDouble("scorePawns", 0.0).let { if (it.isNaN()) 0.0 else it }
            val sign = if (pawns > 0.0001) "+" else ""
            NativeStrings.format("evalLabel", "$sign${String.format(Locale.US, "%.2f", pawns)}")
        }
        setText(evalView, evalText)

        val depth = state.optInt("depth", 0)
        val elapsed = state.optLong("searchElapsedMs", 0L)
        val depthText = if (depth > 0) {
            if (elapsed > 0) NativeStrings.format("depthLabel", depth, elapsed)
            else NativeStrings.format("depthLabelShort", depth)
        } else {
            NativeStrings.get("depthNone")
        }
        setText(depthView, depthText)
    }
}

