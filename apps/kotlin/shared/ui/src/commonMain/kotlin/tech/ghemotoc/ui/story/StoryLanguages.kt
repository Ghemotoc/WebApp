/*
 * The languages of a story that has more than one, and how far this one is (S1-E16-18c; board B09;
 * the website's StoryLanguageNote and the line over its chapters, TRANSLATE-1b).
 * Who calls it: StoryPage.
 * What it calls next: StoryActions.openEdition with the address of the language that was picked.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickLink
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editions__chaptersIn
import tech.ghemotoc.ui.resources.editions__readInList
import tech.ghemotoc.ui.resources.editions__translatedBy
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** More languages than this don't fit beside each other, so they stand in a menu. */
private const val MOST_TABS = 3

/** The languages, then "9 of 15 in Romanian · Translated by inkwolf" for one that isn't complete. */
@Composable
internal fun StoryLanguages(story: StoryPageAnswer, onOpenEdition: (storySlug: String) -> Unit) {
    val appLanguage = interfaceLanguage()
    val names = story.editions.map { languageName(it.languageCode, appLanguage) }
    val current = story.editions.indexOfFirst { it.isCurrent }.coerceAtLeast(0)
    val open: (Int) -> Unit = { index -> if (index != current) onOpenEdition(story.editions[index].slug) }
    PageSection {
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
            if (names.size <= MOST_TABS) {
                TabsRow(names, current, onPick = open)
            } else {
                val choices = names.mapIndexed { index, name -> PickChoice(index, name) }
                PickLink(stringResource(Res.string.editions__readInList), choices, current, onPick = open)
            }
            EditionLine(story)
        }
    }
}

/** How many chapters this language has while some are missing, and who translated it. */
@Composable
private fun EditionLine(story: StoryPageAnswer) {
    val edition = story.edition ?: return
    val isComplete = edition.chaptersHere >= edition.chaptersInStory
    val language = languageName(story.languageCode, interfaceLanguage())
    val count = if (isComplete) {
        null
    } else {
        stringResource(Res.string.editions__chaptersIn, edition.chaptersHere, edition.chaptersInStory, language)
    }
    val translator = edition.translatorName?.let { stringResource(Res.string.editions__translatedBy, it) }
    val line = metaLine(count, translator)
    if (line.isEmpty()) return
    FactsText(
        line,
        Modifier.padding(top = GhemotocSpace.small),
        style = GhemotocText.meta,
        color = GhemotocTokens.colors.meta,
        textAlign = TextAlign.Center,
    )
}
