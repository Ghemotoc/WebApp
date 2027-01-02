/*
 * A prompt of the library in a list (S1-E16-83; boards D33 and D34).
 *
 * The row has the prompt's name. A press unfolds it: the words, the quiet button and the way to the stories
 * written from it. Each row opens and closes alone (Sasha, 2 Jan 2027).
 * Who calls it: PromptsScreen and PromptListScreen.
 * What it calls next: the window for a new story, and the prompt's own page.
 */
package tech.ghemotoc.ui.prompts

import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.semantics.collapse
import androidx.compose.ui.semantics.expand
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.components.DownChevron
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.ownstory.rememberNewStory
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.prompts__read__mixed
import tech.ghemotoc.ui.resources.prompts__read__play
import tech.ghemotoc.ui.resources.prompts__read__poem
import tech.ghemotoc.ui.resources.prompts__read__story
import tech.ghemotoc.ui.resources.prompts__start__play
import tech.ghemotoc.ui.resources.prompts__start__poem
import tech.ghemotoc.ui.resources.prompts__start__story
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Half a turn: the arrow of an open row points up. */
private const val HALF_TURN = 180f

/** The row. */
@Composable
internal fun PromptRow(prompt: LibraryPrompt) {
    var isOpen by rememberSaveable(prompt.number) { mutableStateOf(false) }
    val turn = { isOpen = !isOpen }
    val hasLine = LocalHasLineUnder.current
    Column(Modifier.fillMaxWidth()) {
        // The line stands under the words while the row is open, not between the name and them.
        CompositionLocalProvider(LocalHasLineUnder provides (hasLine && !isOpen)) {
            ListRow(
                prompt.name,
                line = null,
                look = titleLook(GhemotocText.titleRow.inLanguage(prompt.wordsLanguage)),
                onOpen = turn,
                // A screen reader says "expanded" or "collapsed" from the action the row offers.
                modifier = Modifier.semantics {
                    if (isOpen) collapse { turn().let { true } } else expand { turn().let { true } }
                },
                after = {
                    Box(if (isOpen) Modifier.rotate(HALF_TURN) else Modifier) { DownChevron(GhemotocTokens.colors.meta) }
                },
            )
        }
        if (isOpen) {
            OpenPrompt(prompt)
            if (hasLine) HorizontalDivider(color = GhemotocTokens.colors.border)
        }
    }
}

/** The words and what to do with them. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun OpenPrompt(prompt: LibraryPrompt) {
    val navigator = LocalAppNavigator.current
    Column(Modifier.padding(bottom = GhemotocSpace.large), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        Text(prompt.words, style = GhemotocText.body.inLanguage(prompt.wordsLanguage), color = GhemotocTokens.colors.body)
        FlowRow(
            horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.section),
            itemVerticalAlignment = Alignment.CenterVertically,
        ) {
            QuietButton(startWords(prompt.kind), startFrom(prompt))
            readWords(prompt.written)?.let { words -> LinkButton(words, { navigator.open(AppRoute.LibraryPrompt(prompt.number)) }) }
        }
    }
}

/** "Start a story", "Start a poem" or "Start a play". */
@Composable
internal fun startWords(kind: WritingKind): String = stringResource(
    when (kind) {
        WritingKind.Story -> Res.string.prompts__start__story
        WritingKind.Poem -> Res.string.prompts__start__poem
        WritingKind.Play -> Res.string.prompts__start__play
    },
)

/** "Read 2 stories", or words for a mix of kinds; null when nobody has written from it yet. */
@Composable
private fun readWords(written: WrittenFromPrompt): String? {
    val count = written.total
    if (count == 0) return null
    return when (written.onlyKind) {
        WritingKind.Story -> pluralStringResource(Res.plurals.prompts__read__story, count, count)
        WritingKind.Poem -> pluralStringResource(Res.plurals.prompts__read__poem, count, count)
        WritingKind.Play -> pluralStringResource(Res.plurals.prompts__read__play, count, count)
        null -> stringResource(Res.string.prompts__read__mixed)
    }
}

/** Opens a new story from [prompt], with its kind of writing picked; a visitor joins first. */
@Composable
internal fun startFrom(prompt: LibraryPrompt): () -> Unit = startStory(prompt.promptId, prompt.kind.category)

/** The same for any prompt. @param category the kind of writing to start with, or null when the writer picks. */
@Composable
internal fun startStory(promptId: String, category: String?): () -> Unit {
    val signIn by LocalGhemotocBackend.current.session.signInState.collectAsState(SignInState.Checking)
    val navigator = LocalAppNavigator.current
    val newStory = rememberNewStory(promptId, category)
    return { if (signIn == SignInState.SignedOut) navigator.open(AppRoute.Join) else newStory.open() }
}
