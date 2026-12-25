/*
 * The words around a chapter's text: its title, who wrote it and what comes next (APPS-HUB-3;
 * boards B02, B03 and B27).
 * Who calls it: ReaderBar, ReaderPage and ChapterEnd.
 * What it calls next: the website's own texts, plus src/locales appReader.json.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__endOfChapter
import tech.ghemotoc.ui.resources.appReader__guideDone
import tech.ghemotoc.ui.resources.appReader__placeInBook
import tech.ghemotoc.ui.resources.appReader__recipeDone
import tech.ghemotoc.ui.resources.editions__translatedBy
import tech.ghemotoc.ui.resources.reading__editions__translatedFromBy
import tech.ghemotoc.ui.resources.reading__reader__by
import tech.ghemotoc.ui.resources.reading__reader__minutesLeft
import tech.ghemotoc.ui.resources.reading__reader__nextChapter
import tech.ghemotoc.ui.resources.reading__reader__readNextNamed
import tech.ghemotoc.ui.resources.reading__reader__readNext_poem
import tech.ghemotoc.ui.resources.reading__reader__reportLabel
import tech.ghemotoc.ui.resources.reading__reader__reportLabelNamed
import tech.ghemotoc.ui.stories.NUMBERED_CHAPTER
import tech.ghemotoc.ui.stories.chapterKindName
import tech.ghemotoc.ui.stories.classicAuthorName
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.story.interfaceLanguage

/** The chapter's kind; older answers have none, and are plain chapters. */
private val ChapterAnswer.shownKind: String get() = kind ?: NUMBERED_CHAPTER

/** Its number among those of its kind. */
private val ChapterAnswer.shownNumber: Int get() = kindNumber ?: number

/** True for the last chapter of a story its writer has finished. */
internal val ChapterAnswer.isStoryEnd: Boolean get() = nextCode == null && lastChapterNumber == number

/** True for a poem, which is called a poem in every line around it. */
internal val ChapterAnswer.isAPoem: Boolean get() = isPoem == true

/** True for a recipe with its own fields. */
private val ChapterAnswer.isRecipe: Boolean get() = layout == "recipe" && layoutFields != null

/** True for a how-to guide with its own fields. */
private val ChapterAnswer.isGuide: Boolean get() = layout == "how_to" && layoutFields != null

/** True when a visitor got the start of the text and an account opens the rest. */
internal val ChapterAnswer.isFirstPartOnly: Boolean get() = isTeaser || textContinues

/** "15. The lamp room", "Chapter 15", "Poem 3" or "Prologue". */
@Composable
internal fun titleOf(chapter: ChapterAnswer): String =
    chapterTitle(chapter.shownKind, chapter.shownNumber, chapter.title.trim(), chapter.isAPoem)

/** "7 of 24": where a recipe or a guide is in its book. */
@Composable
internal fun placeInBook(chapter: ChapterAnswer): String =
    stringResource(Res.string.appReader__placeInBook, chapter.number, chapter.total)

/** The classic author's name, or the writer's pen name or "@username". */
internal val ChapterAnswer.shownWriter: String
    @Composable get() =
        story.writer.classicAuthor?.let { classicAuthorName(it.name) } ?: coverWriterName(story.writer.handle, story.writer.displayName)

/** True for a classic and for a translation: their author and translator are named above the text (board B27). */
internal val ChapterAnswer.needsCredit: Boolean
    get() = story.writer.classicAuthor != null || edition?.isOriginal == false

/** "Under the Lift by Lia" and who translated it, for the line above the text. */
@Composable
internal fun creditLine(chapter: ChapterAnswer): String {
    val by = "${chapter.story.title} ${stringResource(Res.string.reading__reader__by)} ${chapter.shownWriter}"
    val edition = chapter.edition
    val translator = edition?.translatorName
    val translated = when {
        edition == null || edition.isOriginal || translator == null -> null
        edition.isClassic == true -> stringResource(
            Res.string.reading__editions__translatedFromBy,
            languageName(edition.originalLanguage, interfaceLanguage()),
            translator,
        )
        else -> stringResource(Res.string.editions__translatedBy, translator)
    }
    return metaLine(by, translated)
}

/** "9 min left"; null once the text is read, and for a first part, whose end isn't the chapter's. */
@Composable
internal fun progressWords(chapter: ChapterAnswer, percent: Int): String? {
    if (chapter.isFirstPartOnly) return null
    val minutes = minutesLeft(chapter.minutesToRead, percent.toDouble()) ?: return null
    return pluralStringResource(Res.plurals.reading__reader__minutesLeft, minutes, minutes)
}

/** "End of chapter 14" or "Recipe done"; null for a poem or a named chapter, which have no number to say. */
@Composable
internal fun endOfChapterWords(chapter: ChapterAnswer): String? =
    when {
        chapter.isRecipe -> stringResource(Res.string.appReader__recipeDone)
        chapter.isGuide -> stringResource(Res.string.appReader__guideDone)
        chapter.isAPoem || chapter.shownKind != NUMBERED_CHAPTER -> null
        else -> stringResource(Res.string.appReader__endOfChapter, chapter.shownNumber)
    }

/** "Next chapter", "Next: poem 4" or "Next: Epilogue". */
@Composable
internal fun nextWords(chapter: ChapterAnswer): String {
    val kind = chapter.nextKind ?: NUMBERED_CHAPTER
    if (kind != NUMBERED_CHAPTER) {
        return stringResource(Res.string.reading__reader__readNextNamed, stringResource(chapterKindName(kind)))
    }
    if (!chapter.isAPoem) return stringResource(Res.string.reading__reader__nextChapter)
    return stringResource(Res.string.reading__reader__readNext_poem, chapter.nextKindNumber ?: (chapter.number + 1))
}

/** "chapter 15 of Under the Lift", for the Report sheet. */
@Composable
internal fun reportLabel(chapter: ChapterAnswer): String {
    val story = chapter.story.title
    if (chapter.shownKind == NUMBERED_CHAPTER) {
        return stringResource(Res.string.reading__reader__reportLabel, chapter.shownNumber, story)
    }
    return stringResource(Res.string.reading__reader__reportLabelNamed, stringResource(chapterKindName(chapter.shownKind)), story)
}
