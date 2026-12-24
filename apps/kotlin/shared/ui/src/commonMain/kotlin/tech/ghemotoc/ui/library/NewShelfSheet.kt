/*
 * New shelf: a name and Create (APPS-LIB-1; board X19).
 * Who calls it: LibraryScreen.
 * What it calls next: NewShelfModel.create().
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.SheetValue
import androidx.compose.material3.rememberBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__close
import tech.ghemotoc.ui.resources.appLibrary__create
import tech.ghemotoc.ui.resources.appLibrary__nameLabel
import tech.ghemotoc.ui.resources.appLibrary__newShelf
import tech.ghemotoc.ui.resources.appLibrary__newShelfHint
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The sheet; it closes itself once the shelf is made. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun NewShelfSheet(model: NewShelfModel, onClose: () -> Unit) {
    val form by model.state.collectAsStateWithLifecycle()
    val nameFocus = remember { FocusRequester() }
    LaunchedEffect(form.isDone) { if (form.isDone) onClose() }
    // The field to fix takes the focus back.
    LaunchedEffect(form.refusal) { if (form.refusal?.isAboutName == true) nameFocus.requestFocus() }
    ModalBottomSheet(
        onDismissRequest = onClose,
        // Open or closed, never half: the button must stay above the keyboard.
        sheetState = rememberBottomSheetState(SheetValue.Hidden, setOf(SheetValue.Hidden, SheetValue.Expanded)),
        containerColor = GhemotocTokens.colors.surfaceDialog,
    ) {
        Column(
            Modifier.imePadding().padding(start = GhemotocSpace.sheetEdge, end = GhemotocSpace.sheetEdge, bottom = GhemotocSpace.sheetFoot),
            verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.weight(1f)) { SectionTitle(stringResource(Res.string.appLibrary__newShelf)) }
                LinkButton(stringResource(Res.string.appLibrary__close), onClose)
            }
            ShelfNameField(
                name = form.name,
                onChange = model::typeName,
                refusal = form.refusal,
                fieldModifier = Modifier.focusRequester(nameFocus),
                hint = stringResource(Res.string.appLibrary__newShelfHint),
                onDone = model::create,
            )
            ButtonGroup { MainButton(stringResource(Res.string.appLibrary__create), model::create, isResting = form.isBusy) }
        }
    }
}

/** A shelf's name, with the reason under it when the name must change, and any other reason below. */
@Composable
internal fun ShelfNameField(
    name: String,
    onChange: (String) -> Unit,
    refusal: ShelfRefusal?,
    onDone: () -> Unit,
    fieldModifier: Modifier = Modifier,
    hint: String? = null,
) {
    val reason = refusal?.let { stringResource(it.words) }
    val isAboutName = refusal?.isAboutName == true
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        TextField(
            label = stringResource(Res.string.appLibrary__nameLabel),
            value = name,
            onValueChange = onChange,
            fieldModifier = fieldModifier,
            typing = FieldTyping(
                KeyboardOptions(capitalization = KeyboardCapitalization.Sentences, imeAction = ImeAction.Done),
                onKeyboardDone = onDone,
            ),
            problem = reason.takeIf { isAboutName },
            hint = hint,
        )
        if (reason != null && !isAboutName) ProblemLine(reason)
    }
}
