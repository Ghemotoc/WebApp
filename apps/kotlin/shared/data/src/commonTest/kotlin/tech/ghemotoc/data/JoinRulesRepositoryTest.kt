/* What the Join screen is told before someone joins (APPS-3f). */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.builtins.ListSerializer
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue

/** Answers each table with prepared JSON; a table without an answer can't be reached. */
private class FakeTables(private val answers: Map<String, String>) : TableReads {
    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)

    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> {
        val text = answers[table] ?: return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(DataJson.decodeFromString(ListSerializer(row), text))
    }
}

private fun legal(id: String, slug: String, language: String, label: String, day: String) =
    """{"id":"$id","language":"$language","published_at":"2026-$day","version_label":"$label",
    "legal_documents":{"slug":"$slug"}}"""

private val legalTexts = listOf(
    legal("terms-old-ro", "terms", "ro", "0.9", "11-01"),
    legal("terms-new-en", "terms", "en", "1.0", "12-01"),
    legal("privacy-en", "privacy", "en", "1.6", "12-02"),
    legal("privacy-ro", "privacy", "ro", "1.6", "12-02"),
).joinToString(",", "[", "]")

private const val FLAGS =
    """[{"key":"adults_only","is_enabled":false},{"key":"date_of_birth_rules","is_enabled":true}]"""
private const val AGES =
    """[{"id":"1","country_code":"AU","region_code":"","minimum_age":13,
      "parental_consent_below":16,"signup_blocked_below":16},
    {"id":"2","country_code":"ZZ","region_code":"","minimum_age":13,"parental_consent_below":16},
    {"id":"3","country_code":"US","region_code":"","minimum_age":13,"parental_consent_below":13},
    {"id":"4","country_code":"US","region_code":"FL","minimum_age":14,"parental_consent_below":16},
    {"id":"5","country_code":"US","region_code":"ZZ","minimum_age":14,"parental_consent_below":18}]"""

class JoinRulesRepositoryTest {
    private val everything = mapOf(
        "legal_document_versions" to legalTexts,
        "feature_flags" to FLAGS,
        "country_age_rules" to AGES,
        "settings" to """[{"key":"age_check_countries","value":["au"]},{"key":"other","value":3}]""",
    )

    private suspend fun rulesFrom(
        country: String?,
        tables: Map<String, String> = everything,
        region: String? = null,
    ): DataResult<JoinRules> =
        JoinRulesRepository(FakeTables(tables)) { SignUpConnection(country = country, region = region) }.read("ro")

    /** The id of the age rule for a connection from [region] of the US. */
    private suspend fun ruleInTheUs(region: String?): String? =
        assertIs<DataResult.Success<JoinRules>>(rulesFrom("US", region = region)).value.ageRule?.id

    @Test
    fun aStateWithAgesOfItsOwnUsesThem() = runTest {
        assertEquals("4", ruleInTheUs("FL"))
        assertEquals("3", ruleInTheUs("TX"))
    }

    @Test
    fun anUnknownStateUsesTheStrictestAgesOfTheCountry() = runTest {
        assertEquals("5", ruleInTheUs(null))
    }

    @Test
    fun theNewestLegalTextsAreUsedInTheReadersLanguageOrElseInEnglish() = runTest {
        val rules = assertIs<DataResult.Success<JoinRules>>(rulesFrom("RO")).value
        assertEquals("terms-new-en", rules.termsVersionId)
        assertEquals("privacy-ro", rules.privacyVersionId)
        assertFalse(rules.isAdultsOnly)
        assertFalse(rules.needsAgeCheck)
        assertEquals("ZZ", rules.ageRule?.countryCode)
    }

    @Test
    fun aCountryOnTheAgeCheckListIsClosedUntilTheCheckRuns() = runTest {
        val rules = assertIs<DataResult.Success<JoinRules>>(rulesFrom("AU")).value
        assertTrue(rules.needsAgeCheck)
        assertFalse(rules.isAgeCheckLive)
        assertEquals(16, rules.ageRule?.signupBlockedBelow)
    }

    @Test
    fun theDecidedCountriesStandInForASettingThatCannotBeRead() = runTest {
        val rules = assertIs<DataResult.Success<JoinRules>>(rulesFrom("BR", everything - "settings")).value
        assertTrue(rules.needsAgeCheck)
    }

    @Test
    fun withoutTheLegalTextsOrTheSwitchesNobodyIsAskedToJoin() = runTest {
        assertEquals(DataResult.Failure(DataProblem.Offline), rulesFrom("RO", everything - "legal_document_versions"))
        assertEquals(DataResult.Failure(DataProblem.Offline), rulesFrom("RO", everything - "feature_flags"))
        val noTerms = everything + ("legal_document_versions" to "[]")
        assertEquals(DataResult.Failure(DataProblem.Unknown), rulesFrom("RO", noTerms))
    }
}
