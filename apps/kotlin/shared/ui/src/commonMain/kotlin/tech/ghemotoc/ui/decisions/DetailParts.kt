/*
 * The parts of a page about one thing: its name in the middle, a small line, then labels with their
 * text and a fine line under each (S1-E16-37, boards W05b and W05e).
 * Who calls it: DecisionScreen and SentReportScreen.
 * What it calls next: nothing of ours.
 */
package tech.ghemotoc.ui.decisions

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FACT_DOT
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The heading. @param line the small line under it, such as the day and the reference. */
@Composable
internal fun DetailHead(title: String, line: String) {
    Column(
        Modifier.fillMaxWidth().padding(top = GhemotocSpace.medium, bottom = GhemotocSpace.medium),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        Text(
            title,
            Modifier.fillMaxWidth().semantics { heading() },
            style = GhemotocText.titleMessage.centered(),
            color = GhemotocTokens.colors.heading,
        )
        FactsText(
            if (hasLargeText()) line else line.withWholeFacts(),
            Modifier.fillMaxWidth(),
            style = GhemotocText.meta.centered(),
            color = GhemotocTokens.colors.meta,
        )
    }
}

/** The facts with spaces that don't break, so that a day stays on one line. Large text needs every break. */
private fun String.withWholeFacts(): String = split(FACT_DOT).joinToString(FACT_DOT) { it.replace(' ', '\u00A0') }

/** A small line in the middle. */
@Composable
internal fun DetailLine(text: String, modifier: Modifier = Modifier) {
    Text(text, modifier.fillMaxWidth(), style = GhemotocText.meta.centered(), color = GhemotocTokens.colors.meta)
}

/** A label and its text. A screen reader reads the two together. */
@Composable
internal fun DetailFact(label: StringResource, text: String) {
    Column(
        Modifier.fillMaxWidth().semantics(mergeDescendants = true) { }.padding(vertical = GhemotocSpace.medium),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.hairline),
    ) {
        Text(stringResource(label), style = GhemotocText.label, color = GhemotocTokens.colors.heading)
        Text(text, style = GhemotocText.body, color = GhemotocTokens.colors.body)
    }
    HorizontalDivider(color = GhemotocTokens.colors.border)
}
