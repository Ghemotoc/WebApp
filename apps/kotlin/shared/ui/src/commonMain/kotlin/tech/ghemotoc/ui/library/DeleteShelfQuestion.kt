/*
 * Asks before a shelf is deleted, because it can't come back (APPS-LIB-1; board X20b).
 * Who calls it: EditShelfScreen.
 * What it calls next: whatever the page passes as onDelete.
 */
package tech.ghemotoc.ui.library

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__cancel
import tech.ghemotoc.ui.resources.appLibrary__delete
import tech.ghemotoc.ui.resources.appLibrary__deleteBody
import tech.ghemotoc.ui.resources.appLibrary__deleteQuestion

/** The question. @param onKeep Cancel, the back gesture or a tap outside. */
@Composable
internal fun DeleteShelfQuestion(shelfName: String, onDelete: () -> Unit, onKeep: () -> Unit) {
    WindowPage(
        stringResource(Res.string.appLibrary__deleteQuestion, shelfName),
        onClose = onKeep,
        buttons = {
            MainButton(stringResource(Res.string.appLibrary__delete), onDelete)
            QuietButton(stringResource(Res.string.appLibrary__cancel), onKeep)
        },
    ) {
        WindowText(stringResource(Res.string.appLibrary__deleteBody))
    }
}
