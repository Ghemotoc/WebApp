/*
 * What the Join screen needs to know before someone joins (APPS-3f): the live Terms and Privacy
 * notice, the switches and the age rule of the country they join from.
 * Who calls it: JoinFlow in :shared:ui, through GhemotocBackend.joinRules.
 * What it calls next: TableReads, and the website for the country (ConnectionSource).
 *
 * It follows the website's useSignUpContext(). The database applies every rule again when the
 * account is made; asking first lets the screen say plainly why someone can't join, before
 * anything they typed leaves the phone.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonPrimitive
import tech.ghemotoc.core.rules.AgeRule
import tech.ghemotoc.core.rules.UNKNOWN_REGION
import tech.ghemotoc.core.rules.ruleFor

/** The countries that need the age check when the setting can't be read (Robert, 12 Dec 2026). */
private val decidedAgeCheckCountries = listOf("GB", "AU", "BR")

/** The language of a legal text that doesn't exist in the reader's own. */
private const val FALLBACK_LANGUAGE = "en"

/**
 * The rules for one person joining now.
 * @property country the country of this connection, or null when it isn't known.
 * @property ageRule the ages of that country, or of its province or state where it has its own
 *   (REGION-1); null when they couldn't be read.
 * @property isAdultsOnly true while only adults may join.
 * @property needsAgeCheck true in a country where the law asks for an age check.
 * @property isAgeCheckLive true once that check runs; until then those countries are closed.
 */
data class JoinRules(
    val termsVersionId: String,
    val privacyVersionId: String,
    val country: String?,
    val ageRule: AgeRule?,
    val isAdultsOnly: Boolean,
    val needsAgeCheck: Boolean,
    val isAgeCheckLive: Boolean,
)

/** One switch. */
@Serializable
internal data class FlagRow(val key: String, @SerialName("is_enabled") val isEnabled: Boolean)

@Serializable
private data class SettingRow(val key: String, val value: JsonElement? = null)

@Serializable
private data class LegalRow(
    val id: String,
    val language: String,
    @SerialName("published_at") val publishedAt: String,
    @SerialName("version_label") val versionLabel: String,
    @SerialName("legal_documents") val document: LegalDocument,
)

@Serializable
private data class LegalDocument(val slug: String)

@Serializable
private data class AgeRuleRow(
    val id: String,
    @SerialName("country_code") val countryCode: String,
    @SerialName("region_code") val regionCode: String,
    @SerialName("minimum_age") val minimumAge: Int,
    @SerialName("parental_consent_below") val parentalConsentBelow: Int,
    @SerialName("signup_blocked_below") val signupBlockedBelow: Int? = null,
)

/** Reads the joining rules. */
class JoinRulesRepository internal constructor(
    private val tables: TableReads,
    private val connection: ConnectionSource,
) {
    /**
     * The rules now.
     * @param language the interface language, for the legal texts the screen links to.
     */
    suspend fun read(language: String): DataResult<JoinRules> = coroutineScope {
        // Step 1: ask for everything at once.
        val flagRows = async { tables.rows("feature_flags", "key,is_enabled", FlagRow.serializer()) }
        val settingRows = async { tables.rows("settings", "key,value", SettingRow.serializer()) }
        val ageRows = async { tables.rows("country_age_rules", AGE_COLUMNS, AgeRuleRow.serializer()) }
        val legalRows = async { tables.rows("legal_document_versions", LEGAL_COLUMNS, LegalRow.serializer()) }
        val place = connection.read()
        // Step 2: without the legal texts or the switches nobody can join, so the screen says so.
        val legal = when (val answer = legalRows.await()) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value
        }
        val flags = when (val answer = flagRows.await()) {
            is DataResult.Failure -> return@coroutineScope answer
            is DataResult.Success -> answer.value
        }
        val terms = currentVersion(legal, "terms", language)
        val privacy = currentVersion(legal, "privacy", language)
        if (terms == null || privacy == null) return@coroutineScope DataResult.Failure(DataProblem.Unknown)
        // Step 3: the rest has a safe answer when it can't be read; the database checks again.
        val ages = ageRows.await().orEmptyList().map { it.toRule() }
        val checkCountries = ageCheckCountries(settingRows.await().orEmptyList())
        val country = place.country?.uppercase()
        DataResult.Success(
            JoinRules(
                termsVersionId = terms.id,
                privacyVersionId = privacy.id,
                country = country,
                // Without a known province or state the strictest ages count, as sign_up_region() does.
                ageRule = ruleFor(ages, country, place.region ?: UNKNOWN_REGION),
                isAdultsOnly = flags.isOn("adults_only", otherwise = true),
                needsAgeCheck = flags.isOn("date_of_birth_rules", otherwise = false) && country in checkCountries,
                isAgeCheckLive = flags.isOn("didit_live", otherwise = false),
            ),
        )
    }
}

private const val AGE_COLUMNS =
    "id,country_code,region_code,minimum_age,parental_consent_below,signup_blocked_below"

/** "!inner" joins each version to its document, whose slug says which text it is. */
private const val LEGAL_COLUMNS = "id,language,published_at,version_label,legal_documents!inner(slug)"

/** The rows, or none when they couldn't be read. */
private fun <T> DataResult<List<T>>.orEmptyList(): List<T> =
    when (this) {
        is DataResult.Success -> value
        is DataResult.Failure -> emptyList()
    }

/** A switch by name, or [otherwise] when there is no such row. */
internal fun List<FlagRow>.isOn(key: String, otherwise: Boolean): Boolean =
    firstOrNull { it.key == key }?.isEnabled ?: otherwise

/** The age-check countries from the settings, or the ones decided. */
private fun ageCheckCountries(settings: List<SettingRow>): List<String> {
    val value = settings.firstOrNull { it.key == "age_check_countries" }?.value
    val words = (value as? JsonArray)?.mapNotNull { (it as? JsonPrimitive)?.content?.uppercase() }
    return words ?: decidedAgeCheckCountries
}

/**
 * The live version of a legal text: the newest one, in the reader's language when it exists, else
 * in English (src/features/legal/lib/chooseLegalVersion.ts). A version not live yet never comes back.
 */
private fun currentVersion(rows: List<LegalRow>, slug: String, language: String): LegalRow? {
    val versions = rows.filter { it.document.slug == slug }
    // The database writes every moment the same way, so the latest text is the latest moment.
    val newestLabel = versions.maxByOrNull { it.publishedAt }?.versionLabel ?: return null
    val newest = versions.filter { it.versionLabel == newestLabel }
    return newest.firstOrNull { it.language == language }
        ?: newest.firstOrNull { it.language == FALLBACK_LANGUAGE }
        ?: newest.first()
}

/** The row as the age rules read it. */
private fun AgeRuleRow.toRule(): AgeRule =
    AgeRule(id, countryCode, regionCode, minimumAge, parentalConsentBelow, signupBlockedBelow)
