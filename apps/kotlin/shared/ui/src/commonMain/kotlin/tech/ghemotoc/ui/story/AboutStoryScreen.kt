/*
 * About this story: the whole blurb, the content note and the facts (APPS-HUB-2; board B26b).
 * Who calls it: RouteScreen, for AppRoute.StoryAbout.
 * What it calls next: StoryFrame for the story and AboutFacts for the rows.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.components.PageFoot
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.reading__storyPage__contentNoteHeading
import tech.ghemotoc.ui.resources.reading__storyPage__sideColumnLabel
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page, with the story's title under its own. */
@Composable
fun AboutStoryScreen(storySlug: String, modifier: Modifier = Modifier) {
    val title = stringResource(Res.string.reading__storyPage__sideColumnLabel)
    StoryFrame(
        storySlug,
        modifier,
        bar = { content, _ -> ScreenTopBar(title, subtitle = content?.story?.title) },
        loading = {
            LoadingPlaceholder(pageName = title) {
                SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.placeholderText))
                repeat(4) {
                    SkeletonBlock(Modifier.fillMaxWidth().padding(top = GhemotocSpace.section).height(GhemotocSize.placeholderSectionTitle))
                }
            }
        },
        page = { content, _ -> AboutPage(content.story) },
    )
}

/** The blurb, the writer's content note, then the facts. */
@Composable
internal fun AboutPage(story: StoryPageAnswer) {
    val note = story.labels.contentNote.trim()
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState())) {
        if (story.blurb.isNotBlank()) PageSection { StoryText(story.blurb, story.languageCode) }
        if (note.isNotEmpty()) {
            PageSection(top = GhemotocSpace.section) { SectionHeading(stringResource(Res.string.reading__storyPage__contentNoteHeading)) }
            PageSection(top = GhemotocSpace.small) { StoryText(note, story.languageCode) }
        }
        PageSection { AboutFacts(story) }
        PageFoot()
    }
}

/** A paragraph in the writer's words. */
@Composable
private fun StoryText(text: String, languageCode: String) {
    Text(
        text,
        style = GhemotocText.long.inLanguage(languageCode),
        color = GhemotocTokens.colors.body,
    )
}
