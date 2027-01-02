/*
 * Reads the library of writing prompts (S1-E16-83; the website's src/features/prompts/api/ and
 * src/lib/promptLibrary.ts).
 * Who calls it: the pages in this folder.
 * What it calls next: four database functions that visitors may ask too. They leave out prompts that
 * aren't checked yet, and every story this reader may not see.
 */
package tech.ghemotoc.ui.prompts

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import tech.ghemotoc.core.database.LibraryPromptPageRpc
import tech.ghemotoc.core.database.PromptLibraryListRpc
import tech.ghemotoc.core.database.PromptLibraryPageRpc
import tech.ghemotoc.core.database.RandomLibraryPromptRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.stories.StoryCardAnswer

/**
 * What a prompt is for.
 *
 * @property key the database's word; @property address the word in the website's address;
 * @property category the kind of writing a new story from it starts with, or null when the writer picks.
 */
enum class WritingKind(val key: String, val address: String, val category: String?) {
    Story("story", "stories", null),
    Poem("poem", "poems", "poetry"),
    Play("play", "plays", "plays"),
    ;

    companion object {
        /** The kind called [key], or null for any other word. */
        fun named(key: String): WritingKind? = entries.firstOrNull { it.key == key }
    }
}

/** The topics of each kind, in the order the website shows them (topicsOfKind in src/lib/promptLibrary.ts). */
val topicsOfKind: Map<WritingKind, List<String>> = mapOf(
    WritingKind.Story to listOf(
        "fantasy", "romance", "dialogue", "comedy", "mystery", "horror", "sci-fi", "characters", "first-lines",
        "your-novel", "adventure", "fairy-tales", "family", "friends", "school", "history", "animals", "twists",
        "everyday-life",
    ),
    WritingKind.Poem to listOf(
        "love", "sad", "nature", "friendship", "family", "short-poems", "feelings", "missing-you",
        "for-somebody", "animals", "childhood", "home", "food", "city", "night", "time", "small-things",
        "people", "work", "the-world",
    ),
    WritingKind.Play to listOf(
        "two-people", "monologue", "short-plays", "comedy", "love", "mystery", "family", "friends", "school",
        "work", "strangers", "one-room", "fantasy", "history",
    ),
)

/** How many stories were written from a prompt that this reader may see. @property other essays and the like. */
@Serializable
data class WrittenFromPrompt(val story: Int = 0, val poem: Int = 0, val play: Int = 0, val other: Int = 0) {
    /** Every one of them. */
    val total: Int get() = story + poem + play + other

    /** The one kind they all are, or null for a mix. */
    val onlyKind: WritingKind?
        get() = when (total) {
            0 -> null
            story -> WritingKind.Story
            poem -> WritingKind.Poem
            play -> WritingKind.Play
            else -> null
        }
}

/**
 * One prompt of the library.
 *
 * @property number its number in an address; it stays when the name changes.
 * @property wordsLanguage the language of the name and the words: English where it has no translation yet.
 * @property kindKey story, poem or play; @property topic one of [topicsOfKind].
 */
@Serializable
data class LibraryPrompt(
    @SerialName("prompt_id") val promptId: String,
    val number: Int,
    val name: String,
    val words: String,
    @SerialName("words_language") val wordsLanguage: String = "en",
    @SerialName("writing_kind") val kindKey: String,
    val topic: String,
    val written: WrittenFromPrompt = WrittenFromPrompt(),
) {
    /** What it is for; a kind this version doesn't know is treated as a story. */
    val kind: WritingKind get() = WritingKind.named(kindKey) ?: WritingKind.Story
}

/** How many prompts each topic has, by kind and topic. */
typealias TopicCounts = Map<String, Map<String, Int>>

/** The topics of [kind] that have a prompt, in the website's order. */
fun TopicCounts.topicsOf(kind: WritingKind): List<String> =
    topicsOfKind.getValue(kind).filter { (this[kind.key]?.get(it) ?: 0) > 0 }

/**
 * The page Writing prompts.
 *
 * @property card a prompt by chance; @property week the prompt of this week with its stories, or null;
 * @property kinds five prompts of each kind, and a kind without prompts is missing.
 */
@Serializable
data class LibraryPage(
    val card: LibraryPrompt,
    val week: PromptAnswer? = null,
    val kinds: Map<String, List<LibraryPrompt>> = emptyMap(),
    val topics: TopicCounts = emptyMap(),
)

/** The prompts of a kind or a topic. @property prompts every prompt of a topic, or the first 24 of a kind. */
@Serializable
data class LibraryList(val prompts: List<LibraryPrompt> = emptyList(), val topics: TopicCounts = emptyMap())

/**
 * One prompt with the stories written from it.
 *
 * @property isListed false once it was taken out: nobody can start from it any more.
 * @property stories at most 20, the newest first.
 */
@Serializable
data class OneLibraryPrompt(
    val prompt: LibraryPrompt,
    @SerialName("is_listed") val isListed: Boolean = true,
    val stories: List<StoryCardAnswer> = emptyList(),
)

/** What a prompt by chance has to be. Null is any. */
data class PromptWish(val kind: WritingKind? = null, val topic: String? = null)

/** Reads the library. @param language the app's language. */
class PromptLibraryRepository(private val calls: DatabaseCalls, private val language: String) {
    /** The page. @return null while the library has no prompt in the language. */
    suspend fun page(): DataResult<LibraryPage?> = calls.call(
        PromptLibraryPageRpc.NAME,
        PromptLibraryPageRpc.Args(wantedLanguage = language),
        PromptLibraryPageRpc.Args.serializer(),
        LibraryPage.serializer().nullable,
    )

    /** The prompts of a kind. @param topic one of its topics, or null for any. @return null when there are none. */
    suspend fun list(kind: WritingKind, topic: String?): DataResult<LibraryList?> = calls.call(
        PromptLibraryListRpc.NAME,
        PromptLibraryListRpc.Args(wantedKind = kind.key, wantedLanguage = language, wantedTopic = topic),
        PromptLibraryListRpc.Args.serializer(),
        LibraryList.serializer().nullable,
    )

    /** One prompt by its number. @return null when there is none. */
    suspend fun one(number: Int): DataResult<OneLibraryPrompt?> = calls.call(
        LibraryPromptPageRpc.NAME,
        LibraryPromptPageRpc.Args(promptNumber = number.toDouble(), wantedLanguage = language),
        LibraryPromptPageRpc.Args.serializer(),
        OneLibraryPrompt.serializer().nullable,
    )

    /** A prompt by chance. @param butNot the number of the one on screen. @return null when there is no other. */
    suspend fun random(wish: PromptWish, butNot: Int): DataResult<LibraryPrompt?> = calls.call(
        RandomLibraryPromptRpc.NAME,
        RandomLibraryPromptRpc.Args(
            butNot = butNot.toDouble(),
            wantedKind = wish.kind?.key,
            wantedLanguage = language,
            wantedTopic = wish.topic,
        ),
        RandomLibraryPromptRpc.Args.serializer(),
        LibraryPrompt.serializer().nullable,
    )
}

/** An address ends with the prompt's number; a name may stand before it, such as "the-quiet-dragon-2". */
private val promptAddress = Regex("^(?:[a-z0-9-]{0,80}-)?([1-9]\\d{0,5})$")

/** The number in a prompt's [address], or null when it has none. */
fun promptNumberOf(address: String): Int? = promptAddress.find(address)?.groupValues?.get(1)?.toIntOrNull()
