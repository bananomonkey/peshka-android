package io.checkersai.checkers_ai

import android.content.Context
import android.os.Handler
import android.os.Looper
import java.net.HttpURLConnection
import java.net.URI
import java.util.concurrent.Executors

/**
 * User-initiated update check against GitHub Releases. Runs off the main
 * thread and only contacts api.github.com when the Check for updates button is tapped.
 */
internal object UpdateChecker {
    private const val TIMEOUT_MS = 8000
    private val executor = Executors.newSingleThreadExecutor { r ->
        Thread(r, "update-checker").apply { isDaemon = true }
    }
    private val main = Handler(Looper.getMainLooper())

    fun check(context: Context, callback: (String) -> Unit) {
        val appContext = context.applicationContext
        executor.execute {
            val result = try {
                val current = try {
                    @Suppress("DEPRECATION")
                    appContext.packageManager
                        .getPackageInfo(appContext.packageName, 0)
                        .versionName
                } catch (_: Throwable) {
                    null
                }
                fetch(current.orEmpty())
            } catch (_: Throwable) {
                UpdateLogic.error("network")
            }
            main.post { callback(result) }
        }
    }

    private fun fetch(currentVersion: String): String {
        val connection = URI(UpdateLogic.API_URL).toURL().openConnection() as HttpURLConnection
        return try {
            connection.requestMethod = "GET"
            connection.connectTimeout = TIMEOUT_MS
            connection.readTimeout = TIMEOUT_MS
            connection.setRequestProperty("Accept", "application/vnd.github+json")
            connection.setRequestProperty("User-Agent", "Peshka-Android")
            connection.setRequestProperty("X-GitHub-Api-Version", "2022-11-28")
            val code = connection.responseCode
            if (code != HttpURLConnection.HTTP_OK) {
                UpdateLogic.error("http_$code")
            } else {
                val body = connection.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
                UpdateLogic.parseRelease(currentVersion, body)
            }
        } finally {
            connection.disconnect()
        }
    }
}
