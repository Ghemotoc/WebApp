/*
 * A guide's text and what stands at its end: the exercise, the next guides and a way to say that
 * something is wrong (S1-E16-27; boards A13 and A13b).
 * Who calls it: GuideScreen.
 * What it calls next: TextPage and ChapterPartView from the reader; the website's new draft with the
 * exercise at its top.
 *
 * A guide is written by the team, so it has no Report button; "Something wrong in this guide?" opens
 * Contact us, as on the website.
 */
package tech.ghemotoc.ui.guides

import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import kotlin.math.roundToInt
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.data.LocalGhemotocBackend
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
import tech.ghemotoc.ui.resources.appGuides__tryIt
import tech.ghemotoc.ui.resources.appReader__guideDone
import tech.ghemotoc.ui.resources.guides__guides__joinToTry
import tech.ghemotoc.ui.resources.guides__guides__next
import tech.ghemotoc.ui.resources.guides__guides__readExample
import tech.ghemotoc.ui.resources.guides__guides__report
import tech.ghemotoc.ui.resources.guides__guides__startDraft
import tech.ghemotoc.ui.resources.reading__reader__minutesLeft
import tech.ghemotoc.ui.resources.sharing__button__button
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Where people write to the team. */
private const val CONTACT_PAGE = "/contact"

/** A new private draft on the website; the guide's address after it brings the exercise. */
private const val DRAFT_PAGE = "/write/new?guide="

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
    val text = remember(guide) { guideText(guide.content) }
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
                        guide.content.example?.takeIf { index == text.exampleAfter }?.let { ExampleCard(it) }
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

/** A classic that shows the first step at work, and the way to read it where the library has it. */
@Composable
private fun ExampleCard(example: GuideExample) {
    val openSite = openSitePage()
    ContentCard {
        CardTitle("${filled(example.title)}, ${filled(example.author)}", GhemotocTokens.colors.heading, TextAlign.Start)
        Text(filled(example.text), style = GhemotocText.body, color = GhemotocTokens.colors.body)
        // Only the website's own addresses are followed.
        if (example.link.startsWith("/") && !example.link.startsWith("//")) {
            LinkButton(stringResource(Res.string.guides__guides__readExample), { openSite(example.link) })
        }
    }
}

/** The exercise, the next guides and the way to say that something is wrong. */
@Composable
private fun GuideEnd(guide: Guide, next: List<Guide>) {
    val navigator = LocalAppNavigator.current
    val openSite = openSitePage()
    Column(Modifier.fillMaxWidth().padding(bottom = GhemotocSpace.small), horizontalAlignment = Alignment.CenterHorizontally) {
        ExerciseCard(guide)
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

/** What to try, and a new draft to try it in; a visitor joins first. */
@Composable
private fun ExerciseCard(guide: Guide) {
    val signIn by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    val navigator = LocalAppNavigator.current
    val openSite = openSitePage()
    val ink = GhemotocTokens.colors.onCard
    ContentCard(color = GhemotocTokens.colors.cardSky) {
        CardTitle(stringResource(Res.string.appGuides__tryIt), ink, TextAlign.Center)
        Text(
            filled(guide.content.tryIt.text),
            Modifier.fillMaxWidth(),
            style = GhemotocText.body.inLanguage(guide.languageCode),
            color = ink,
            textAlign = TextAlign.Center,
        )
        ButtonGroup(Modifier.padding(top = GhemotocSpace.small)) {
            if (signIn == SignInState.SignedOut) {
                MainButton(stringResource(Res.string.guides__guides__joinToTry), { navigator.open(AppRoute.Join) })
            } else {
                MainButton(stringResource(Res.string.guides__guides__startDraft), { openSite(DRAFT_PAGE + guide.key) })
            }
        }
    }
}

/** A card's name. */
@Composable
private fun CardTitle(words: String, color: Color, align: TextAlign) =
    Text(words, Modifier.fillMaxWidth().semantics { heading() }, style = GhemotocText.titleCard, color = color, textAlign = align)
