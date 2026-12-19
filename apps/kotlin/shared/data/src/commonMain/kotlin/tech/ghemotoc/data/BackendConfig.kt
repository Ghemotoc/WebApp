/*
 * Where the apps find the database (APPS-3).
 * Who calls it: the Android and iPhone frames at start-up, with the address and public key they
 * read from their build settings (never typed into code: CLAUDE.md, "Names and domains are settings").
 * What it calls next: GhemotocBackend.connect(), which builds the Supabase client from it.
 *
 * The apps hold only the public (publishable) key, the same one the website ships in its bundle.
 * The secret service key opens every row past row-level security, so it must never reach an app
 * (CLAUDE.md rule 2); BackendConfig refuses it outright rather than trusting the build settings.
 */
package tech.ghemotoc.data

/**
 * The address and public key of the Supabase project the app talks to.
 * Build one with [BackendConfig.of]; the constructor is private so every config is checked.
 */
class BackendConfig private constructor(
    /** The project's address, such as https://<project>.supabase.co. */
    val databaseUrl: String,
    /** The public (publishable or anon) key, safe to ship in an app. */
    val publicKey: String,
) {
    companion object {
        /**
         * Checks the two values from the build settings and returns the config.
         * Throws IllegalArgumentException with a plain message when a value is missing, the
         * address isn't https (plain http only for a database on this computer) or the key is secret.
         */
        fun of(databaseUrl: String, publicKey: String): BackendConfig {
            val address = databaseUrl.trim().trimEnd('/')
            val key = publicKey.trim()
            // Step 1: both values must be there; an empty build setting is the usual mistake.
            require(address.isNotEmpty()) { "The database address is missing from the build settings." }
            require(key.isNotEmpty()) { "The database public key is missing from the build settings." }
            // Step 2: only https leaves the device; http is for the local Supabase in Docker.
            require(address.startsWith("https://") || isLocalAddress(address)) {
                "The database address must start with https://."
            }
            // Step 3: never the service key (CLAUDE.md rule 2).
            require(!isSecretKey(key)) { "This is the secret service key. Apps take the public key only." }
            return BackendConfig(address, key)
        }

        /** True for the local Supabase: this computer, or the Android emulator's name for it. */
        private fun isLocalAddress(address: String): Boolean {
            val localStarts = listOf("http://localhost", "http://127.0.0.1", "http://10.0.2.2")
            return localStarts.any { address.startsWith(it) }
        }
    }
}

/**
 * True when [key] is a secret key: the new `sb_secret_` keys, or an older JWT key whose
 * role is service_role. Public keys (`sb_publishable_` or a JWT with the anon role) pass.
 */
internal fun isSecretKey(key: String): Boolean {
    if (key.startsWith("sb_secret_")) return true
    // An older key is a JWT: header.payload.signature, the payload in base64url.
    val parts = key.split('.')
    if (parts.size != 3) return false
    val payload = decodeBase64Url(parts[1]) ?: return false
    return payload.contains("\"service_role\"")
}

/** Decodes base64url text (no padding needed) to UTF-8, or null when it isn't base64url. */
internal fun decodeBase64Url(text: String): String? {
    val alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    val bytes = ArrayList<Byte>()
    var buffer = 0
    var bitCount = 0
    for (character in text.trimEnd('=')) {
        // Each character carries six bits; every full eight bits make one byte.
        val value = alphabet.indexOf(character)
        if (value < 0) return null
        buffer = (buffer shl 6) or value
        bitCount += 6
        if (bitCount >= 8) {
            bitCount -= 8
            bytes.add(((buffer shr bitCount) and 0xFF).toByte())
        }
    }
    return bytes.toByteArray().decodeToString()
}
