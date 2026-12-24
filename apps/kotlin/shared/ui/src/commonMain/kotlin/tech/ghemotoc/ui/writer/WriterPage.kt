/*
 * What a writer's page draws for each state (APPS-HUB-6; boards C04, X39 and X40).
 * Who calls it: WriterScreen, and previews and tests, because nothing here needs the database.
 * What it calls next: WriterHead, WriterButtons and the shared story rows.
 */
package tech.ghemotoc.ui.writer

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.TwoColumnPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__activity__publicBookshelves
import tech.ghemotoc.ui.resources.people__bookshelves__publicHeading
import tech.ghemotoc.ui.resources.people__overview__stories
import tech.ghemotoc.ui.resources.people__profile__limitedNote
import tech.ghemotoc.ui.resources.people__profile__noStoriesBody
import tech.ghemotoc.ui.resources.people__profile__noStoriesMine
import tech.ghemotoc.ui.resources.people__profile__noStoriesTitle
import tech.ghemotoc.ui.resources.people__profile__seeEveryStory
import tech.ghemotoc.ui.resources.people__profile__unavailableBody
import tech.ghemotoc.ui.resources.people__profile__unavailableTitle
import tech.ghemotoc.ui.resources.people__profile__youBlockBody
import tech.ghemotoc.ui.resources.people__profile__youBlockTitle
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.stories.completionName
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.partCount
import tech.ghemotoc.ui.stories.ratingName
import tech.ghemotoc.ui.stories.storyCount
import tech.ghemotoc.ui.story.StoryMessage
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The state under the bar. */
@Composable
internal fun WriterBody(state: ScreenState<WriterContent>, actions: WriterActions) {
    val failedTries = rememberFailedTries(state)
    when (state) {
        ScreenState.Loading -> PageSection { WriterSkeleton() }
        ScreenState.Empty -> WriterUnavailable()
        is ScreenState.Problem -> when (state.problem) {
            DataProblem.NotFound -> WriterUnavailable()
            else -> Column(Modifier.verticalScroll(rememberScrollState())) {
                PageSection { CouldNotLoad(state.problem, failedTries, actions.tryAgain) }
            }
        }
        is ScreenState.Ready -> WriterPage(state.value, actions)
    }
}

/** An unknown username, a removed profile or a block: the page doesn't say which. */
@Composable
internal fun WriterUnavailable() =
    StoryMessage(Res.string.people__profile__unavailableTitle, Res.string.people__profile__unavailableBody)

/** The page of a writer who is there. */
@Composable
internal fun WriterPage(content: WriterContent, actions: WriterActions) {
    val profile = content.profile
    TwoColumnPage(
        headColour = GhemotocTokens.colors.cardPink,
        head = {
            item(key = "head") { WriterHead(content) }
            if (content.canFollow) {
                item(key = "follow") {
                    PageSection { FollowButton(content.follow.following, profile.displayName, actions.follow) }
                }
            }
        },
        rest = {
            if (profile.iBlocked) {
                item(key = "blocked") { BlockedPart(profile, actions.unblock) }
            } else {
                openProfile(content, actions)
            }
        },
    )
}

/** The stories and the way to the bookshelves. */
private fun LazyListScope.openProfile(content: WriterContent, actions: WriterActions) {
    val profile = content.profile
    if (profile.isLimited) {
        item(key = "limited") { PageSection { BodyLine(stringResource(Res.string.people__profile__limitedNote, profile.displayName)) } }
    }
    item(key = "stories") { PageSection(top = GhemotocSpace.wide) { SectionTitle(stringResource(Res.string.people__overview__stories)) } }
    if (profile.stories.isEmpty()) item(key = "none") { NoStories(profile) }
    items(content.firstStories, key = { it.slug }) { story ->
        PageSection(top = GhemotocSpace.none) {
            TitleRow(
                story.title,
                writerStoryFacts(story),
                onOpen = { actions.openStory(story.slug) },
                end = completionName(story.completionStatus)?.let { RowEnd(stringResource(it)) },
            )
        }
    }
    if (content.hasMoreStories) {
        item(key = "every") {
            val words = stringResource(Res.string.people__profile__seeEveryStory)
            PageSection(top = GhemotocSpace.none) { SettingRow(words, actions.openEveryStory, value = storyCount(profile.stories.size)) }
        }
    }
    if (content.publicShelves > 0) {
        item(key = "shelves") {
            val count = content.publicShelves
            val words = pluralStringResource(Res.plurals.people__activity__publicBookshelves, count, count)
            PageSection(top = GhemotocSpace.none) {
                SettingRow(stringResource(Res.string.people__bookshelves__publicHeading), actions.openShelves, value = words)
            }
        }
    }
}

/** "15 chapters · Everyone". */
@Composable
private fun writerStoryFacts(story: WriterStoryAnswer): String = metaLine(
    partCount(story.chapterCount, story.isPoetry),
    ratingName(story.rating)?.let { stringResource(it) },
)

/** The reader blocks this person: what that means, and the way out of it. */
@Composable
private fun BlockedPart(profile: WriterProfileAnswer, onUnblock: () -> Unit) {
    PageSection {
        Column {
            SectionTitle(stringResource(Res.string.people__profile__youBlockTitle, profile.handle))
            BodyLine(
                stringResource(Res.string.people__profile__youBlockBody),
                Modifier.padding(top = GhemotocSpace.small, bottom = GhemotocSpace.large),
            )
            UnblockButton(profile.displayName, onUnblock)
        }
    }
}

/** Nothing out yet, said to the writer or to a reader. */
@Composable
private fun NoStories(profile: WriterProfileAnswer) {
    PageSection(top = GhemotocSpace.small) {
        Column {
            BodyLine(stringResource(Res.string.people__profile__noStoriesTitle))
            val next = if (profile.isMe) {
                stringResource(Res.string.people__profile__noStoriesMine)
            } else {
                stringResource(Res.string.people__profile__noStoriesBody, profile.displayName)
            }
            Text(next, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        }
    }
}

/** A plain line of text. */
@Composable
private fun BodyLine(text: String, modifier: Modifier = Modifier) =
    Text(text, modifier, style = GhemotocText.body, color = GhemotocTokens.colors.body)

/** Grey blocks in the shape of the circle, the button and three rows (board X39). */
@Composable
private fun WriterSkeleton() {
    LoadingPlaceholder(pageName = stringResource(Res.string.people__overview__stories)) {
        SkeletonBlock(Modifier.align(Alignment.CenterHorizontally).size(GhemotocSize.portraitLarge), CircleShape)
        SkeletonBlock(
            Modifier.fillMaxWidth().padding(top = GhemotocSpace.section).height(GhemotocSize.button),
            RoundedCornerShape(GhemotocRadii.field),
        )
        repeat(3) { SkeletonBlock(Modifier.fillMaxWidth().padding(top = GhemotocSpace.section).height(GhemotocSize.placeholderRow)) }
    }
}
