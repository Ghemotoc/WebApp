/*
 * Asks before a shelf is deleted, because it can't come back (APPS-LIB-1; board X20b).
 * Who calls it: EditShelfScreen.
 * What it calls next: whatever the page passes as onDelete.
 */
package tech.ghemotoc.ui.library

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__cancel
import tech.ghemotoc.ui.resources.appLibrary__delete
import tech.ghemotoc.ui.resources.appLibrary__deleteBody
import tech.ghemotoc.ui.resources.appLibrary__deleteQuestion
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The question. @param onKeep Cancel, the back gesture or a tap outside. */
@Composable
internal fun DeleteShelfQuestion(shelfName: String, onDelete: () -> Unit, onKeep: () -> Unit) {
    val colors = GhemotocTokens.colors
    AlertDialog(
        onDismissRequest = onKeep,
        confirmButton = { MainButton(stringResource(Res.string.appLibrary__delete), onDelete) },
        dismissButton = { QuietButton(stringResource(Res.string.appLibrary__cancel), onKeep) },
        title = {
            Text(
                stringResource(Res.string.appLibrary__deleteQuestion, shelfName),
                style = MaterialTheme.typography.headlineSmall,
            )
        },
        text = {
            Text(stringResource(Res.string.appLibrary__deleteBody), style = MaterialTheme.typography.bodyMedium)
        },
        shape = RoundedCornerShape(GhemotocRadii.dialog),
        containerColor = colors.surfaceDialog,
        titleContentColor = colors.heading,
        textContentColor = colors.body,
    )
}
