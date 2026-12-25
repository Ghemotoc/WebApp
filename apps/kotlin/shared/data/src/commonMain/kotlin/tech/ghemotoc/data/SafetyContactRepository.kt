/*
 * The emergency number and helplines for the reader's country (APPS-3d; S1-E10-13a on the website).
 * Who calls it: the Report sheet, above the reasons, through GhemotocBackend.safetyContacts.
 * What it calls next: safety_contacts_for(), and the website for the country of a signed-out reader.
 *
 * Numbers come only from the database, never from the app, so staff can correct one at once.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.withTimeoutOrNull
import tech.ghemotoc.core.database.SafetyContactKind
import tech.ghemotoc.core.database.SafetyContactsForRpc

/**
 * How long to wait for the website to say the country, in milliseconds. Short, because someone in
 * danger may be waiting: after it, the international directories show and the reader can pick a
 * country.
 */
private const val COUNTRY_WAIT_MILLIS = 3_000L

/**
 * One line to call or open.
 * @property openingHoursRo the hours in Romanian; when null, show [openingHours].
 */
data class SafetyContact(
    val kind: SafetyContactKind,
    val label: String,
    val phoneNumber: String?,
    val link: String?,
    val openingHours: String?,
    val openingHoursRo: String?,
)

/**
 * The contacts to show.
 * @property countryCode the country they are for, or null when they are the international
 *   directories; the sheet then also says to call the local emergency number.
 */
data class SafetyContacts(val countryCode: String?, val contacts: List<SafetyContact>) {
    /** False for a country whose emergency number we don't have: the local number comes first (S1-E10-24). */
    val hasEmergencyNumber: Boolean
        get() = contacts.any { it.kind == SafetyContactKind.EMERGENCY && it.phoneNumber != null }
}

/** Reads the safety contacts. */
class SafetyContactRepository internal constructor(
    private val calls: DatabaseCalls,
    private val connection: ConnectionSource,
) {
    /**
     * The contacts for [chosenCountry] (two letters, from "Wrong country?"), or for the reader:
     * the account's country, else the connection's.
     */
    suspend fun forReader(chosenCountry: String? = null): DataResult<SafetyContacts> {
        // Step 1: the chosen country, or the account's, which the database knows.
        val first = read(chosenCountry)
        val needsConnection = when (first) {
            is DataResult.Success -> chosenCountry == null && first.value.countryCode == null
            is DataResult.Failure -> false
        }
        if (!needsConnection) return first
        // Step 2: signed out, or an account with no covered country: the country of this connection.
        val place = withTimeoutOrNull(COUNTRY_WAIT_MILLIS) { connection.read() }
        val connectionCountry = place?.country ?: return first
        val second = read(connectionCountry)
        // Step 3: a failed second read still leaves the directories to show.
        return if (second is DataResult.Success) second else first
    }

    /** One call to the database. */
    private suspend fun read(country: String?): DataResult<SafetyContacts> {
        val args = SafetyContactsForRpc.Args(wantedCountry = country)
        val rows = calls.call(
            SafetyContactsForRpc.NAME,
            args,
            SafetyContactsForRpc.Args.serializer(),
            SafetyContactsForRpc.result,
        )
        return rows.map { found ->
            SafetyContacts(found.firstOrNull()?.countryCode, found.mapNotNull { it.toContact() })
        }
    }
}

/** The row as a contact, or null for a row without a kind or a name, which the table never holds. */
private fun SafetyContactsForRpc.Row.toContact(): SafetyContact? {
    val rowKind = kind ?: return null
    val rowLabel = label ?: return null
    return SafetyContact(rowKind, rowLabel, phoneNumber, link, openingHours, openingHoursRo)
}
