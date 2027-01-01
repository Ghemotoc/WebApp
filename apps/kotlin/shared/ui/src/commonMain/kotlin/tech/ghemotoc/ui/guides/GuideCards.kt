/*
 * The two boxes of a guide: the exercise and the classic (S1-E16-27; the whole exercise S1-E16-45;
 * boards A13 and A13b).
 * Who calls it: GuidePage.
 * What it calls next: the website's new draft with the exercise at its top; the classic's page.
 */
package tech.ghemotoc.ui.guides

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.collapse
import androidx.compose.ui.semantics.expand
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.comments.isOpen
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.inbox.words
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.ChapterPartView
import tech.ghemotoc.ui.reader.TextLook
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appGuides__showSample
import tech.ghemotoc.ui.resources.appGuides__tryIt
import tech.ghemotoc.ui.resources.guides__guides__joinToTry
import tech.ghemotoc.ui.resources.guides__guides__readExample
import tech.ghemotoc.ui.resources.guides__guides__startDraft
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A new private draft on the website; the guide's address after it brings the exercise. */
private const val DRAFT_PAGE = "/write/new?guide="

/** A classic that shows the lesson at work, and the way to read it where the library has it. */
@Composable
internal fun ExampleCard(example: GuideExample) {
    val openSite = openSitePage()
    val name = "${filled(example.title)}, ${filled(example.author)}"
    val heading = example.heading.words()
    ContentCard {
        CardTitle(filled(heading ?: name), GhemotocTokens.colors.heading, TextAlign.Start)
        if (heading != null) Text(name, style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
        example.quote.words()?.let { PartsInCard(quoted(it), GhemotocTokens.colors.body) }
        PartsInCard(guideParts(example.text), GhemotocTokens.colors.body)
        // Only the website's own addresses are followed.
        if (example.link.startsWith("/") && !example.link.startsWith("//")) {
            LinkButton(stringResource(Res.string.guides__guides__readExample), { openSite(example.link) })
        }
    }
}

/** What to try, and a new draft to try it in; a visitor joins first. */
@Composable
internal fun ExerciseCard(guide: Guide) {
    val exercise = guide.content.tryIt
    val rules = exercise.rules.texts()
    ContentCard(color = GhemotocTokens.colors.cardSky) {
        val tryIt = stringResource(Res.string.appGuides__tryIt)
        // An exercise from before the challenges has no rules and keeps the generic name.
        val title = if (rules.isEmpty()) tryIt else filled(exercise.title).ifBlank { tryIt }
        val parts = challengeParts(exercise, rules)
        // One paragraph stands centered as on the board; a list reads better from the start of the line.
        val align = if (parts.singleOrNull() is ChapterPart.Paragraph) TextAlign.Center else TextAlign.Start
        CardTitle(title, GhemotocTokens.colors.onCard, align)
        PartsInCard(parts, GhemotocTokens.colors.onCard, guide.languageCode, align)
        Sample(exercise, guide.languageCode)
        DraftButton(guide)
    }
}

/** The whole exercise but its sample: how long, the situation, the rules, what happens when and the question. */
internal fun challengeParts(exercise: GuideExercise, rules: List<String>): List<ChapterPart> =
    bold(exercise.limit.words()) +
        guideParts(exercise.text) +
        textList(rules) +
        timeLine(exercise.timePoints.timePoints()) +
        guideParts(exercise.question.words())

/** The team's own answer, closed at first so that nobody reads it before writing. */
@Composable
private fun Sample(exercise: GuideExercise, language: String) {
    val sample = exercise.sample.words() ?: return
    var isOpen by rememberSaveable { mutableStateOf(false) }
    val turn = { isOpen = !isOpen }
    // TalkBack says "expanded" or "collapsed" after the button's name, from the action it offers.
    val state = Modifier.semantics {
        if (isOpen) collapse { turn().let { true } } else expand { turn().let { true } }
    }
    LinkButton(stringResource(Res.string.appGuides__showSample), turn, state)
    if (isOpen) {
        val parts = quoted(sample) + guideParts(exercise.explanation.words())
        PartsInCard(parts, GhemotocTokens.colors.onCard, language)
    }
}

/** Words that stand in from the edge. */
private fun quoted(words: String): List<ChapterPart> = listOf(ChapterPart.Quote(guideParts(words)))

/** The new draft; a visitor joins first. */
@Composable
private fun DraftButton(guide: Guide) {
    val signIn by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    val navigator = LocalAppNavigator.current
    val openSite = openSitePage()
    ButtonGroup(Modifier.padding(top = GhemotocSpace.small)) {
        if (signIn == SignInState.SignedOut) {
            MainButton(stringResource(Res.string.guides__guides__joinToTry), { navigator.open(AppRoute.Join) })
        } else {
            MainButton(stringResource(Res.string.guides__guides__startDraft), { openSite(DRAFT_PAGE + guide.key) })
        }
    }
}

/** Parts in a box, in the box's own colour and the interface's own font. */
@Composable
private fun PartsInCard(parts: List<ChapterPart>, color: Color, language: String? = null, align: TextAlign = TextAlign.Start) {
    val style = GhemotocText.body.copy(color = color, textAlign = align).let { if (language == null) it else it.inLanguage(language) }
    val look = TextLook(style, plain = style, column = GhemotocSize.columnMax, onFootnote = {}, onReportPicture = null)
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        parts.forEach { ChapterPartView(it, chapter = null, look) }
    }
}

/** A card's name. */
@Composable
private fun CardTitle(words: String, color: Color, align: TextAlign) =
    Text(words, Modifier.fillMaxWidth().semantics { heading() }, style = GhemotocText.titleCard, color = color, textAlign = align)
