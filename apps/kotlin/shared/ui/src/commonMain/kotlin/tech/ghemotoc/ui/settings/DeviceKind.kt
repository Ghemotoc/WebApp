/*
 * Names a logged-in device from what it said it is, for Settings › Email and sign-in (S1-E16-22).
 * The same names in the same order as src/features/auth/lib/deviceName.ts on the website.
 * Who calls it: EmailAndSignInScreen.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.settings

/**
 * What a device is; a name is null when it isn't known.
 * @property isApp true for the app, which isn't a browser.
 */
data class DeviceKind(val browser: String?, val system: String?, val isApp: Boolean)

/** Edge and Opera also say "Chrome", so they come first. */
private val browsers = listOf(
    listOf("Edg/") to "Edge",
    listOf("OPR/", "Opera") to "Opera",
    listOf("Firefox/", "FxiOS") to "Firefox",
    listOf("SamsungBrowser") to "Samsung Internet",
    listOf("Chrome/", "CriOS") to "Chrome",
    listOf("Safari/") to "Safari",
)

/** Phones come before the computers whose names they contain. */
private val systems = listOf(
    listOf("iPhone") to "iPhone",
    listOf("iPad") to "iPad",
    listOf("Android") to "Android",
    listOf("Windows") to "Windows",
    listOf("Mac OS X", "Macintosh") to "Mac",
    listOf("CrOS") to "ChromeOS",
    listOf("Linux") to "Linux",
)

/** The word the apps' network library puts in every call. */
private const val APP_WORD = "ktor"

/** Names the device that calls itself [userAgent]. */
fun describeDevice(userAgent: String): DeviceKind = DeviceKind(
    browser = firstMatch(userAgent, browsers),
    system = firstMatch(userAgent, systems),
    isApp = userAgent.contains(APP_WORD, ignoreCase = true),
)

private fun firstMatch(userAgent: String, candidates: List<Pair<List<String>, String>>): String? =
    candidates.firstOrNull { (words, _) -> words.any { it in userAgent } }?.second
