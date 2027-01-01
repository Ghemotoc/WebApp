/*
 * The words the story screens write for the database's values (APPS-HUB-2).
 * Who calls it: the story page, its Details, Contents and StoryGate.
 * What it calls next: the website's own texts, plus src/locales appStory.json.
 */
package tech.ghemotoc.ui.story

import androidx.compose.runtime.Composable
import androidx.compose.ui.text.intl.Locale
import kotlin.time.Clock
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryMoodAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.api.StoryPageAnswer.Labels.AiDisclosure
import tech.ghemotoc.core.api.StoryPageAnswer.Labels.Rating
import tech.ghemotoc.core.api.StoryPageChapterAnswer
import tech.ghemotoc.core.database.LibraryShelf
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.ui.covers.CoverSource
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.home.interfaceLanguageFor
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__chapterKinds__numbered_poem
import tech.ghemotoc.ui.resources.discovery__card__chapters
import tech.ghemotoc.ui.resources.library__button__readAgain
import tech.ghemotoc.ui.resources.library__continueChapter
import tech.ghemotoc.ui.resources.library__continueChapterNamed
import tech.ghemotoc.ui.resources.library__continueChapter_poem
import tech.ghemotoc.ui.resources.library__shelves__finished
import tech.ghemotoc.ui.resources.library__shelves__mine__completed
import tech.ghemotoc.ui.resources.library__shelves__mine__ongoing
import tech.ghemotoc.ui.resources.library__shelves__reading
import tech.ghemotoc.ui.resources.library__shelves__saved
import tech.ghemotoc.ui.resources.library__startReading
import tech.ghemotoc.ui.resources.reading__storyPage__chapterNumber
import tech.ghemotoc.ui.resources.reading__storyPage__draftChapter
import tech.ghemotoc.ui.resources.reading__storyPage__inLibraries
import tech.ghemotoc.ui.resources.reading__storyPage__namedChapter
import tech.ghemotoc.ui.resources.reading__storyPage__newChapter
import tech.ghemotoc.ui.resources.reading__storyPage__numberedChapter
import tech.ghemotoc.ui.resources.reading__storyPage__poemCountFact
import tech.ghemotoc.ui.resources.reading__storyPage__scheduledChapter
import tech.ghemotoc.ui.resources.reading__storyPage__words
import tech.ghemotoc.ui.resources.writing__aiDisclosure__ai_brainstorming
import tech.ghemotoc.ui.resources.writing__aiDisclosure__no_ai
import tech.ghemotoc.ui.resources.writing__aiDisclosure__partly_ai_written
import tech.ghemotoc.ui.resources.writing__aiDisclosure__undisclosed
import tech.ghemotoc.ui.resources.writing__categories__fiction
import tech.ghemotoc.ui.resources.writing__categories__nonfiction_essays
import tech.ghemotoc.ui.resources.writing__categories__plays
import tech.ghemotoc.ui.resources.writing__categories__poetry
import tech.ghemotoc.ui.resources.writing__rating__13_plus
import tech.ghemotoc.ui.resources.writing__rating__16_plus
import tech.ghemotoc.ui.resources.writing__rating__18_plus
import tech.ghemotoc.ui.resources.writing__rating__all_ages
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.chapterKindName
import tech.ghemotoc.ui.stories.chapterNameInSentence
import tech.ghemotoc.ui.stories.classicAuthorName
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.timeAgo

/** The app's language, such as "sv", for the values the database sends in each. */
@Composable
internal fun interfaceLanguage(): String = interfaceLanguageFor(Locale.current.language)

/** The classic author's name, or the writer's pen name or "@username". */
internal val StoryPageAnswer.shownWriter: String
    @Composable get() = writer.classicAuthor?.let { classicAuthorName(it.name) } ?: coverWriterName(writer.handle, writer.displayName)

/** What the cover rules need. */
internal val StoryPageAnswer.coverSource: CoverSource
    get() = CoverSource(
        storyId = id,
        isDrawn = cover.kind == StoryPageAnswer.Cover.Kind.DRAWN,
        design = cover.design,
        background = cover.background,
        accent = cover.accent,
        style = cover.style,
        titleFont = cover.titleFont,
        uploadedFor = slug.takeIf { cover.kind == StoryPageAnswer.Cover.Kind.UPLOAD },
    )

/** "Everyone", "Young Adult" or "Adult"; two stored ratings read Everyone (S1-E3-15). */
internal fun ratingName(rating: Rating): StringResource = when (rating) {
    Rating.ALL_AGES -> Res.string.writing__rating__all_ages
    Rating.V13_PLUS -> Res.string.writing__rating__13_plus
    Rating.V16_PLUS -> Res.string.writing__rating__16_plus
    Rating.V18_PLUS -> Res.string.writing__rating__18_plus
}

/** How the writer used AI; a label moderators set wins over the writer's own answer. */
internal fun aiUseName(labels: StoryPageAnswer.Labels): StringResource = when {
    labels.aiUndisclosedLabelled -> Res.string.writing__aiDisclosure__undisclosed
    labels.aiDisclosure == AiDisclosure.NO_AI -> Res.string.writing__aiDisclosure__no_ai
    labels.aiDisclosure == AiDisclosure.AI_BRAINSTORMING -> Res.string.writing__aiDisclosure__ai_brainstorming
    else -> Res.string.writing__aiDisclosure__partly_ai_written
}

/** The category's name, or null for one this version doesn't know. */
internal fun categoryName(categorySlug: String): StringResource? = when (categorySlug) {
    "fiction" -> Res.string.writing__categories__fiction
    "poetry" -> Res.string.writing__categories__poetry
    "nonfiction_essays" -> Res.string.writing__categories__nonfiction_essays
    "plays" -> Res.string.writing__categories__plays
    else -> null
}

