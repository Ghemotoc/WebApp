/*
 * The story to go on with, at the foot of a tablet's open menu (S1-E16-18g; board A01). On a phone
 * Continue is a card on Home.
 * Who calls it: the Android frame's SideMenuBar and the iPad bridge.
 * What it calls next: the reader, through the navigator it is given.
 */
package tech.ghemotoc.ui.continuing

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AccountClosing
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ForwardArrow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.home.ContinueTarget
import tech.ghemotoc.ui.home.continueTarget
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.hub__hub__continue__continueLabel
import tech.ghemotoc.ui.resources.hub__hub__home__newChapter__progress
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The story to offer, or null when there is none: nothing begun, a visitor, or an account that is closing.
 */
@Composable
fun storyToContinue(keeper: ContinueReadingKeeper): ContinueReadingAnswer? {
    val state by keeper.state.collectAsStateWithLifecycle()
    val closing by LocalGhemotocBackend.current.accountDeletion.closing.collectAsStateWithLifecycle()
    val reading = (state as? ScreenState.Ready)?.value ?: return null
    return reading.takeIf { closing == AccountClosing.No }
}

/** Brings the box up to date once the reader closes. @param route the open screen, or null for a tab's first one. */
@Composable
fun FollowReading(route: AppRoute?, keeper: ContinueReadingKeeper) {
    val chapter = route as? AppRoute.Chapter
    DisposableEffect(chapter, keeper) {
        onDispose { if (chapter != null) keeper.readingEnded() }
    }
}

/** The box; the whole of it is one button. @param navigator opens the chapter on the open page. */
@Composable
fun ContinueBox(reading: ContinueReadingAnswer, navigator: AppNavigator, modifier: Modifier = Modifier) {
    val story = reading.story
    val target = continueTarget(reading.place)
    val place = placeWords(story, target)
    val spokenName = "${stringResource(Res.string.hub__hub__continue__continueLabel, story.title)}, $place"
    Row(
        modifier.fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .background(GhemotocTokens.colors.cardPink)
            .clickable(role = Role.Button) { navigator.open(AppRoute.Chapter(story.slug, target.chapterCode)) }
            .semantics { contentDescription = spokenName }
            .padding(GhemotocSpace.medium),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        // The name above says it in one sentence, so the words themselves aren't read again.
        BoxWords(story, place, Modifier.weight(1f).clearAndSetSemantics { })
        ForwardArrow()
    }
}

/** The most lines each part takes: a long title must not push the pages out of the menu. */
private const val BOX_LINES = 2

/** The title over the place. */
@Composable
private fun BoxWords(story: StoryCardAnswer, place: String, modifier: Modifier) {
    Column(modifier) {
        Text(
            story.title,
            style = GhemotocText.titleMenuStory.inLanguage(story.languageCode),
            color = GhemotocTokens.colors.onCard,
            maxLines = BOX_LINES,
            overflow = TextOverflow.Ellipsis,
        )
        Text(place, style = GhemotocText.meta, color = GhemotocTokens.colors.onCard, maxLines = BOX_LINES, overflow = TextOverflow.Ellipsis)
    }
}

/** "Chapter 14 · 40% read". */
@Composable
private fun placeWords(story: StoryCardAnswer, target: ContinueTarget): String {
    val chapter = chapterTitle(target.kind, target.kindNumber ?: 1, title = "", story.isPoetry)
    return metaLine(chapter, target.percentRead?.let { stringResource(Res.string.hub__hub__home__newChapter__progress, it) })
}
