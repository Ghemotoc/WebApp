/*
 * The window that lists the languages a chapter can be read in (S1-E16-18f; board B09b).
 * Who calls it: ReaderScreen, from "Read in" in the reader's menu.
 * What it calls next: the same chapter in the language that was picked, through onOpen.
 */
package tech.ghemotoc.ui.reader

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.StoryEditionAnswer
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editions__readInList
import tech.ghemotoc.ui.story.interfaceLanguage

/** The languages that have this chapter. One that hasn't got it yet has no address to open. */
internal val ChapterAnswer.readableEditions: List<StoryEditionAnswer> get() = editions.filter { it.isCurrent || it.chapterCode != null }

/** The languages, and nothing else; the open one is ticked. */
@Composable
internal fun ReadInSheet(chapter: ChapterAnswer, onOpen: (StoryEditionAnswer) -> Unit, onClose: () -> Unit) {
    val appLanguage = interfaceLanguage()
    WindowPage(stringResource(Res.string.editions__readInList), onClose) {
        val editions = chapter.readableEditions
        ChoiceRows(
            editions,
            picked = editions.firstOrNull { it.isCurrent },
            nameOf = { languageName(it.languageCode, appLanguage) },
        ) { edition ->
            onClose()
            if (!edition.isCurrent) onOpen(edition)
        }
    }
}
