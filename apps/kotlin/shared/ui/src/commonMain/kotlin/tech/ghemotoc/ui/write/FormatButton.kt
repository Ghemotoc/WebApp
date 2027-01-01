/*
 * One button of the editor's format bar: a sign, a word or a line icon (S1-E16-13, S1-E16-43; boards
 * X23, D14 and D15).
 * Who calls it: EditorToolbar.kt.
 * What it calls next: nothing. A press never takes the cursor out of the text.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontStyle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A button that does one thing. @param name read out; the drawing on it isn't. */
@Composable
internal fun PressButton(name: StringResource, onPress: () -> Unit, drawing: @Composable () -> Unit) =
    ButtonPlace(name, isOn = false, Modifier.clickable(role = Role.Button, onClick = onPress), drawing)

/** A button that stays pressed while its look is on. @param role a radio button when one of a few is on. */
@Composable
internal fun SwitchButton(
    name: StringResource,
    isOn: Boolean,
    onPress: () -> Unit,
    role: Role = Role.Switch,
    drawing: @Composable () -> Unit,
) {
    val press = if (role == Role.RadioButton) {
        Modifier.selectable(isOn, role = role, onClick = onPress)
    } else {
        Modifier.toggleable(isOn, role = role, onValueChange = { onPress() })
    }
    ButtonPlace(name, isOn, press, drawing)
}

@Composable
private fun ButtonPlace(name: StringResource, isOn: Boolean, press: Modifier, drawing: @Composable () -> Unit) {
    val colors = GhemotocTokens.colors
    val spokenName = stringResource(name)
    Box(
        Modifier.defaultMinSize(minWidth = GhemotocSize.barButton, minHeight = GhemotocSize.touch)
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .background(if (isOn) colors.chipOn else Color.Transparent)
            .then(press)
            .semantics { contentDescription = spokenName },
        contentAlignment = Alignment.Center,
    ) {
        CompositionLocalProvider(LocalContentColor provides if (isOn) colors.chipOnText else colors.heading, content = drawing)
    }
}

/** "B" or "I" in the story's letters. */
@Composable
internal fun ButtonSign(sign: String, isItalic: Boolean = false) = Text(
    sign,
    Modifier.clearAndSetSemantics { },
    style = GhemotocText.titleCard.copy(fontStyle = if (isItalic) FontStyle.Italic else FontStyle.Normal),
)

/** A short word, or the stars of a scene break. */
@Composable
internal fun ButtonWord(word: String) =
    Text(word, Modifier.padding(horizontal = GhemotocSpace.small).clearAndSetSemantics { }, style = GhemotocText.label, maxLines = 1)

@Composable
internal fun ButtonIcon(icon: ImageVector) = Icon(icon, contentDescription = null, Modifier.size(GhemotocSize.iconLarge))
