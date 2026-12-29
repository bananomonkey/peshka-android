package io.checkersai.checkers_ai

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity(), EventChannel.StreamHandler {

    companion object {
        private const val CONTROL_CHANNEL = "checkers_ai/control"
        private const val EVENT_CHANNEL = "checkers_ai/events"
        private const val REQ_NOTIFICATIONS = 4101
        private const val REQ_OVERLAY = 4102
        private const val REQ_PROJECTION = 4103
    }

    private var controlChannel: MethodChannel? = null
    private var eventSink: EventChannel.EventSink? = null
    private var pendingStart = false

    override fun onCreate(savedInstanceState: Bundle?) {
        AnalysisController.init(applicationContext)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AnalysisController.init(applicationContext)
        val control = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONTROL_CHANNEL)
        controlChannel = control
        control.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getState" -> result.success(AnalysisController.currentStateJson())
                    "getSettings" -> result.success(AnalysisController.settingsJson().toString())
                    "updateSettings" -> {
                        val raw = call.arguments as? String
                        if (raw == null) {
                            result.error("bad_args", NativeStrings.get("errBadArgs"), null)
                        } else {
                            AnalysisController.updateSettings(JSONObject(raw))
                            result.success(true)
                        }
                    }
                    "startAnalysis" -> {
                        requestStartFlow()
                        result.success(true)
                    }
                    "stopAnalysis" -> {
                        stopAnalysis()
                        result.success(true)
                    }
                    "isOverlayGranted" -> result.success(Settings.canDrawOverlays(this))
                    "openAccessibilitySettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                            result.success(true)
                        } catch (_: Throwable) {
                            result.success(false)
                        }
                    }
                    "setTurnOverride" -> {
                        val turn = call.arguments as? String
                        AnalysisController.onTurnOverride(if (turn == "white" || turn == "black") turn else null)
                        result.success(true)
                    }
                    "setLanguage" -> {
                        val lang = call.arguments as? String
                        if (!lang.isNullOrEmpty()) AnalysisController.setLanguage(lang)
                        result.success(true)
                    }
                    "openUrl" -> {
                        val url = call.arguments as? String ?: ""
                        result.success(openExternalUrl(url))
                    }
                    "checkForUpdate" -> {
                        UpdateChecker.check(this) { payload -> result.success(payload) }
                    }
                    "offlineLegalMoves" -> {
                        val map = call.arguments as? Map<*, *>
                        val cells = map?.get("cells") as? String ?: ""
                        val turn = map?.get("turn") as? String ?: "white"
                        result.success(OfflineEngine.legalMoves(cells, turn))
                    }
                    "offlineBestMove" -> {
                        val map = call.arguments as? Map<*, *>
                        val cells = map?.get("cells") as? String ?: ""
                        val turn = map?.get("turn") as? String ?: "white"
                        val depth = (map?.get("depth") as? Number)?.toInt() ?: 12
                        val timeMs = (map?.get("timeMs") as? Number)?.toInt() ?: 1000
                        OfflineEngine.bestMove(cells, turn, depth, timeMs) { json ->
                            result.success(json)
                        }
                    }
                    "offlineCancel" -> {
                        OfflineEngine.cancel()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (t: Throwable) {
                result.error("native_error", t.message ?: t.javaClass.simpleName, null)
            }
        }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(this)
    }

    private fun openExternalUrl(url: String): Boolean {
        if (!UpdateLogic.isAllowedExternalUrl(url)) return false
        return try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: Throwable) {
            false
        }
    }

    private fun stopAnalysis() {
        pendingStart = false
        val state = try {
            JSONObject(AnalysisController.currentStateJson())
        } catch (_: Throwable) {
            null
        }
        if (state?.optBoolean("active", false) == true) {
            AnalysisController.stopSession(true)
        } else {
            stopService(Intent(this, FloatingPanelService::class.java))
        }
    }

    private fun requestStartFlow() {
        if (pendingStart) return
        pendingStart = true
        continueStartFlow()
    }

    private fun continueStartFlow() {
        if (!pendingStart) return
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_NOTIFICATIONS)
            return
        }
        if (!Settings.canDrawOverlays(this)) {
            val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName"))
            try {
                @Suppress("DEPRECATION")
                startActivityForResult(intent, REQ_OVERLAY)
            } catch (_: Throwable) {
                finishStart("overlay_denied")
            }
            return
        }
        val manager = getSystemService(MediaProjectionManager::class.java)
        val intent = try {
            manager.createScreenCaptureIntent()
        } catch (_: Throwable) {
            finishStart("capture_denied")
            return
        }
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_PROJECTION)
        } catch (_: Throwable) {
            finishStart("capture_denied")
        }
    }

    private fun finishStart(event: String) {
        pendingStart = false
        controlChannel?.invokeMethod("permissionResult", mapOf("event" to event))
    }

    private fun startCaptureService(resultCode: Int, data: Intent) {
        val intent = Intent(this, FloatingPanelService::class.java)
            .setAction(FloatingPanelService.ACTION_START)
            .putExtra(FloatingPanelService.EXTRA_RESULT_CODE, resultCode)
            .putExtra(FloatingPanelService.EXTRA_RESULT_DATA, data)
        try {
            startForegroundService(intent)
            pendingStart = false
            controlChannel?.invokeMethod("permissionResult", mapOf("event" to "started"))
        } catch (t: Throwable) {
            finishStart("service_error")
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_NOTIFICATIONS) {
            // A denied notification permission does not block a media projection FGS.
            continueStartFlow()
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQ_OVERLAY -> {
                if (Settings.canDrawOverlays(this)) continueStartFlow() else finishStart("overlay_denied")
            }
            REQ_PROJECTION -> {
                if (resultCode == RESULT_OK && data != null) {
                    startCaptureService(resultCode, data)
                } else {
                    finishStart("capture_denied")
                }
            }
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        AnalysisController.listener = object : AnalysisController.Listener {
            override fun onState(json: String) {
                eventSink?.success(json)
            }
        }
        events?.success(AnalysisController.currentStateJson())
    }

    override fun onCancel(arguments: Any?) {
        AnalysisController.listener = null
        eventSink = null
    }

    override fun onResume() {
        super.onResume()
        AnalysisController.setAppVisible(true)
        AnalysisController.refreshAccessibilityState()
    }

    override fun onPause() {
        AnalysisController.setAppVisible(false)
        super.onPause()
    }

    override fun onDestroy() {
        OfflineEngine.cancel()
        AnalysisController.listener = null
        eventSink = null
        controlChannel?.setMethodCallHandler(null)
        controlChannel = null
        super.onDestroy()
    }
}
