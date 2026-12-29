package io.checkersai.checkers_ai

import org.json.JSONObject
import java.net.URI

/** Pure helpers for the user-initiated GitHub update check. */
internal object UpdateLogic {
    const val REPO = "bananamonkey/peshka-android"
    const val API_URL = "https://api.github.com/repos/$REPO/releases/latest"
    const val RELEASES_URL = "https://github.com/$REPO/releases"
    const val LATEST_RELEASE_URL = "https://github.com/$REPO/releases/latest"

    private val versionRegex = Regex("""^[vV]?(\d+)(?:\.(\d+))?(?:\.(\d+))?""")

    fun normalizeVersion(raw: String?): String? {
        val match = versionRegex.find(raw?.trim().orEmpty()) ?: return null
        val parts = (1..3).map { match.groupValues[it].ifEmpty { "0" }.toInt() }
        return parts.joinToString(".")
    }

    fun isNewer(latest: String?, current: String?): Boolean {
        val l = versionRegex.find(latest?.trim().orEmpty())
            ?.let { m -> (1..3).map { m.groupValues[it].ifEmpty { "0" }.toInt() } }
            ?: return false
        val c = versionRegex.find(current?.trim().orEmpty())
            ?.let { m -> (1..3).map { m.groupValues[it].ifEmpty { "0" }.toInt() } }
            ?: return false
        for (i in 0 until 3) {
            if (l[i] != c[i]) return l[i] > c[i]
        }
        return false
    }

    /** Only draughts.io and the Peshka GitHub repository URLs may leave the app. */
    fun isAllowedExternalUrl(raw: String?): Boolean {
        if (raw.isNullOrBlank()) return false
        val uri = try {
            URI(raw.trim())
        } catch (_: Throwable) {
            return false
        }
        if (!uri.scheme.equals("https", ignoreCase = true)) return false
        if (uri.port != -1 || !uri.userInfo.isNullOrEmpty()) return false
        val host = uri.host?.lowercase() ?: return false
        return when (host) {
            "draughts.io", "www.draughts.io" -> true
            "github.com", "www.github.com" -> {
                val path = uri.path.orEmpty()
                path == "/$REPO" || path.startsWith("/$REPO/")
            }
            else -> false
        }
    }

    fun error(code: String): String =
        JSONObject().put("ok", false).put("error", code).toString()

    fun parseRelease(currentVersion: String?, body: String): String {
        return try {
            val root = JSONObject(body)
            val rawTag = root.optString("tag_name").trim()
            val latest = normalizeVersion(rawTag) ?: return error("bad_release")
            val releaseUrl = root.optString("html_url").takeIf { isAllowedExternalUrl(it) }
                ?: LATEST_RELEASE_URL
            var apkUrl = ""
            var apkName = ""
            var apkSize = 0L
            val assets = root.optJSONArray("assets")
            if (assets != null) {
                for (i in 0 until assets.length()) {
                    val asset = assets.optJSONObject(i) ?: continue
                    val name = asset.optString("name")
                    val url = asset.optString("browser_download_url")
                    if (name.endsWith(".apk", ignoreCase = true) && isAllowedExternalUrl(url)) {
                        apkName = name
                        apkUrl = url
                        apkSize = asset.optLong("size", 0L)
                        break
                    }
                }
            }
            JSONObject()
                .put("ok", true)
                .put("currentVersion", normalizeVersion(currentVersion) ?: currentVersion.orEmpty())
                .put("latestVersion", latest)
                .put("updateAvailable", isNewer(latest, currentVersion))
                .put("releaseUrl", releaseUrl)
                .put("apkUrl", apkUrl)
                .put("apkName", apkName)
                .put("apkSize", apkSize)
                .put("publishedAt", root.optString("published_at"))
                .toString()
        } catch (_: Throwable) {
            error("bad_response")
        }
    }
}
