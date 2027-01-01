/*
 * A colored card with a title, one line of facts and one button (S1-E16-18a; ContentCard with a
 * button on the design boards).
 * Who calls it: Continue reading on Home; the featured story and the last draft follow.
 * What it calls next: ContentCard for the box, MainButton for the action.
 */
package tech.ghemotoc.ui.components

import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The card's button.
 *
 * @property text one or two words.
 * @property spokenText the same with the story's name, for screen readers.
 */
class CardAction(val text: String, val spokenText: String, val run: () -> Unit)

/** The most lines a title takes beside the button; large text shows all of it. */
private const val TITLE_LINES = 2

/**
 * The card. The words and the button share a line; with large text the button goes
 * under them and takes the whole width.
 *
 * @param facts one line, such as the chapter and how much of it is read.
 * @param languageCode the language [title] is in, or null for the app's own.
 * @param underWords what stands under the facts and is as wide as the words, such as the bar of a
 *   chapter that is being read.
 */
@Composable
fun ActionCard(
    title: String,
    facts: String,
    action: CardAction,
    languageCode: String? = null,
    underWords: @Composable () -> Unit = {},
) {
    // The tap listener outlives a refresh, so it always does what the newest card says.
    val currentAction by rememberUpdatedState(action)
    // A tap anywhere on the card counts too. Screen readers meet the button alone, so they don't
    // hear the same action twice.
    val card = Modifier.pointerInput(Unit) { detectTapGestures { currentAction.run() } }
    val isLarge = hasLargeText()
    ContentCard(card, gap = GhemotocSpace.medium) {
        if (isLarge) {
            Column {
                CardWords(title, facts, languageCode)
                underWords()
            }
            CardButton(action, Modifier.fillMaxWidth())
        } else {
            Row(horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.medium), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    CardWords(title, facts, languageCode)
                    underWords()
                }
                CardButton(action)
            }
        }
    }
}

/** The title and the facts under it. */
@Composable
private fun CardWords(title: String, facts: String, languageCode: String?) {
    val color = GhemotocTokens.colors.onCard
    Column {
        Text(
            title,
            Modifier.semantics { heading() },
            style = GhemotocText.titleCard.inLanguage(languageCode),
            color = color,
            maxLines = if (hasLargeText()) Int.MAX_VALUE else TITLE_LINES,
            overflow = TextOverflow.Ellipsis,
        )
        FactsText(facts, style = GhemotocText.meta, color = color)
    }
}

/** The small main button. */
@Composable
private fun CardButton(action: CardAction, modifier: Modifier = Modifier) =
    MainButton(action.text, onClick = action.run, modifier, spokenText = action.spokenText, isSmall = true)
