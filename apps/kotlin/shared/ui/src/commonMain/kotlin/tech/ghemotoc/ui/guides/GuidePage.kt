/*
 * A guide's text and what stands at its end: the exercise, the next guides and a way to say that
 * something is wrong (S1-E16-27; boards A13 and A13b).
 * Who calls it: GuideScreen.
 * What it calls next: TextPage and ChapterPartView from the reader; GuideCards for the exercise and
 * the classic.
 *
 * A guide is written by the team, so it has no Report button; "Something wrong in this guide?" opens
 * Contact us, as on the website.
 */
package tech.ghemotoc.ui.guides

import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.platform.rememberShareText
import tech.ghemotoc.ui.reader.ChapterLength
import tech.ghemotoc.ui.reader.ChapterPartView
import tech.ghemotoc.ui.reader.PaperLook
import tech.ghemotoc.ui.reader.TextLook
import tech.ghemotoc.ui.reader.TextPage
import tech.ghemotoc.ui.reader.TextSettingsButton
import tech.ghemotoc.ui.reader.TextWidth
import tech.ghemotoc.ui.reader.minutesLeft
import tech.ghemotoc.ui.reader.percentRead
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appGuides__slip
import tech.ghemotoc.ui.resources.appReader__guideDone
import tech.ghemotoc.ui.resources.guides__guides__next
import tech.ghemotoc.ui.resources.guides__guides__report
import tech.ghemotoc.ui.resources.reading__reader__minutesLeft
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Where people write to the team. */
private const val CONTACT_PAGE = "/contact"

/**
 * The page.
 *
 * @param next what to read after it.
 * @param words how the text looks.
 * @param look the paper it is on.
 * @param onText opens the text window.
 */
@Composable
internal fun GuidePage(guide: Guide, next: List<Guide>, words: TextLook, look: PaperLook, onText: () -> Unit) {
    val list = rememberLazyListState()
    val slip = stringResource(Res.string.appGuides__slip)
    val text = remember(guide, slip) { guideText(guide.content, slip) }
    val length = remember(text) { ChapterLength(text.parts) }
    val percent by remember(length) { derivedStateOf { percentRead(list, length, itemsAbove = 0).roundToInt() } }
    val left = minutesLeft(guide.content.minutes, percent.toDouble())
    val leftWords = if (left == null) {
        stringResource(Res.string.appReader__guideDone)
    } else {
        pluralStringResource(Res.plurals.reading__reader__minutesLeft, left, left)
    }
    TextPage(percent, leftWords, look.pageColour, look.settings.timeLeft, bar = { GuideBar(guide, look, onText) }) { room, onTap ->
        // The tap isn't a button to a screen reader: with one on, the bars stay where they are.
        LazyColumn(
            Modifier.fillMaxSize().pointerInput(Unit) { detectTapGestures { onTap() } },
            state = list,
            contentPadding = room,
        ) {
            items(text.parts.size, key = { "part-$it" }) { index ->
                TextWidth(words.column) {
                    Column(
                        Modifier.padding(top = if (index == 0) GhemotocSpace.small else GhemotocSpace.none),
                        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.paragraphs),
                    ) {
                        ChapterPartView(text.parts[index], chapter = null, words)
                        guide.content.example?.takeIf { !it.isBook && index == text.exampleAfter }?.let { ExampleCard(it) }
                    }
                }
            }
            item(key = "end") { TextWidth(words.column) { GuideEnd(guide, next) } }
        }
    }
}

/** Back, the guide's name, the text settings and Share: a guide has nothing to report or to translate. */
@Composable
private fun GuideBar(guide: Guide, look: PaperLook, onText: () -> Unit) {
    val share = rememberShareText()
    ScreenTopBar(filled(guide.content.title), titleLanguage = guide.languageCode, background = look.pageColour) {
        TextSettingsButton(onText)
        IconButton(
            GhemotocIcons.Share,
            stringResource(Res.string.sharing__button__button),
            onClick = { share(GhemotocBrand.siteUrl + guide.sitePath) },
        )
    }
}

/** The exercise, the book to read after it, the next guides and the way to say that something is wrong. */
@Composable
private fun GuideEnd(guide: Guide, next: List<Guide>) {
    val navigator = LocalAppNavigator.current
    val openSite = openSitePage()
    Column(Modifier.fillMaxWidth().padding(bottom = GhemotocSpace.small), horizontalAlignment = Alignment.CenterHorizontally) {
        ExerciseCard(guide)
        guide.content.example?.takeIf { it.isBook }?.let { Box(Modifier.padding(top = GhemotocSpace.section)) { ExampleCard(it) } }
        if (next.isNotEmpty()) {
            SectionTitle(stringResource(Res.string.guides__guides__next), Modifier.padding(top = GhemotocSpace.section))
            next.forEachIndexed { index, other ->
                CompositionLocalProvider(LocalHasLineUnder provides (index < next.lastIndex)) {
                    GuideRowView(other) { navigator.open(AppRoute.Guide(other.key)) }
                }
            }
        }
        LinkButton(
            stringResource(Res.string.guides__guides__report),
            { openSite(CONTACT_PAGE) },
            Modifier.padding(top = GhemotocSpace.medium),
            isCentered = true,
        )
    }
}
