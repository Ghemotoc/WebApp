/*
 * Blocking a writer (APPS-HUB-2; the website's BlockDialog, S1-E5-05).
 * Who calls it: BlockDialog.
 * What it calls next: BlockRepository.setBlock() → set_block(), which also ends any follow
 * between the two and hides each from the other (CLAUDE.md rule 6).
 */
package tech.ghemotoc.ui.people

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import tech.ghemotoc.data.BlockRepository
import tech.ghemotoc.data.DataResult

/** Where a block has got to. */
enum class BlockStep {
    /** The question is on screen. */
    Asking,

    /** The block is on its way. */
    Saving,

    /** It didn't go through; the member can try again. */
    Failed,

    /** The writer is blocked: the screen leaves their page. */
    Blocked,
}

/**
 * Blocks one writer.
 *
 * @param scope runs the call.
 * @param blocks saves the block.
 */
class BlockFlow(private val scope: CoroutineScope, private val blocks: BlockRepository) {
    private val current = MutableStateFlow(BlockStep.Asking)

    /** What the dialog draws. */
    val step: StateFlow<BlockStep> = current.asStateFlow()

    /** Blocks [handle]. A double tap blocks once. */
    fun block(handle: String) {
        if (current.value == BlockStep.Saving || current.value == BlockStep.Blocked) return
        current.value = BlockStep.Saving
        scope.launch {
            current.value = when (blocks.setBlock(handle, shouldBlock = true)) {
                is DataResult.Success -> BlockStep.Blocked
                is DataResult.Failure -> BlockStep.Failed
            }
        }
    }

    /** The dialog closed: a failed try is forgotten, one on its way is not. */
    fun close() {
        if (current.value == BlockStep.Failed) current.value = BlockStep.Asking
    }
}
