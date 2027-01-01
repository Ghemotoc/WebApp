/*
 * The story to go on with, at the foot of a tablet's open menu (S1-E16-18g; board A01). On a phone
 * Continue is a card on Home and ContinueBar on the other tabs.
 * Who calls it: the Android frame's SideMenuBar and the iPad bridge.
 * What it calls next: the reader, through the navigator it is given.
 */
package tech.ghemotoc.ui.continuing

import androidx.compose.foundation.background
import androidx.compose.foundation.border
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
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.ForwardArrow
import tech.ghemotoc.ui.components.ReadingBar
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.home.continueTarget
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.hub__hub__continue__continueLabel
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.stories.withoutLastWordAlone
import tech.ghemotoc.ui.theme.GhemotocFixed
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
    val facts = placeFacts(story, target, rememberMinutes(reading))
    val spokenName = "${stringResource(Res.string.hub__hub__continue__continueLabel, story.title)}, ${metaLine(*facts.toTypedArray())}"
    val shape = RoundedCornerShape(GhemotocRadii.field)
    Column(
        modifier.fillMaxWidth()
            .clip(shape)
            // White on the menu's panel: the box color would hardly show there (S1-E16-51).
            .background(GhemotocTokens.colors.surfaceBoxInner)
            .border(GhemotocFixed.line, GhemotocTokens.colors.panelBorder, shape)
            .clickable(role = Role.Button) { navigator.open(AppRoute.Chapter(story.slug, target.chapterCode, atPlace = true)) }
            .semantics { contentDescription = spokenName }
            .padding(GhemotocSpace.medium),
    ) {
        // The name above says it in one sentence, so the words themselves aren't read again.
        Row(verticalAlignment = Alignment.CenterVertically) {
            BoxWords(story, metaLine(*facts.toTypedArray()), Modifier.weight(1f).clearAndSetSemantics { })
            // Raspberry, so people see that the box opens the page (Robert, 1 January 2027).
            ForwardArrow(GhemotocTokens.colors.link)
        }
        ReadingBar(target.percentRead)
    }
}

/** The most lines the title takes, at every text size (Sasha, 1 January 2027): more would push the pages out of the menu. */
private const val BOX_LINES = 2

/** The title over the place. */
@Composable
private fun BoxWords(story: StoryCardAnswer, facts: String, modifier: Modifier) {
    Column(modifier) {
        Text(
            story.title.withoutLastWordAlone(),
            style = GhemotocText.titleMenuStory.inLanguage(story.languageCode),
            color = GhemotocTokens.colors.onCard,
            maxLines = BOX_LINES,
            overflow = TextOverflow.Ellipsis,
        )
        FactsText(facts, style = GhemotocText.meta, color = GhemotocTokens.colors.onCard)
    }
}
