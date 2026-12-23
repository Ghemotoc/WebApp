/*
 * A story's page: the cover, where to read on, and the newest chapters (APPS-HUB-2; board B01, with
 * the moods of B26).
 * Who calls it: RouteScreen, for AppRoute.Story.
 * What it calls next: StoryFrame for the story; the About and Contents screens, the writer's
 * page and the reader.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextOverflow
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.components.TwoColumnPage
import tech.ghemotoc.ui.components.headBarColour
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__newestChapters
import tech.ghemotoc.ui.resources.appStory__newestPoems
import tech.ghemotoc.ui.resources.reading__contents__button
import tech.ghemotoc.ui.resources.reading__storyPage__notPublicYet
import tech.ghemotoc.ui.resources.reading__storyPage__sideColumnLabel
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.ForwardArrow
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How much of the blurb the page shows; About this story has all of it. */
private const val BLURB_LINES = 2

/**
 * The story page.
 *
 * @param storySlug the story.
 * @param modifier size and padding from the frame.
 */
@Composable
fun StoryScreen(storySlug: String, modifier: Modifier = Modifier) {
    StoryFrame(
        storySlug,
        modifier,
        bar = { content, actions ->
            ScreenTopBar(background = headBarColour(GhemotocTokens.colors.cardSky)) {
                if (content != null) StoryMenuButtons(content, actions)
            }
        },
        loading = { StorySkeleton() },
        page = { content, actions -> StoryPage(content, actions) },
    )
}

/** The page of a story that is there; what previews and tests draw. */
@Composable
internal fun StoryPage(content: StoryPageContent, actions: StoryActions) {
    val story = content.story
    TwoColumnPage(
        headColour = GhemotocTokens.colors.cardSky,
        head = {
            item(key = "hero") { StoryHero(story, actions.openWriter) }
            if (!story.isPublic) item(key = "not-public") { NotPublicLine() }
            item(key = "buttons") { PageSection { StoryButtons(content, actions) } }
        },
        rest = {
            item(key = "about") { PageSection(top = GhemotocSpace.small) { AboutRow(story, onOpen = actions.openAbout) } }
            newestChapters(story, actions)
        },
    )
}

/** The newest chapters, or nothing before the first one is out. */
private fun LazyListScope.newestChapters(story: StoryPageAnswer, actions: StoryActions) {
    if (story.chapters.isEmpty()) return
    item(key = "chapters-heading") {
        PageSection { ChaptersHeading(story.isPoetry, onOpenContents = actions.openContents) }
    }
    items(story.newestChapters, key = { it.code }) { chapter ->
        PageSection(top = GhemotocSpace.none) {
            ChapterRow(chapter, story, isCurrent = false, onOpen = { actions.openChapter(chapter.code) })
        }
    }
}

/** The writer sees their story before anyone else does, and is told so. */
@Composable
private fun NotPublicLine() {
    PageSection {
        Text(
            stringResource(Res.string.reading__storyPage__notPublicYet),
            style = GhemotocText.body,
            color = GhemotocTokens.colors.body,
        )
    }
}

/** "About this story" with the first lines of the blurb; the whole row opens the rest. */
@Composable
private fun AboutRow(story: StoryPageAnswer, onOpen: () -> Unit) {
    Column(Modifier.fillMaxWidth().clickable(role = Role.Button, onClick = onOpen)) {
        Row(
            Modifier.fillMaxWidth().heightIn(min = GhemotocSize.row).padding(vertical = GhemotocSpace.rowEnds),
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f)) {
                Text(
                    stringResource(Res.string.reading__storyPage__sideColumnLabel),
                    style = GhemotocText.titleRow,
                    color = GhemotocTokens.colors.heading,
                )
                if (story.blurb.isNotBlank()) {
                    Text(
                        story.blurb,
                        style = GhemotocText.meta.inLanguage(story.languageCode),
                        color = GhemotocTokens.colors.meta,
                        maxLines = BLURB_LINES,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }
            ForwardArrow()
        }
        HorizontalDivider(color = GhemotocTokens.colors.border)
    }
}

/** "Chapters" (or "Poems") beside the link to all of them. */
@Composable
private fun ChaptersHeading(isPoetry: Boolean, onOpenContents: () -> Unit) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        val heading = if (isPoetry) Res.string.appStory__newestPoems else Res.string.appStory__newestChapters
        SectionHeading(stringResource(heading), Modifier.weight(1f))
        TextButton(onClick = onOpenContents, modifier = Modifier.heightIn(min = GhemotocSize.touch)) {
            Text(
                stringResource(Res.string.reading__contents__button),
                style = GhemotocText.button,
                color = GhemotocTokens.colors.link,
            )
        }
    }
}

/** Grey blocks in the shape of the cover, the button and three rows (board X39). */
@Composable
private fun StorySkeleton() {
    LoadingPlaceholder(pageName = stringResource(Res.string.reading__storyPage__sideColumnLabel)) {
        SkeletonBlock(
            Modifier.align(Alignment.CenterHorizontally).size(GhemotocSize.coverStory, GhemotocSize.coverStory * 1.5f),
            RoundedCornerShape(GhemotocRadii.cover),
        )
        SkeletonBlock(
            Modifier.fillMaxWidth().padding(top = GhemotocSpace.section).height(GhemotocSize.button),
            RoundedCornerShape(GhemotocRadii.field),
        )
        repeat(3) { SkeletonBlock(Modifier.fillMaxWidth().padding(top = GhemotocSpace.section).height(GhemotocSize.placeholderRow)) }
    }
}
