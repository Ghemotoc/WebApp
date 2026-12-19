/*
 * Blocks and unblocks a member (APPS-3; milestone 1: Report and Block).
 * Who calls it: Block on a profile, a comment's menu and the blocked accounts list.
 * What it calls next: set_block(), the same function as the website's people/api/blocks.ts,
 * so a block made in an app hides the same things everywhere (CLAUDE.md rule 6).
 */
package tech.ghemotoc.data

import tech.ghemotoc.core.database.SetBlockRpc

/** Blocks members by their username. */
class BlockRepository(private val calls: DatabaseCalls) {
    /** Blocks [handle] when [shouldBlock] is true, unblocks them when false. */
    suspend fun setBlock(handle: String, shouldBlock: Boolean): DataResult<Unit> =
        calls.call(
            SetBlockRpc.NAME,
            SetBlockRpc.Args(shouldBlock = shouldBlock, targetHandle = handle),
            SetBlockRpc.Args.serializer(),
            SetBlockRpc.result,
        ).map { }
}
