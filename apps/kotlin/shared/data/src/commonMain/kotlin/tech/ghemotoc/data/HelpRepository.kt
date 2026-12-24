/*
 * The help pages and questions staff publish from the CMS (S1-E16-22; on the website
 * src/features/website/, stories S1-E11-12 and CMS-4).
 * Who calls it: Help center, a topic and a help page, through GhemotocBackend.help.
 * What it calls next: website_content(), which answers with live entries only, in the reader's
 * language or, where a page isn't translated yet, in English.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import tech.ghemotoc.core.database.WebsiteContentRpc

/** Texts that aren't translated yet come in English. */
private const val WRITTEN_FIRST_IN = "en"

/**
 * One help page.
 *
 * @property key its name in the CMS, such as "schedule-a-chapter".
 * @property section the topic it belongs to.
 * @property body the text in Markdown.
 * @property language the language it is written in.
 * @property updated when this text went live (ISO 8601), or null.
 */
data class HelpPage(
    val key: String,
    val title: String,
    val section: String,
    val body: String,
    val language: String = WRITTEN_FIRST_IN,
    val updated: String? = null,
)

/** One question of the Help page, with its [answer] in Markdown and the [language] of both. */
data class HelpQuestion(val key: String, val question: String, val answer: String, val language: String = WRITTEN_FIRST_IN)

/** Everything Help holds. */
data class HelpContent(val pages: List<HelpPage>, val questions: List<HelpQuestion>) {
    /** The topics in the order their first page has, each with its pages. */
    val topics: Map<String, List<HelpPage>> get() = pages.groupBy { it.section }
}

/** The part of a help page's content the apps use. */
@Serializable
private data class PageContent(val title: String, val section: String, val body: String)

/** The part of a question's content the apps use. */
@Serializable
private data class QuestionContent(val question: String, val answer: String, val showOn: String = "help")

/** A country's own legal text is a help page with this name; it stands under the legal pages instead. */
private const val LEGAL_PREFIX = "legal-"

/** Questions for the website's home page only. */
private const val HOME_ONLY = "home"

/** Reads Help, and keeps it while the app runs: three pages in a row show parts of the same answer. */
class HelpRepository internal constructor(private val calls: DatabaseCalls, private val connection: ConnectionSource) {
    private val kept = mutableMapOf<String, HelpContent>()

    /** Help in [language]; the kept answer first, unless [isFresh] asks again. */
    suspend fun read(language: String, isFresh: Boolean = false): DataResult<HelpContent> {
        // Step 1: what was read a moment ago is still right.
        kept[language]?.takeUnless { isFresh }?.let { return DataResult.Success(it) }

        // Step 2: the country only picks a country's own wording, so without one Help still reads.
        val country = connection.read().country
        val pages = when (val answer = entries("help_page", country, language)) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value.mapNotNull(::helpPage)
        }
        val questions = when (val answer = entries("question", country, language)) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> answer.value.mapNotNull(::helpQuestion)
        }

        // Step 3: keep it.
        return DataResult.Success(HelpContent(pages, questions).also { kept[language] = it })
    }

    private suspend fun entries(kind: String, country: String?, language: String): DataResult<List<WebsiteContentRpc.Row>> =
        calls.call(
            WebsiteContentRpc.NAME,
            WebsiteContentRpc.Args(visitorCountry = country, wantedKind = kind, wantedLanguage = language),
            WebsiteContentRpc.Args.serializer(),
            WebsiteContentRpc.result,
        )
}

/** The page in [row], or null for a legal text or an entry this app can't read. */
private fun helpPage(row: WebsiteContentRpc.Row): HelpPage? {
    val key = row.entryKey?.takeUnless { it.startsWith(LEGAL_PREFIX) } ?: return null
    val content = readContent(PageContent.serializer(), row.content) ?: return null
    return HelpPage(key, content.title, content.section, content.body, row.languageCode ?: WRITTEN_FIRST_IN, row.showFrom)
}

/** The question in [row], or null for one that only the home page shows. */
private fun helpQuestion(row: WebsiteContentRpc.Row): HelpQuestion? {
    val key = row.entryKey ?: return null
    val content = readContent(QuestionContent.serializer(), row.content)?.takeUnless { it.showOn == HOME_ONLY } ?: return null
    return HelpQuestion(key, content.question, content.answer, row.languageCode ?: WRITTEN_FIRST_IN)
}

/** Reads one entry's content; one entry written wrong must not take the whole of Help away. */
private fun <T> readContent(serializer: KSerializer<T>, content: JsonElement?): T? =
    content?.let { runCatching { DataJson.decodeFromJsonElement(serializer, it) }.getOrNull() }
