/*
 * Asks a local Supabase for the answers behind the pictures (APPS-SHOTS-1), only while recording.
 * Who calls it: SampleDatabase. What it calls next: the local database's web address.
 * It refuses any address that isn't this computer, so nobody records from the live site by mistake.
 */
package tech.ghemotoc.android.pictures

import java.net.HttpURLConnection
import java.net.URI
import java.net.URLEncoder
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson

/**
 * One person's view of a local database.
 *
 * @param publicKey the local public key that `npx supabase status` prints.
 * @param token the signed-in persona's token, or null for a visitor.
 */
class LocalDatabase private constructor(private val publicKey: String, private val token: String?) {
    /** The answer of a database function, or null when it refuses. */
    fun callFunction(name: String, args: JsonObject?): JsonElement? = ask("rest/v1/rpc/$name", (args ?: JsonObject(emptyMap())).toString())

    /** The rows of a table this person may read, or null when it refuses. */
    fun readTable(table: String, columns: String, filter: String = ""): JsonElement? =
        ask("rest/v1/$table?select=${URLEncoder.encode(columns, "UTF-8")}$filter", body = null)

    private fun ask(path: String, body: String?): JsonElement? {
        val connection = URI("$ADDRESS/$path").toURL().openConnection() as HttpURLConnection
        connection.setRequestProperty("apikey", publicKey)
        token?.let { connection.setRequestProperty("Authorization", "Bearer $it") }
        if (body != null) {
            connection.doOutput = true
            connection.setRequestProperty("Content-Type", "application/json")
            connection.outputStream.use { it.write(body.toByteArray()) }
        }
        if (connection.responseCode !in HttpURLConnection.HTTP_OK..LAST_GOOD_STATUS) return null
        val text = connection.inputStream.use { it.readBytes().decodeToString() }
        return if (text.isBlank()) JsonNull else DataJson.parseToJsonElement(text)
    }

    companion object {
        private const val ADDRESS = "http://127.0.0.1:54321"
        private const val LAST_GOOD_STATUS = 299

        /** Opens the database as [persona] with the shared [password], or as a visitor when it is null. */
        fun open(publicKey: String, persona: String?, password: String?): LocalDatabase {
            val visitor = LocalDatabase(publicKey, token = null)
            if (persona == null) return visitor
            val signIn = visitor.ask(
                "auth/v1/token?grant_type=password",
                """{"email":"$persona@personas.test","password":"$password"}""",
            )
            val token = checkNotNull(signIn) { "$persona could not sign in locally" }.jsonObject.getValue("access_token")
            return LocalDatabase(publicKey, token.jsonPrimitive.content)
        }
    }
}
