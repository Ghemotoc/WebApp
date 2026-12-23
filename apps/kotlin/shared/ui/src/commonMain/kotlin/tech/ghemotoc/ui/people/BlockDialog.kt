/*
 * "Block @name?", saying what a block does before anything happens (APPS-HUB-2; the website's
 * BlockDialog, S1-E5-05).
 * Who calls it: the story page and the writer's page.
 * What it calls next: BlockFlow.
 */
package tech.ghemotoc.ui.people

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.BlockRepository
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__blockDialog__body
import tech.ghemotoc.ui.resources.people__blockDialog__cancel
import tech.ghemotoc.ui.resources.people__blockDialog__confirm
import tech.ghemotoc.ui.resources.people__blockDialog__failed
import tech.ghemotoc.ui.resources.people__blockDialog__saving
import tech.ghemotoc.ui.resources.people__blockDialog__title
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText

/** Keeps a block on its way while the phone turns. */
class BlockViewModel(blocks: BlockRepository) : ViewModel() {
    /** The block. */
    val flow = BlockFlow(viewModelScope, blocks)
}

/**
 * Asks before blocking.
 *
 * @param handle the writer's username.
 * @param onClose the member changed their mind.
 * @param onBlocked the writer is blocked: the screen leaves the page or loads it again.
 */
@Composable
fun BlockDialog(handle: String, onClose: () -> Unit, onBlocked: () -> Unit) {
    val blocks = LocalGhemotocBackend.current.blocks
    val flow = viewModel(key = "block-$handle") { BlockViewModel(blocks) }.flow
    val step by flow.step.collectAsStateWithLifecycle()
    val leavePage by rememberUpdatedState(onBlocked)
    LaunchedEffect(step) { if (step == BlockStep.Blocked) leavePage() }
    val close = {
        flow.close()
        onClose()
    }
    AlertDialog(
        onDismissRequest = close,
        title = { Text(stringResource(Res.string.people__blockDialog__title, handle), style = GhemotocText.titleWindow) },
        text = { BlockDialogText(hasFailed = step == BlockStep.Failed) },
        confirmButton = { ConfirmButton(isSaving = step == BlockStep.Saving, onClick = { flow.block(handle) }) },
        dismissButton = { TextButton(onClick = close) { Text(stringResource(Res.string.people__blockDialog__cancel)) } },
    )
}

/** What a block does and, after a failed try, that it didn't work. */
@Composable
private fun BlockDialogText(hasFailed: Boolean) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        Text(stringResource(Res.string.people__blockDialog__body))
        if (hasFailed) {
            Text(
                stringResource(Res.string.people__blockDialog__failed),
                Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                color = MaterialTheme.colorScheme.error,
            )
        }
    }
}

/** Block, in the destructive colour. */
@Composable
private fun ConfirmButton(isSaving: Boolean, onClick: () -> Unit) {
    val text = if (isSaving) Res.string.people__blockDialog__saving else Res.string.people__blockDialog__confirm
    TextButton(
        onClick = onClick,
        enabled = !isSaving,
        colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.error),
    ) {
        Text(stringResource(text))
    }
}
