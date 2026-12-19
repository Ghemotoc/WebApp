/*
 * The Android app's one connection to the database (APPS-ANDROID-9; data layer APPS-3).
 * Who calls it: MainActivity, which provides AppBackend.backend to the shared screens through
 * LocalGhemotocBackend.
 * What it calls next: BackendConfig.of(), which checks the build settings (https only, never the
 * secret key, CLAUDE.md rule 2), then GhemotocBackend.connect(), which builds the Supabase client.
 *
 * The settings come from BuildConfig, filled from GHEMOTOC_DATABASE_URL and
 * GHEMOTOC_DATABASE_PUBLIC_KEY (build.gradle.kts). Missing or refused settings never crash the app:
 * it gets GhemotocBackend.unavailable(), and screens show "could not load" (board X40).
 */
package tech.ghemotoc.android.data

import tech.ghemotoc.android.BuildConfig
import tech.ghemotoc.data.BackendConfig
import tech.ghemotoc.data.GhemotocBackend

/** Holds the backend for the whole process, so turning the phone never opens a second session. */
object AppBackend {
    /** The backend, built the first time a screen needs it. */
    val backend: GhemotocBackend by lazy {
        backendFor(BuildConfig.DATABASE_URL, BuildConfig.DATABASE_PUBLIC_KEY)
    }
}

/**
 * The backend for these build settings: connected when [databaseUrl] and [publicKey] pass
 * BackendConfig's checks, otherwise the unavailable one.
 *
 * @param connect builds the connected backend; tests pass a fake so no client is made.
 */
internal fun backendFor(
    databaseUrl: String,
    publicKey: String,
    connect: (BackendConfig) -> GhemotocBackend = GhemotocBackend::connect,
): GhemotocBackend {
    val config = configFor(databaseUrl, publicKey) ?: return GhemotocBackend.unavailable()
    return connect(config)
}

/**
 * The checked config, or null when a setting is missing, the address isn't https or the key is the
 * secret one. The reason is not logged: the build settings are the developer's, and nothing about
 * them should reach a phone's log (CLAUDE.md rule 12).
 */
internal fun configFor(databaseUrl: String, publicKey: String): BackendConfig? =
    try {
        BackendConfig.of(databaseUrl, publicKey)
    } catch (refused: IllegalArgumentException) {
        null
    }
