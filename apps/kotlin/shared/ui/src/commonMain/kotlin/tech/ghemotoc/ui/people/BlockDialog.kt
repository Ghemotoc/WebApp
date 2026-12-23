/*
 * "Block @name?", saying what a block does before anything happens (APPS-HUB-2; the website's
 * BlockDialog, S1-E5-05).
 * Who calls it: the story page and the writer's page.
 * What it calls next: BlockFlow, inside a WindowPage.
 */
package tech.ghemotoc.ui.people

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.BlockRepository
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.people__blockDialog__body
import tech.ghemotoc.ui.resources.people__blockDialog__cancel
import tech.ghemotoc.ui.resources.people__blockDialog__confirm
import tech.ghemotoc.ui.resources.people__blockDialog__failed
import tech.ghemotoc.ui.resources.people__blockDialog__saving
import tech.ghemotoc.ui.resources.people__blockDialog__title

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
    val isSaving = step == BlockStep.Saving
    val confirmWords = if (isSaving) Res.string.people__blockDialog__saving else Res.string.people__blockDialog__confirm
    WindowPage(
        stringResource(Res.string.people__blockDialog__title, handle),
        onClose = close,
        buttons = {
            MainButton(stringResource(confirmWords), onClick = { flow.block(handle) }, isResting = isSaving)
            QuietButton(stringResource(Res.string.people__blockDialog__cancel), close)
        },
    ) {
        WindowText(stringResource(Res.string.people__blockDialog__body))
        if (step == BlockStep.Failed) ProblemLine(stringResource(Res.string.people__blockDialog__failed))
    }
}
