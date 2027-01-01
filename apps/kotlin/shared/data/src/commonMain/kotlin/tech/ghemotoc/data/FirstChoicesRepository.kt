/*
 * The first choices after joining, which Settings › What you like changes later (S1-E16-37; on the
 * website src/features/onboarding/api/, story S1-E2-06).
 * Who calls it: FirstChoicesModel, LikesModel and Home, through GhemotocBackend.firstChoices.
 * What it calls next: my_onboarding(), the regions table, onboarding_topics(), and the functions
 * that save one choice each.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.FinishOnboardingRpc
import tech.ghemotoc.core.database.MyOnboardingRpc
import tech.ghemotoc.core.database.OnboardingTopicsRpc
import tech.ghemotoc.core.database.SaveMyPreferencesRpc
import tech.ghemotoc.core.database.SaveMyRegionRpc

/**
 * What the member chose so far.
 *
 * @property isDue the steps weren't finished yet.
 * @property ageBand such as "16_to_17"; never the year of birth.
 * @property regionCode the county, or null.
 */
@Serializable
data class FirstChoices(
    @SerialName("is_due") val isDue: Boolean = false,
    @SerialName("has_handle") val hasHandle: Boolean = false,
    @SerialName("age_band") val ageBand: String? = null,
    @SerialName("country_code") val countryCode: String? = null,
    @SerialName("region_code") val regionCode: String? = null,
    @SerialName("adults_may_message") val adultsMayMessage: Boolean = false,
    @SerialName("read_categories") val readCategories: Set<String> = emptySet(),
    @SerialName("write_categories") val writeCategories: Set<String> = emptySet(),
    @SerialName("topic_tag_ids") val topicTagIds: Set<String> = emptySet(),
) {
    /** 16 or 17: they choose about messages from adults. */
    val isTeen: Boolean get() = ageBand == "16_to_17"

    /** Under 18: the steps end with staying safe. */
    val isUnder18: Boolean get() = isTeen || ageBand == "13_to_15"
}

/** A county. @property nameRo and [nameEn] its name in Romanian and in every other language. */
@Serializable
data class County(
    val code: String,
    @SerialName("country_code") val countryCode: String,
    @SerialName("name_ro") val nameRo: String,
    @SerialName("name_en") val nameEn: String,
)

/** A topic to pick. @property id its tag. */
data class Topic(val id: String, val name: String)

/** The choices with everything there is to pick from. @property counties those of the member's country. */
data class ChoicesPage(val mine: FirstChoices, val counties: List<County>, val topics: List<Topic>)

/** Reads the choices and saves them one by one. */
class FirstChoicesRepository internal constructor(private val calls: DatabaseCalls, private val tables: TableReads) {
    /** What the member chose; empty when signed out. */
    suspend fun mine(): DataResult<FirstChoices> = calls.call(MyOnboardingRpc.NAME, null, FirstChoices.serializer())

    /** The choices and what there is to pick, with the topics in [language]. */
    suspend fun page(language: String): DataResult<ChoicesPage> = coroutineScope {
        val topics = async { topics(language) }
        val counties = async { tables.rows("regions", "code,country_code,name_ro,name_en", County.serializer()) }
        when (val mine = mine()) {
            is DataResult.Failure -> mine
            is DataResult.Success -> {
                val country = mine.value.countryCode
                // A page without its counties or topics still lets the member choose the rest.
                val offered = (counties.await() as? DataResult.Success)?.value.orEmpty().filter { it.countryCode == country }
                DataResult.Success(ChoicesPage(mine.value, offered, topics.await()))
            }
        }
    }

    /** Sets the county, or takes it off with null. */
    suspend fun saveCounty(code: String?): DataResult<Unit> =
        calls.call(SaveMyRegionRpc.NAME, SaveMyRegionRpc.Args(code), SaveMyRegionRpc.Args.serializer(), SaveMyRegionRpc.result)

    /** Replaces what the member likes to read and write, and the topics. */
    suspend fun saveLikes(likes: FirstChoices): DataResult<Unit> {
        val args = SaveMyPreferencesRpc.Args(
            readCategories = likes.readCategories.toList(),
            topicTagIds = likes.topicTagIds.toList(),
            writeCategories = likes.writeCategories.toList(),
        )
        return calls.call(SaveMyPreferencesRpc.NAME, args, SaveMyPreferencesRpc.Args.serializer(), SaveMyPreferencesRpc.result)
    }

    /** The steps are done, so Home stops offering them. */
    suspend fun finish(): DataResult<Unit> = calls.call(FinishOnboardingRpc.NAME, null, FinishOnboardingRpc.result)

    private suspend fun topics(language: String): List<Topic> {
        val args = OnboardingTopicsRpc.Args(language)
        val answer = calls.call(OnboardingTopicsRpc.NAME, args, OnboardingTopicsRpc.Args.serializer(), OnboardingTopicsRpc.result)
        return (answer as? DataResult.Success)?.value.orEmpty().mapNotNull { row ->
            val id = row.tagId
            val name = row.name
            if (id == null || name == null) null else Topic(id, name)
        }
    }
}
