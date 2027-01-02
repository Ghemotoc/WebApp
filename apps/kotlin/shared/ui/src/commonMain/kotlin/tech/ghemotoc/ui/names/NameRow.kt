/*
 * One name in a list, with "Use" at its end, and the letters that lead to the lists (S1-E16-83; boards D36 to D38).
 * Who calls it: every page of names.
 * What it calls next: the window for a new character, through the function the page passes.
 */
package tech.ghemotoc.ui.names

import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.CharacterName
import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.data.letterOfSlug
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.names__letters__label
import tech.ghemotoc.ui.resources.names__letters__lastLabel
import tech.ghemotoc.ui.resources.names__list__uncertain
import tech.ghemotoc.ui.resources.names__use__short
import tech.ghemotoc.ui.resources.names__use__shortLabel
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How many letters stand beside each other on a phone, on a tablet and at large text. */
private const val LETTERS_ON_PHONE = 7
private const val LETTERS_ON_TABLET = 10
private const val LARGE_LETTERS = 4

/** The row. @param showsLanguages false where every name belongs to one language. */
@Composable
internal fun NameRow(name: CharacterName, showsLanguages: Boolean, useName: (String) -> Unit) {
    val languages = if (showsLanguages) labelsOf(name) else ""
    val spoken = stringResource(Res.string.names__use__shortLabel, name.name)
    ListRow(
        name.name,
        line = metaLine(meaningOf(name), languages).ifEmpty { null },
        look = titleLook(GhemotocText.titleRow.inLanguage(name.spokenLanguage)),
        onOpen = null,
        after = {
            LinkButton(
                stringResource(Res.string.names__use__short),
                { useName(name.name) },
                Modifier.semantics { contentDescription = spoken },
            )
        },
    )
}

/** The meaning, "The origin isn't certain", or null while nobody has found it. */
@Composable
internal fun meaningOf(name: CharacterName): String? =
    if (name.isUncertain) stringResource(Res.string.names__list__uncertain) else name.meaning

/** The card's second line, in the language the meaning is written in. */
@Composable
internal fun meaningStyle(name: CharacterName): TextStyle =
    if (name.isUncertain) GhemotocText.body else GhemotocText.body.inLanguage(name.meaningLanguage)

/** "Swedish first name", or "Danish, Swedish" for a name that more than one language uses. */
internal fun originOf(name: CharacterName, kind: NamesKind): String = name.languages.singleOrNull()?.one(kind) ?: labelsOf(name)

private fun labelsOf(name: CharacterName): String = name.languages.mapNotNull { it.label }.joinToString()

/** The letters beside each other, each as wide as the others. @param onPick gets the letter as an address writes it. */
@Composable
internal fun LetterGrid(letters: List<String>, kind: NamesKind, onPick: (String) -> Unit) {
    val inARow = when {
        hasLargeText() -> LARGE_LETTERS
        hasSideMenu(windowSize()) -> LETTERS_ON_TABLET
        else -> LETTERS_ON_PHONE
    }
    // Emma's letters stand in boxes with room between them; Avery's touch each other and have no line.
    val gap = if (isApplePhone) GhemotocSpace.tiny else GhemotocSpace.none
    Column(verticalArrangement = Arrangement.spacedBy(gap)) {
        letters.chunked(inARow).forEach { line ->
            Row(horizontalArrangement = Arrangement.spacedBy(gap)) {
                line.forEach { letter -> LetterTile(letter, kind, Modifier.weight(1f)) { onPick(letter) } }
                // A line that isn't full keeps its letters as narrow as the lines above.
                repeat(inARow - line.size) { Spacer(Modifier.weight(1f)) }
            }
        }
    }
}

/** One letter; a screen reader hears what it opens. */
@Composable
private fun LetterTile(letter: String, kind: NamesKind, modifier: Modifier, onPress: () -> Unit) {
    val shape = RoundedCornerShape(GhemotocRadii.field)
    val shown = letterOfSlug(letter)
    val spoken = lettersLabel(shown, kind)
    Box(
        modifier
            .clip(shape)
            .then(if (isApplePhone) Modifier.border(GhemotocFixed.line, GhemotocTokens.colors.controlBorder, shape) else Modifier)
            .clickable(role = Role.Button, onClick = onPress)
            .heightIn(min = GhemotocSize.letterTile)
            .semantics { contentDescription = spoken },
        contentAlignment = Alignment.Center,
    ) {
        Text(shown, Modifier.clearAndSetSemantics { }, style = GhemotocText.titleCard, color = GhemotocTokens.colors.heading)
    }
}

/** "First names that start with T". */
@Composable
internal fun lettersLabel(letter: String, kind: NamesKind): String =
    stringResource(if (kind == NamesKind.Last) Res.string.names__letters__lastLabel else Res.string.names__letters__label, letter)
