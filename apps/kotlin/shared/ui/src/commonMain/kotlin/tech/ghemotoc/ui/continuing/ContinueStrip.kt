/*
 * The Continue reading strip at the foot of a page: the story, the place in it and Continue, over a
 * line that shows how much is read (APPS-HUB-9; boards A04 to A08, C04 to C06 and X10).
 * Who calls it: the Android frame, above its tab bar or in the page's panel on a tablet, and the
 * iPhone bridge, above Apple's tab bar.
 * What it calls next: the reader, through LocalAppNavigator.
 */
package tech.ghemotoc.ui.continuing

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AccountClosing
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.home.ContinueTarget
import tech.ghemotoc.ui.home.continueTarget
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.hub__hub__continue__continueLabel
import tech.ghemotoc.ui.resources.hub__hub__home__newChapter__progress
import tech.ghemotoc.ui.resources.library__button__continueShort
import tech.ghemotoc.ui.stories.StoryCardAnswer
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.chapterTitle
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

private const val WHOLE = 100f

/**
 * The story to offer on [screen], or null when the strip stays away: nothing begun, a visitor, a
 * page that has its own way on, or an account that is closing.
 */
@Composable
fun stripStoryFor(screen: StripScreen?, keeper: ContinueReadingKeeper): ContinueReadingAnswer? {
    val state by keeper.state.collectAsStateWithLifecycle()
    val closing by LocalGhemotocBackend.current.accountDeletion.closing.collectAsStateWithLifecycle()
    val reading = (state as? ScreenState.Ready)?.value ?: return null
    val isOffered = screen != null && closing == AccountClosing.No && showsContinueStrip(screen, reading.story.slug)
    return reading.takeIf { isOffered }
}

/** Brings the strip up to date once the reader on [screen] closes. */
@Composable
fun FollowReading(screen: StripScreen?, keeper: ContinueReadingKeeper) {
    val chapter = (screen as? StripScreen.Pushed)?.route as? AppRoute.Chapter
    DisposableEffect(chapter, keeper) {
        onDispose { if (chapter != null) keeper.readingEnded() }
    }
}

/**
 * The strip; the whole of it is one button.
 *
 * @param navigator opens the chapter on the open tab.
 */
@Composable
fun ContinueStrip(reading: ContinueReadingAnswer, navigator: AppNavigator, modifier: Modifier = Modifier) {
    val story = reading.story
    val target = continueTarget(reading.place)
    val place = placeWords(story, target)
    val spokenName = "${stringResource(Res.string.hub__hub__continue__continueLabel, story.title)}, $place"
    val open = { navigator.open(AppRoute.Chapter(story.slug, target.chapterCode)) }
    Column(
        modifier.fillMaxWidth()
            .background(GhemotocTokens.colors.navGlass)
            .clickable(role = Role.Button, onClick = open)
            .semantics { contentDescription = spokenName },
    ) {
        HorizontalDivider(color = GhemotocTokens.colors.glassBorder)
        // The name above says it in one sentence, so the words themselves aren't read again.
        StripWords(story, place, Modifier.clearAndSetSemantics { })
        val share = (target.percentRead ?: 0) / WHOLE
        Box(Modifier.fillMaxWidth(share).height(GhemotocFixed.progressLineThin).background(GhemotocTokens.colors.progressFrom))
    }
}

/** The title over the place, and Continue at the end. */
@Composable
private fun StripWords(story: StoryCardAnswer, place: String, modifier: Modifier) {
    val colors = GhemotocTokens.colors
    Row(
        modifier.fillMaxWidth()
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .heightIn(min = GhemotocSize.continueStrip).padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.small),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            // One line: a strip that grows with a long title would eat the page above it.
            Text(
                story.title,
                style = GhemotocText.titleStrip.inLanguage(story.languageCode),
                color = colors.heading,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Text(place, style = GhemotocText.meta, color = colors.meta, maxLines = 2, overflow = TextOverflow.Ellipsis)
        }
        Text(stringResource(Res.string.library__button__continueShort), style = GhemotocText.button, color = colors.link)
    }
}

/** "Chapter 14 · 40% read". */
@Composable
private fun placeWords(story: StoryCardAnswer, target: ContinueTarget): String {
    val chapter = chapterTitle(target.kind, target.kindNumber ?: 1, title = "", story.isPoetry)
    return metaLine(chapter, target.percentRead?.let { stringResource(Res.string.hub__hub__home__newChapter__progress, it) })
}

/**
 * A screen with the strip under it, for the iPhone, where SwiftUI draws the tab bar over the page.
 * With the keyboard open the strip makes room for the typing.
 */
@Composable
fun WithContinueStrip(screen: StripScreen, keeper: ContinueReadingKeeper, navigator: AppNavigator, content: @Composable () -> Unit) {
    FollowReading(screen, keeper)
    val isTyping = WindowInsets.ime.getBottom(LocalDensity.current) > 0
    val story = stripStoryFor(screen, keeper).takeUnless { isTyping }
    val foot = WindowInsets.safeDrawing.only(WindowInsetsSides.Bottom)
    Column(Modifier.fillMaxSize()) {
        // The strip stands on the bottom inset, so the page above it has none left to keep clear of.
        Box(Modifier.weight(1f).then(if (story == null) Modifier else Modifier.consumeWindowInsets(foot))) { content() }
        if (story != null) {
            Column(Modifier.background(GhemotocTokens.colors.navGlass).windowInsetsPadding(foot)) { ContinueStrip(story, navigator) }
        }
    }
}
