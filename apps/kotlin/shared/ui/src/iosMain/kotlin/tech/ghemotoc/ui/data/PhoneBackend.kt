/*
 * The iPhone's one connection to the database (APPS-IOS-8, APPS Apple; data layer APPS-3).
 * Who calls it: iOSApp.swift, once at launch, with the database host and public key that
 * Config.xcconfig puts in Info.plist (Swift sees the function as PhoneBackendKt.connectPhoneBackend).
 * What it calls next: BackendConfig.of(), which checks the values (https only, never the secret key,
 * CLAUDE.md rule 2), then GhemotocBackend.connect(), which builds the Supabase client.
 * PhoneShellBridge.kt hands the result to every hosted screen through LocalGhemotocBackend.
 *
 * Why the host and not the whole address: in an .xcconfig file "//" starts a comment, so
 * "https://…" would be cut to "https:". The build settings hold the host alone and this file adds the
 * scheme: https everywhere, plain http only for the local Supabase on this Mac.
 */
package tech.ghemotoc.ui.data

import tech.ghemotoc.data.BackendConfig
import tech.ghemotoc.data.GhemotocBackend

/** Hosts that mean the local Supabase in Docker on this Mac (the simulator shares its network). */
private val localHostStarts = listOf("localhost", "127.0.0.1")

/** The backend the iPhone app built at launch, or null when the build settings had no database. */
var phoneBackend: GhemotocBackend? = null
    private set

/** The stand-in used when the build has no database: every call answers "could not load". */
private val unavailableBackend: GhemotocBackend by lazy { GhemotocBackend.unavailable() }

/**
 * The backend every hosted screen reads through LocalGhemotocBackend (APPS-IOS-9): the real one when
 * connectPhoneBackend() succeeded at launch, otherwise the stand-in, so a build without database
 * settings shows each screen's "could not load" state instead of crashing.
 */
internal val backendForScreens: GhemotocBackend
    get() = phoneBackend ?: unavailableBackend

/**
 * Builds the app's one backend from the build settings. Call it once, at launch.
 *
 * @param databaseHost the Supabase project's host, such as `<project>.supabase.co`, from the
 *   `DATABASE_HOST` build setting. Empty when no database is set up for this build.
 * @param publicKey the public (publishable) key, from the `DATABASE_PUBLIC_KEY` build setting.
 * @return null when the backend is ready, or a plain message saying what is wrong with the settings
 *   (missing value, not https, secret key). It never throws, so a bad setting can't crash the app:
 *   screens then show their "could not load" state.
 */
fun connectPhoneBackend(databaseHost: String, publicKey: String): String? {
    // Step 1: a second call keeps the first backend, so the session is never split in two.
    if (phoneBackend != null) return null
    return try {
        // Step 2: turn the host into an address and let BackendConfig check both values.
        val config = BackendConfig.of(databaseAddress(databaseHost), publicKey)
        // Step 3: build the client once and keep it for the app's life.
        phoneBackend = GhemotocBackend.connect(config)
        null
    } catch (problem: IllegalArgumentException) {
        // BackendConfig's own plain message: missing value, not https or the secret key.
        problem.message ?: "The database build settings are not valid."
    }
}

/**
 * The full address for [host]: kept as it is when it already has a scheme, http:// for the local
 * Supabase, https:// for everything else. An empty host stays empty so BackendConfig says it is missing.
 */
internal fun databaseAddress(host: String): String {
    val trimmedHost = host.trim()
    if (trimmedHost.isEmpty() || trimmedHost.contains("://")) return trimmedHost
    val isLocal = localHostStarts.any { trimmedHost.startsWith(it) }
    return if (isLocal) "http://$trimmedHost" else "https://$trimmedHost"
}
