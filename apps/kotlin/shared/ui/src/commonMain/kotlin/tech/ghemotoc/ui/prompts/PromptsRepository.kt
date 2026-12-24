/*
 * Reads the writing prompts and the stories written from them (S1-E16-31; the website's
 * src/features/hub/api/promptsPage.ts).
 * Who calls it: PromptsViewModel; the story page's Details, for a prompt's short name.
 * What it calls next: prompts_page(), which leaves out a prompt still to come and every story this
 * reader may not see (drafts, moderated ones, above their rating, across a block).
 */
package tech.ghemotoc.ui.prompts

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.ListSerializer
import tech.ghemotoc.core.database.PromptsPageRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.stories.StoryCardAnswer

/** The kind of a prompt that runs for a week; the other kind belongs to a campaign. */
internal const val WEEKLY_PROMPT = "weekly"

/** Where a prompt without words in the reader's language has them. */
private const val MAIN_LANGUAGE = "en"

/**
 * One prompt with its stories.
 *
 * @property wordsLanguage the language the words are in: the reader's, or English without a translation.
 * @property tagName its short name, the tag its stories carry; null when it has none.
 * @property startsOn its first day, YYYY-MM-DD, by the calendar of Romania.
 * @property endsOn its last day.
 * @property isCurrent true while today is one of its days.
 * @property campaignSlug the campaign's page, the part after /c/; null when there is none to open.
 * @property total how many stories this reader may see, also beyond the ones that came.
 * @property stories at most 20, the newest first.
 */
@Serializable
data class PromptAnswer(
    @SerialName("prompt_id") val promptId: String,
    @SerialName("prompt_kind") val kind: String = WEEKLY_PROMPT,
    val words: String,
    @SerialName("words_language") val wordsLanguage: String = MAIN_LANGUAGE,
    @SerialName("tag_name") val tagName: String? = null,
    @SerialName("starts_on") val startsOn: String,
    @SerialName("ends_on") val endsOn: String,
    @SerialName("is_current") val isCurrent: Boolean = false,
    @SerialName("campaign_slug") val campaignSlug: String? = null,
    val total: Int = 0,
    val stories: List<StoryCardAnswer> = emptyList(),
)

/** The prompts. */
class PromptsRepository(private val calls: DatabaseCalls) {
    /**
     * Every prompt that has started.
     *
     * @param language the app's language, such as "ro".
     * @return this week's prompt first, then a campaign that runs today, then the earlier ones, the newest first.
     */
    suspend fun started(language: String): DataResult<List<PromptAnswer>> = calls.call(
        PromptsPageRpc.NAME,
        PromptsPageRpc.Args(wantedLanguage = language),
        PromptsPageRpc.Args.serializer(),
        ListSerializer(PromptAnswer.serializer()),
    )
}

/** The prompt of this week: the first weekly one that still runs, or null. */
fun promptOfTheWeek(prompts: List<PromptAnswer>): PromptAnswer? =
    prompts.firstOrNull { it.isCurrent && it.kind == WEEKLY_PROMPT }

/**
 * A prompt's short name, the tag of its stories.
 *
 * @param names its names by language.
 * @return the name in [language], else the English one, else null.
 */
fun promptTag(names: Map<String, String>, language: String): String? = names[language] ?: names[MAIN_LANGUAGE]
