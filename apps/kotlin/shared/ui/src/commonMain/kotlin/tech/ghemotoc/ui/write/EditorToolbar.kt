/*
 * The foot of the editor: "Saved · 1,240 words", or bold, italic and scene break while the writer is
 * typing (S1-E16-13; boards D05 and X23 of 23 Dec 2026).
 * Who calls it: ChapterEditorScreen. It stays above the keyboard.
 * What it calls next: ChapterEditorState.
 */
package tech.ghemotoc.ui.write

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.isTraversalGroup
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontStyle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.SaveState
import tech.ghemotoc.data.isOn
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.editor__insert__sceneBreak
import tech.ghemotoc.ui.resources.editor__toolbar__bold
import tech.ghemotoc.ui.resources.editor__toolbar__italic
import tech.ghemotoc.ui.resources.editor__toolbar__label
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Drawn letters, the same in every language; their names are read out instead. */
private const val BOLD_SIGN = "B"
private const val ITALIC_SIGN = "I"

/**
 * The foot of the page: where the text is safe and how long it is, or the buttons for the words
 * while the writer is typing.
 *
 * @param typed the text the cursor is in, or null while nobody types.
 * @param savedLine the line without a cursor on the page.
 * @param hasLineOver a thin line keeps the saved line apart from the words that scroll under it.
 */
@Composable
internal fun EditorFoot(typed: ChapterEditorState?, savedLine: @Composable () -> String, hasLineOver: Boolean = false) {
    val colors = GhemotocTokens.colors
    val isWriting = typed != null
    if (hasLineOver) HorizontalDivider(color = colors.border)
    Box(
        Modifier.fillMaxWidth()
            .background(if (isWriting) colors.navGlass else colors.editorPaper)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom))
            .heightIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.pageMargin),
        contentAlignment = Alignment.Center,
    ) {
        if (typed != null) {
            WordButtons(typed)
        } else {
            Text(savedLine(), Modifier.padding(vertical = GhemotocSpace.small), style = GhemotocText.meta.centered(), color = colors.meta)
        }
    }
}

/** "Saved · 1,240 words". */
@Composable
internal fun savedWords(page: ChapterEditorState, save: SaveState): String {
    val count = remember(page.body) { wordCount(page.body) }
    val word = saveWord(save)?.let { stringResource(it) }
    return metaLine(word, wordsText(count))
}

/** Bold, italic and a scene break. */
@Composable
private fun WordButtons(page: ChapterEditorState) {
    val label = stringResource(Res.string.editor__toolbar__label)
    val sign = GhemotocText.titleCard
    Row(
        Modifier.semantics { contentDescription = label; isTraversalGroup = true },
        Arrangement.spacedBy(GhemotocSpace.small),
        Alignment.CenterVertically,
    ) {
        LookButton(BOLD_SIGN, sign, Res.string.editor__toolbar__bold, page.isOn(Emphasis.Bold)) { page.toggle(Emphasis.Bold) }
        LookButton(ITALIC_SIGN, sign.copy(fontStyle = FontStyle.Italic), Res.string.editor__toolbar__italic, page.isOn(Emphasis.Italic)) {
            page.toggle(Emphasis.Italic)
        }
        SceneBreakButton(page::addSceneBreak)
    }
}

/** A button that stays pressed while its look is on. */
@Composable
private fun LookButton(sign: String, style: TextStyle, name: StringResource, isOn: Boolean, onPress: () -> Unit) {
    val colors = GhemotocTokens.colors
    val spokenName = stringResource(name)
    val shape = RoundedCornerShape(GhemotocRadii.field)
    Box(
        Modifier.size(GhemotocSize.touch)
            .clip(shape)
            .background(if (isOn) colors.chipOn else Color.Transparent)
            .toggleable(isOn, role = Role.Switch, onValueChange = { onPress() })
            .semantics { contentDescription = spokenName },
        contentAlignment = Alignment.Center,
    ) {
        Text(sign, Modifier.clearAndSetSemantics { }, style = style, color = if (isOn) colors.chipOnText else colors.heading)
    }
}

/** Three stars between two scenes. */
@Composable
private fun SceneBreakButton(onPress: () -> Unit) {
    val spokenName = stringResource(Res.string.editor__insert__sceneBreak)
    Box(
        Modifier.heightIn(min = GhemotocSize.touch)
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .clickable(role = Role.Button, onClick = onPress)
            .padding(horizontal = GhemotocSpace.medium)
            .semantics { contentDescription = spokenName },
        contentAlignment = Alignment.Center,
    ) {
        Text(
            SCENE_BREAK,
            Modifier.clearAndSetSemantics { },
            style = GhemotocText.label,
            color = GhemotocTokens.colors.heading,
        )
    }
}
