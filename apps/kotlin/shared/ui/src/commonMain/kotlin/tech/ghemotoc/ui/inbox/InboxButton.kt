/*
 * The Inbox button with its count (APPS-HUB-4; board K09: 1 to 9, then 9+, nothing at 0).
 * Who calls it: HomeList, in the bar above the title.
 * What it calls next: nothing; the screen says what a tap opens.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.sizeIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.LifecycleResumeEffect
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.BarButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.common__nav__inbox
import tech.ghemotoc.ui.resources.common__nav__inboxManyUnread
import tech.ghemotoc.ui.resources.common__nav__inboxUnread
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How often the count is asked for while the page is in view, as on the website. */
private const val REFRESH_EVERY_MILLIS = 60_000L

/** The badge's size at the usual text size; it grows with larger text. */
private val BadgeSize = 20.dp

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
    Box {
        BarButton(GhemotocIcons.Messages, inboxName(count), onClick)
        val words = badgeText(count) ?: return@Box
        Box(
            Modifier
                .align(Alignment.TopEnd)
                .offset(x = (-3).dp, y = 4.dp)
                .background(GhemotocTokens.colors.plumTo, RoundedCornerShape(percent = 50))
                .sizeIn(minWidth = BadgeSize, minHeight = BadgeSize)
                .padding(horizontal = 2.dp)
                // The button's name says the number already.
                .clearAndSetSemantics { },
            contentAlignment = Alignment.Center,
        ) {
            Text(
                words,
                style = MaterialTheme.typography.labelSmall.copy(fontSize = 12.sp, lineHeight = 16.sp),
                fontWeight = FontWeight.SemiBold,
                color = GhemotocTokens.colors.onPlum,
                maxLines = 1,
            )
        }
    }
}

/** "Inbox", "Inbox, 3 new" or "Inbox, 9+ new": the name holds what the badge shows. */
@Composable
private fun inboxName(count: Int): String {
    val words = badgeText(count) ?: return stringResource(Res.string.common__nav__inbox)
    return if (count > BADGE_COUNT_CAP) {
        stringResource(Res.string.common__nav__inboxManyUnread, words)
    } else {
        pluralStringResource(Res.plurals.common__nav__inboxUnread, count, words)
    }
}
