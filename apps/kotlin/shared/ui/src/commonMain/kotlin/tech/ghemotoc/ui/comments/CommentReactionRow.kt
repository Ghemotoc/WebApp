/*
 * The reactions to a comment, and the way to add one (S1-E16-36; the website's ReactionBar).
 * Who calls it: CommentRows.
 * What it calls next: CommentsLoader.react().
 */
package tech.ghemotoc.ui.comments

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReactionKind
import tech.ghemotoc.ui.components.IconButtonBox
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.comments__reactions__add
import tech.ghemotoc.ui.resources.comments__reactions__chip
import tech.ghemotoc.ui.resources.comments__reactions__chipMine
import tech.ghemotoc.ui.resources.comments__reactions__names__fire
import tech.ghemotoc.ui.resources.comments__reactions__names__heart
import tech.ghemotoc.ui.resources.comments__reactions__names__laugh
import tech.ghemotoc.ui.resources.comments__reactions__names__sad
import tech.ghemotoc.ui.resources.comments__reactions__names__star
import tech.ghemotoc.ui.resources.comments__reactions__names__wow
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * The reactions people left, each with its count, then the way to add one. A visitor only sees the
 * counts. Where the line is full they go on under it.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun CommentReactionRow(comment: CommentAnswer, isMember: Boolean, loader: CommentsLoader, modifier: Modifier = Modifier) {
    val canReact = isMember && comment.state == CommentState.Live
    val left = ReactionKind.entries.filter { (comment.reactions.counts[it] ?: 0) > 0 }
    FlowRow(modifier, horizontalArrangement = Arrangement.End, itemVerticalAlignment = Alignment.CenterVertically) {
        left.forEach { kind ->
            ReactionCount(kind, comment.reactions, onPress = if (canReact) ({ loader.react(comment, kind) }) else null)
        }
        if (canReact) AddReaction(comment.reactions.mine) { loader.react(comment, it) }
    }
}

/** The icon with its count; the whole of it is the button. @param onPress null for a reader who can't react. */
@Composable
private fun ReactionCount(kind: ReactionKind, reactions: CommentReactions, onPress: (() -> Unit)?) {
    val isMine = reactions.mine == kind
    val count = reactions.counts[kind] ?: 0
    val words = if (isMine) Res.string.comments__reactions__chipMine else Res.string.comments__reactions__chip
    val spoken = stringResource(words, stringResource(nameOf(kind)), count)
    val color = if (isMine) GhemotocTokens.colors.link else GhemotocTokens.colors.meta
    Row(
        Modifier
            .clip(RoundedCornerShape(GhemotocRadii.field))
            .then(if (onPress != null) Modifier.toggleable(isMine, role = Role.Button, onValueChange = { onPress() }) else Modifier)
            .semantics { contentDescription = spoken }
            .heightIn(min = GhemotocSize.touch)
            .widthIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.small),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny, Alignment.CenterHorizontally),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(iconOf(kind), contentDescription = null, Modifier.size(GhemotocSize.icon), tint = color)
        // Bold as well as colored, so that color is never the only sign (WCAG 1.4.1).
        val style = if (isMine) GhemotocText.buttonSmall else GhemotocText.meta
        Text(count.toString(), Modifier.clearAndSetSemantics { }, style = style, color = color)
    }
}

/** A plus that opens the list (as on the website), with the six of them, each named. @param mine the reader's own, marked in the list. */
@Composable
private fun AddReaction(mine: ReactionKind?, onPick: (ReactionKind) -> Unit) {
    var isOpen by remember { mutableStateOf(false) }
    Box {
        IconButtonBox({ isOpen = true }) {
            val spokenName = stringResource(Res.string.comments__reactions__add)
            Icon(GhemotocIcons.Plus, spokenName, Modifier.size(GhemotocSize.icon), tint = GhemotocTokens.colors.meta)
        }
        DropdownMenu(expanded = isOpen, onDismissRequest = { isOpen = false }, containerColor = GhemotocTokens.colors.paper) {
            ReactionKind.entries.forEach { kind ->
                DropdownMenuItem(
                    text = { Text(stringResource(nameOf(kind)), style = GhemotocText.body) },
                    onClick = {
                        isOpen = false
                        onPick(kind)
                    },
                    modifier = Modifier.semantics { selected = kind == mine },
                    leadingIcon = { MenuPicture(iconOf(kind)) },
                    trailingIcon = if (kind == mine) ({ MenuPicture(GhemotocIcons.Check) }) else null,
                )
            }
        }
    }
}

/** An icon beside the words that say what it means. */
@Composable
private fun MenuPicture(icon: ImageVector) =
    Icon(icon, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = GhemotocTokens.colors.heading)

private fun iconOf(kind: ReactionKind): ImageVector = when (kind) {
    ReactionKind.HEART -> GhemotocIcons.ReactionHeart
    ReactionKind.FIRE -> GhemotocIcons.ReactionFire
    ReactionKind.LAUGH -> GhemotocIcons.ReactionLaugh
    ReactionKind.WOW -> GhemotocIcons.ReactionWow
    ReactionKind.SAD -> GhemotocIcons.ReactionSad
    ReactionKind.STAR -> GhemotocIcons.ReactionStar
}

private fun nameOf(kind: ReactionKind): StringResource = when (kind) {
    ReactionKind.HEART -> Res.string.comments__reactions__names__heart
    ReactionKind.FIRE -> Res.string.comments__reactions__names__fire
    ReactionKind.LAUGH -> Res.string.comments__reactions__names__laugh
    ReactionKind.WOW -> Res.string.comments__reactions__names__wow
    ReactionKind.SAD -> Res.string.comments__reactions__names__sad
    ReactionKind.STAR -> Res.string.comments__reactions__names__star
}
