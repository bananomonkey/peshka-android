package io.checkersai.checkers_ai

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class UpdateLogicTest {

    @Test
    fun normalizesVersions() {
        assertEquals("1.2.0", UpdateLogic.normalizeVersion("v1.2.0"))
        assertEquals("1.2.0", UpdateLogic.normalizeVersion("1.2"))
        assertEquals("2.0.0", UpdateLogic.normalizeVersion("V2"))
        assertEquals("1.2.0", UpdateLogic.normalizeVersion("1.2.0-beta1"))
        assertNull(UpdateLogic.normalizeVersion(""))
        assertNull(UpdateLogic.normalizeVersion("latest"))
    }

    @Test
    fun comparesSemverNumerically() {
        assertTrue(UpdateLogic.isNewer("1.2.0", "1.1.1"))
        assertTrue(UpdateLogic.isNewer("v1.10.0", "1.9.9"))
        assertTrue(UpdateLogic.isNewer("2.0", "1.9.9"))
        assertFalse(UpdateLogic.isNewer("1.1.1", "1.1.1"))
        assertFalse(UpdateLogic.isNewer("1.1.0", "1.1.1"))
        assertFalse(UpdateLogic.isNewer("latest", "1.1.1"))
        assertFalse(UpdateLogic.isNewer("1.2.0", null))
    }

    @Test
    fun externalUrlAllowlistIsStrict() {
        assertTrue(UpdateLogic.isAllowedExternalUrl("https://draughts.io/"))
        assertTrue(UpdateLogic.isAllowedExternalUrl("https://www.draughts.io/play?x=1"))
        assertTrue(UpdateLogic.isAllowedExternalUrl("https://github.com/bananamonkey/peshka-android"))
        assertTrue(
            UpdateLogic.isAllowedExternalUrl(
                "https://github.com/bananamonkey/peshka-android/releases/tag/v1.2.0"
            )
        )
        assertTrue(
            UpdateLogic.isAllowedExternalUrl(
                "https://www.github.com/bananamonkey/peshka-android/releases/download/v1.2.0/Peshka-1.2.0.apk"
            )
        )

        assertFalse(UpdateLogic.isAllowedExternalUrl(null))
        assertFalse(UpdateLogic.isAllowedExternalUrl(""))
        assertFalse(UpdateLogic.isAllowedExternalUrl("http://draughts.io/"))
        assertFalse(UpdateLogic.isAllowedExternalUrl("https://draughts.io.evil.example/"))
        assertFalse(UpdateLogic.isAllowedExternalUrl("https://evil.example/github.com/bananamonkey/peshka-android/"))
        assertFalse(UpdateLogic.isAllowedExternalUrl("https://github.com/other/repo/releases"))
        assertFalse(UpdateLogic.isAllowedExternalUrl("https://github.com/bananamonkey/peshka-android-evil/"))
        assertFalse(UpdateLogic.isAllowedExternalUrl("https://github.com:8443/bananamonkey/peshka-android/"))
        assertFalse(UpdateLogic.isAllowedExternalUrl("https://user@github.com/bananamonkey/peshka-android/"))
        assertFalse(UpdateLogic.isAllowedExternalUrl("javascript:alert(1)"))
    }

    @Test
    fun parsesLatestReleaseAndPicksApkAsset() {
        val body = """
            {
              "tag_name": "v1.2.0",
              "html_url": "https://github.com/bananamonkey/peshka-android/releases/tag/v1.2.0",
              "published_at": "2026-12-29T10:00:00Z",
              "assets": [
                {"name": "notes.txt", "browser_download_url": "https://github.com/bananamonkey/peshka-android/releases/download/v1.2.0/notes.txt", "size": 10},
                {"name": "Peshka-1.2.0.apk", "browser_download_url": "https://github.com/bananamonkey/peshka-android/releases/download/v1.2.0/Peshka-1.2.0.apk", "size": 59645257}
              ]
            }
        """.trimIndent()
        val parsed = JSONObject(UpdateLogic.parseRelease("1.1.1", body))
        assertTrue(parsed.getBoolean("ok"))
        assertEquals("1.1.1", parsed.getString("currentVersion"))
        assertEquals("1.2.0", parsed.getString("latestVersion"))
        assertTrue(parsed.getBoolean("updateAvailable"))
        assertEquals(
            "https://github.com/bananamonkey/peshka-android/releases/download/v1.2.0/Peshka-1.2.0.apk",
            parsed.getString("apkUrl")
        )
        assertEquals("Peshka-1.2.0.apk", parsed.getString("apkName"))
        assertEquals(59645257L, parsed.getLong("apkSize"))
    }

    @Test
    fun sameVersionIsNotAnUpdateAndDisallowedLinksAreRejected() {
        val body = """
            {
              "tag_name": "1.1.1",
              "html_url": "https://evil.example/release",
              "assets": [
                {"name": "Peshka.apk", "browser_download_url": "https://evil.example/Peshka.apk", "size": 1}
              ]
            }
        """.trimIndent()
        val parsed = JSONObject(UpdateLogic.parseRelease("1.1.1", body))
        assertTrue(parsed.getBoolean("ok"))
        assertFalse(parsed.getBoolean("updateAvailable"))
        assertEquals(UpdateLogic.LATEST_RELEASE_URL, parsed.getString("releaseUrl"))
        assertEquals("", parsed.getString("apkUrl"))
        assertEquals("", parsed.getString("apkName"))
    }

    @Test
    fun malformedReleaseReturnsErrorPayload() {
        val badJson = JSONObject(UpdateLogic.parseRelease("1.1.1", "not json"))
        assertFalse(badJson.getBoolean("ok"))
        assertEquals("bad_response", badJson.getString("error"))

        val noTag = JSONObject(UpdateLogic.parseRelease("1.1.1", "{\"assets\":[]}"))
        assertFalse(noTag.getBoolean("ok"))
        assertEquals("bad_release", noTag.getString("error"))
    }
}
