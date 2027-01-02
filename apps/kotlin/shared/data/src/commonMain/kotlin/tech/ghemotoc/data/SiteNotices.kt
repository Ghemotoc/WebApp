/*
 * The notice staff can put over every page, such as "We repair something until 18:00" (S1-E16-101;
 * the website's NoticeStrip, stories S1-E11-10 and NOTICE-1).
 * Who calls it: NoticeOverPage, on every screen, through GhemotocBackend.siteNotices.
 * What it calls next: website_content(), which answers with live notices only, and the website for
 * the country the connection comes from.
 */
package tech.ghemotoc.data

import kotlin.time.Duration.Companion.minutes
import kotlin.time.TimeMark
import kotlin.time.TimeSource
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.serialization.Serializable
import tech.ghemotoc.core.database.WebsiteContentRpc

/** How long an answer is right. A notice says that something is down, so it can't wait for a new start. */
private val STAYS_RIGHT = 5.minutes

/** The language a notice always has. */
private const val WRITTEN_FIRST_IN = "en"

/** What a notice is about, which gives it its color. */
enum class NoticeKind { News, Contest, Important }

/**
 * One live notice.
 *
 * @property key changes when staff publish it again, so a notice that was closed can come back.
 * @property language the language of [text].
 * @property link a page of the website, "/contests", or null.
 * @property isForHome shown on Home only.
 * @property isForMembers shown to members only.
 */
data class SiteNotice(
    val key: String,
    val text: String,
    val language: String,
    val link: String?,
    val kind: NoticeKind,
    val isForHome: Boolean,
    val isForMembers: Boolean,
    val showFrom: String,
)

/** What staff wrote, as the website's noticeContentSchema has it. */
@Serializable
private data class NoticeContent(
    val texts: Map<String, String>,
    val link: String? = null,
    val noticeType: String,
    val showOn: String,
    val audience: String = "everyone",
)

/** Knows the live notices and which ones the reader closed since the app was started. */
class SiteNotices internal constructor(
    private val calls: DatabaseCalls,
    private val connection: ConnectionSource,
    private val clock: TimeSource = TimeSource.Monotonic,
) {
    private val currentLive = MutableStateFlow<List<SiteNotice>>(emptyList())

    /** The live notices, or none before the first answer. */
    val live: StateFlow<List<SiteNotice>> = currentLive.asStateFlow()

    private val currentClosed = MutableStateFlow<Set<String>>(emptySet())

    /** The keys of the closed notices. Nothing is kept on the phone. */
    val closed: StateFlow<Set<String>> = currentClosed.asStateFlow()

    private var readAt: TimeMark? = null
    private var readIn: String? = null
    private val reading = Mutex()

    /** Asks again in [language] when the last answer is older than five minutes. Without an answer the older one stays. */
    suspend fun refresh(language: String) {
        // A page that opens while another one asks waits for that answer, and asks itself if the other page closed.
        reading.withLock {
            val isRight = readIn == language && readAt?.let { it.elapsedNow() < STAYS_RIGHT } == true
            if (!isRight) read(language)
        }
    }

    private suspend fun read(language: String) {
        val args = WebsiteContentRpc.Args(
            visitorCountry = connection.read().country,
            wantedKind = "notice",
            wantedLanguage = language,
        )
        val answer = calls.call(WebsiteContentRpc.NAME, args, WebsiteContentRpc.Args.serializer(), WebsiteContentRpc.result)
        if (answer !is DataResult.Success) return
        currentLive.value = answer.value.mapNotNull(::siteNotice)
        readAt = clock.markNow()
        readIn = language
    }

    /** Hides [notice] until the app is started again or staff publish it anew. */
    fun close(notice: SiteNotice) = currentClosed.update { it + notice.key }
}

/**
 * The notice for a page, or null: the newest one that fits, unless the reader closed it. An older
 * one never takes the place of a closed one (the website's rule).
 */
fun noticeForPage(live: List<SiteNotice>, closed: Set<String>, isHome: Boolean, isMember: Boolean): SiteNotice? =
    live.filter { (isHome || !it.isForHome) && (isMember || !it.isForMembers) }
        .maxByOrNull { it.showFrom }
        ?.takeUnless { it.key in closed }

/** The notice in [row], or null for one that this version can't read or that has no words. */
private fun siteNotice(row: WebsiteContentRpc.Row): SiteNotice? {
    val stored = row.content ?: return null
    val content = runCatching { DataJson.decodeFromJsonElement(NoticeContent.serializer(), stored) }.getOrNull() ?: return null
    val language = row.languageCode ?: WRITTEN_FIRST_IN
    val text = content.texts[language]?.takeUnless { it.isBlank() } ?: return null
    return SiteNotice(
        key = "${row.marketCode}:${row.entryKey}:${row.showFrom}",
        text = text,
        language = language,
        link = content.link?.takeUnless { it.isBlank() },
        kind = kindNamed(content.noticeType) ?: return null,
        isForHome = content.showOn == "home",
        isForMembers = content.audience == "members",
        showFrom = row.showFrom.orEmpty(),
    )
}

private fun kindNamed(name: String): NoticeKind? = NoticeKind.entries.firstOrNull { it.name.equals(name, ignoreCase = true) }
