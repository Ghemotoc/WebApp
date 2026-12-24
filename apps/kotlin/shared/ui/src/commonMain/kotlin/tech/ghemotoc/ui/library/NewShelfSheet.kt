/*
 * New shelf: a name and Create (APPS-LIB-1; board X19).
 * Who calls it: LibraryScreen.
 * What it calls next: NewShelfModel.create(), inside a WindowPage.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__create
import tech.ghemotoc.ui.resources.appLibrary__nameLabel
import tech.ghemotoc.ui.resources.appLibrary__newShelf
import tech.ghemotoc.ui.resources.appLibrary__newShelfHint
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The sheet; it closes itself once the shelf is made. */
@Composable
internal fun NewShelfSheet(model: NewShelfModel, onClose: () -> Unit) {
    val form by model.state.collectAsStateWithLifecycle()
    val nameFocus = remember { FocusRequester() }
    LaunchedEffect(form.isDone) { if (form.isDone) onClose() }
    // The field to fix takes the focus back.
    LaunchedEffect(form.refusal) { if (form.refusal?.isAboutName == true) nameFocus.requestFocus() }
    WindowPage(
        stringResource(Res.string.appLibrary__newShelf),
        onClose,
        buttons = { MainButton(stringResource(Res.string.appLibrary__create), model::create, isResting = form.isBusy) },
    ) {
        ShelfNameField(
            name = form.name,
            onChange = model::typeName,
            refusal = form.refusal,
            fieldModifier = Modifier.focusRequester(nameFocus),
            hint = stringResource(Res.string.appLibrary__newShelfHint),
            onDone = model::create,
        )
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
