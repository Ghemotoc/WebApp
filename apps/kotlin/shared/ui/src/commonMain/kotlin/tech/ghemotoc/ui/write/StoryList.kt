/*
 * The pieces of the Write tab: the newest draft, the stories, and the texts only this device has
 * (S1-E16-13; board D01 of 23 Dec 2026).
 * Who calls it: WriteRoot; StoryChaptersScreen shows the same grey blocks while it loads.
 * What it calls next: the route ChapterEditor, and whatever the page does with a chosen story.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.KeptDraft
import tech.ghemotoc.data.MyChapter
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.ui.components.ActionCard
import tech.ghemotoc.ui.components.CardAction
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__stories
import tech.ghemotoc.ui.resources.appWrite__keepWriting
import tech.ghemotoc.ui.resources.appWrite__keepWritingLabel
import tech.ghemotoc.ui.resources.appWrite__kept__body
import tech.ghemotoc.ui.resources.appWrite__kept__heading
import tech.ghemotoc.ui.resources.manageChapters__state__draft
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The newest draft with the page's main button. */
@Composable
internal fun LastDraftCard(story: MyStory, chapter: MyChapter) {
    val navigator = LocalAppNavigator.current
    val facts = metaLine(placeNameOf(chapter, story), stringResource(Res.string.manageChapters__state__draft))
    val action = CardAction(
        stringResource(Res.string.appWrite__keepWriting),
        stringResource(Res.string.appWrite__keepWritingLabel, story.title),
    ) { navigator.open(AppRoute.ChapterEditor(chapter.code)) }
    ActionCard(story.title, facts, action, GhemotocTokens.colors.cardSky)
}

/** A line for each story. @param selected the story shown beside the list, or null. */
internal fun LazyListScope.storyRows(content: WriteContent, selected: String?, onOpen: (String) -> Unit) {
    item(key = "stories") {
        PageSection(top = GhemotocSpace.section) { SectionTitle(stringResource(Res.string.appProfile__stories)) }
    }
    pageRows(content.stories, key = { it.slug }) { story ->
        val look = if (selected == null) Modifier else Modifier.inPickedList(story.slug == selected)
        TitleRow(story.title, storyFacts(story).orEmpty(), onOpen = { onOpen(story.slug) }, look, end = storyStage(story))
    }
}

/** A row beside the chapters it opens: the story on show has a tinted box. */
@Composable
private fun Modifier.inPickedList(isPicked: Boolean): Modifier {
    val background = if (isPicked) GhemotocTokens.colors.cardPink else Color.Transparent
    return background(background, RoundedCornerShape(GhemotocRadii.field))
        .semantics { selected = isPicked }
        .padding(horizontal = GhemotocSpace.medium)
}

/** The texts only this device has, while there is no connection, and why the rest did not load. */
@Composable
internal fun KeptTextsPage(drafts: List<KeptDraft>, problem: DataProblem, onTryAgain: () -> Unit) {
    val navigator = LocalAppNavigator.current
    PageList {
        item(key = "kept") {
            PageSection {
                Column {
                    SectionTitle(stringResource(Res.string.appWrite__kept__heading))
                    PageText(stringResource(Res.string.appWrite__kept__body))
                }
            }
        }
        pageRows(drafts, key = { it.place.code }) { draft ->
            val title = draft.words.title.ifBlank { placeNameOf(draft.place) }
            TitleRow(title, draft.place.storyTitle, onOpen = { navigator.open(AppRoute.ChapterEditor(draft.place.code)) })
        }
        item(key = "problem") {
            PageSection(top = GhemotocSpace.huge) { CouldNotLoad(problem, failedTries = 0, onTryAgain) }
        }
    }
}

/** Grey blocks in the shape of the card and three rows. */
@Composable
internal fun ColumnScope.WriteSkeleton() {
    SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderTallRow), RoundedCornerShape(GhemotocRadii.card))
    repeat(3) { SkeletonBlock(Modifier.fillMaxWidth().padding(top = GhemotocSpace.section).height(GhemotocSize.placeholderRow)) }
}
