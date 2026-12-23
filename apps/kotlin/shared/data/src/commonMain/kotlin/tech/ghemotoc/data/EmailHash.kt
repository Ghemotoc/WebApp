/*
 * The key the wrong-try count is kept under (APPS-3c).
 * Who calls it: SignInRepository. What it calls next: nothing.
 */
package tech.ghemotoc.data

import okio.ByteString.Companion.encodeUtf8

/**
 * The SHA-256 of an email address, trimmed and in small letters, as hexadecimal text: the same
 * value as hashEmail() on the website, so tries on the website and in an app count together and
 * the database never holds the address itself.
 */
internal fun hashEmail(email: String): String = email.trim().lowercase().encodeUtf8().sha256().hex()