/** "Ongoing" or "Completed". */
internal fun statusName(status: StoryPageAnswer.CompletionStatus): StringResource = when (status) {
    StoryPageAnswer.CompletionStatus.ONGOING -> Res.string.library__shelves__mine__ongoing
    StoryPageAnswer.CompletionStatus.COMPLETED -> Res.string.library__shelves__mine__completed
}

/** A shelf's name. */
internal fun shelfName(shelf: LibraryShelf): StringResource = when (shelf) {
    LibraryShelf.READING -> Res.string.library__shelves__reading
    LibraryShelf.SAVED -> Res.string.library__shelves__saved
    LibraryShelf.FINISHED -> Res.string.library__shelves__finished
}

/** A mood's name in [language]; English for a language it has no name in yet. */
internal fun StoryMoodAnswer.nameIn(language: String): String =
    if (language == "ro") nameRo else names?.get(language) ?: nameEn

/** The moods' names in the app's language, in the writer's order. */
@Composable
internal fun moodNames(story: StoryPageAnswer): List<String> {
    val language = interfaceLanguage()
    return story.moods.map { it.nameIn(language) }
}

/** "15 chapters", "15 poems" or "24 recipes", or null before the first one. */
@Composable
internal fun chapterCountLine(story: StoryPageAnswer): String? {
    story.cookbook?.let { kind -> return laidOutCountLine(kind, story.laidOutCount(kind)) }
    val count = story.publishedChapters.size
    if (count == 0) return null
    val text = if (story.isPoetry) Res.plurals.reading__storyPage__poemCountFact else Res.plurals.discovery__card__chapters
    return pluralStringResource(text, count, count)
}

/** "32,400 words", or null while a chapter has no count and for a cookbook, whose words say little. */
@Composable
internal fun wordCountLine(story: StoryPageAnswer): String? {
    val words = story.totalWords?.takeIf { story.cookbook == null } ?: return null
    return pluralStringResource(Res.plurals.reading__storyPage__words, words, groupedNumber(words, interfaceLanguage()))
}

/** "In 21 libraries", or null while nobody has saved the story: readers never see a zero (S1-E20-02, S1-E16-72). */
@Composable
internal fun libraryCountLine(story: StoryPageAnswer): String? {
    val count = story.stats?.libraries?.takeIf { it > 0 } ?: return null
    return pluralStringResource(Res.plurals.reading__storyPage__inLibraries, count, groupedNumber(count, interfaceLanguage()))
}

/** "15. The lamp room", "Chapter 15", "Poem 3", "Prologue" or "Prologue: The gate". */
@Composable
internal fun chapterTitle(chapter: StoryPageChapterAnswer, isPoetry: Boolean): String =
    chapterTitle(chapter.kind ?: NUMBERED_CHAPTER, chapter.kindNumber ?: chapter.number, chapter.title.trim(), isPoetry)

/**
 * The same, from the parts of any chapter; the reader's bar uses it too.
 *
 * @param number the chapter's number among those of its [kind].
 * @param title the writer's title without spaces around it, or "" when there is none.
 */
@Composable
internal fun chapterTitle(kind: String, number: Int, title: String, isPoetry: Boolean): String {
    // Step 1: a prologue and the other named parts go by their name, with the title after it.
    if (kind != NUMBERED_CHAPTER) {
        val name = stringResource(chapterKindName(kind))
        val addsNothing = title.isEmpty() || title.equals(name, ignoreCase = true)
        return if (addsNothing) name else stringResource(Res.string.reading__storyPage__namedChapter, name, title)
    }
    // Step 2: a plain chapter has its number, and its title when it has one.
    if (title.isNotEmpty()) return stringResource(Res.string.reading__storyPage__numberedChapter, number, title)
    val unnamed = if (isPoetry) Res.string.common__chapterKinds__numbered_poem else Res.string.reading__storyPage__chapterNumber
    return stringResource(unnamed, number)
}

/** "New · 1 hour ago", "Draft" or "Scheduled". */
@Composable
internal fun chapterFacts(chapter: StoryPageChapterAnswer): String = when (chapter.status) {
    StoryPageChapterAnswer.Status.DRAFT -> stringResource(Res.string.reading__storyPage__draftChapter)
    StoryPageChapterAnswer.Status.SCHEDULED -> stringResource(Res.string.reading__storyPage__scheduledChapter)
    StoryPageChapterAnswer.Status.PUBLISHED -> {
        val isNew = isNewChapter(chapter, Clock.System.now())
        val newWord = if (isNew) stringResource(Res.string.reading__storyPage__newChapter) else null
        metaLine(newWord, timeAgo(chapter.publishedAt))
    }
}

/** "Start reading", "Continue chapter 14" or "Read again". */
@Composable
internal fun readingStepText(step: ReadingStep, isPoetry: Boolean): String = when (step) {
    is ReadingStep.Start -> stringResource(Res.string.library__startReading)
    is ReadingStep.ReadAgain -> stringResource(Res.string.library__button__readAgain)
    is ReadingStep.Continue -> {
        val number = step.target.kindNumber
        when {
            step.target.kind != NUMBERED_CHAPTER || number == null -> stringResource(
                Res.string.library__continueChapterNamed,
                stringResource(chapterNameInSentence(step.target.kind)),
            )
            isPoetry -> stringResource(Res.string.library__continueChapter_poem, number)
            else -> stringResource(Res.string.library__continueChapter, number)
        }
    }
}
