/*
 * The Inbox button with its count (APPS-HUB-4; board K09: 1 to 9, then 9+, nothing at 0).
 * Who calls it: HomeList, in the bar above the title; a tablet's menu, for the badge alone.
 * What it calls next: nothing; the screen says what a tap opens.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.sizeIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.font.FontWeight
import androidx.lifecycle.compose.LifecycleResumeEffect
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.AppleBarSpot
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LocalAppleBarButtons
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__nav__inbox
import tech.ghemotoc.ui.resources.common__nav__inboxUnread
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How often the count is asked for while the page is in view, as on the website. */
private const val REFRESH_EVERY_MILLIS = 60_000L

/** The most the number grows with large text; bigger, it would hide the icon it sits on. */
private const val LARGEST_BADGE_TEXT = 1.3f

/** Counts on every return to the page and once a minute while it stays in view. */
@Composable
fun KeepInboxCounted(inbox: InboxCountLoader) {
    val scope = rememberCoroutineScope()
    LifecycleResumeEffect(inbox) {
        val counting = scope.launch {
            while (true) {
                inbox.refresh()
                delay(REFRESH_EVERY_MILLIS)
            }
        }
        onPauseOrDispose { counting.cancel() }
    }
}

/**
 * The button.
 *
 * @param count how many new things there are.
 */
@Composable
fun InboxButton(count: Int, onClick: () -> Unit) {
    LocalAppleBarButtons.current?.let {
        return AppleBarSpot(it, GhemotocIcons.Messages.name, inboxName(count), onClick, badge = badgeText(count))
    }
    Box {
        IconButton(GhemotocIcons.Messages, inboxName(count), onClick)
        InboxBadge(
            count,
            Modifier.align(Alignment.TopEnd).offset(x = -GhemotocSize.badgeInwards, y = GhemotocSize.badgeDown),
        )
    }
}

/** The number on its pill; nothing at 0. A screen reader hears it in the button's own name. */
@Composable
fun InboxBadge(count: Int, modifier: Modifier = Modifier) {
    val words = badgeText(count) ?: return
    Box(
        modifier
            .background(GhemotocTokens.colors.plumTo, RoundedCornerShape(percent = 50))
            .sizeIn(minWidth = GhemotocSize.badge, minHeight = GhemotocSize.badge)
            .padding(horizontal = GhemotocSpace.hairline)
            .clearAndSetSemantics { },
        contentAlignment = Alignment.Center,
    ) {
        val scale = LocalDensity.current.fontScale
        val limit = minOf(scale, LARGEST_BADGE_TEXT) / scale
        val badge = GhemotocText.badge
        Text(
            words,
            style = badge.copy(fontSize = badge.fontSize * limit, lineHeight = badge.lineHeight * limit),
            fontWeight = FontWeight.SemiBold,
            color = GhemotocTokens.colors.onPlum,
            maxLines = 1,
        )
    }
}

/** "Inbox" or "Inbox, 23 new": the exact number, also when the badge stops at 9+ (Robert, 22 Dec 2026). */
@Composable
fun inboxName(count: Int): String =
    if (count <= 0) {
        stringResource(Res.string.common__nav__inbox)
    } else {
        pluralStringResource(Res.plurals.common__nav__inboxUnread, count, count)
    }
