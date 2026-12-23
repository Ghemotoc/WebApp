/*
 * The messages of one chat, the newest at the foot (S1-E16-23; board E13).
 * Who calls it: ChatScreen.
 * What it calls next: PostRow for each, the clipboard, ReportSheet and, for a link to a story, the
 * story's page.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import kotlin.time.Clock
import kotlin.time.Instant
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.core.rules.CalendarDay
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.clockTime
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PostRow
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appInbox__copyText
import tech.ghemotoc.ui.resources.common__actions__report
import tech.ghemotoc.ui.resources.messages__about__privacy
import tech.ghemotoc.ui.resources.messages__chat__removed
import tech.ghemotoc.ui.resources.messages__chat__startHint
import tech.ghemotoc.ui.resources.messages__chat__today
import tech.ghemotoc.ui.resources.messages__chat__you
import tech.ghemotoc.ui.story.chapterCountLine
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The messages and the line about who can read them. */
@Composable
internal fun ChatMessages(chat: ChatAnswer) {
    var toReport by remember { mutableStateOf<ReportedItem?>(null) }
    val newestFirst = chat.messages.asReversed()
    // Upside down, so the chat opens at its newest message and stays there above the keyboard.
    LazyColumn(Modifier.fillMaxSize(), reverseLayout = true, verticalArrangement = Arrangement.Top) {
        // Always the first item: it keeps the foot in sight when a message comes in.
        item(key = "foot") { Spacer(Modifier.height(GhemotocSpace.small)) }
        itemsIndexed(newestFirst, key = { _, message -> message.id }) { index, message ->
            PageSection(top = GhemotocSpace.none) {
                Column {
                    val before = newestFirst.getOrNull(index + 1)
                    if (dayFor(message) != before?.let { dayFor(it) }) DayLine(message)
                    CompositionLocalProvider(LocalHasLineUnder provides (index > 0)) {
                        ChatMessage(chat, message) { toReport = it }
                    }
                }
            }
        }
        item(key = "privacy") {
            PageSection(top = GhemotocSpace.small) {
                Column {
                    CenteredHint(stringResource(Res.string.messages__about__privacy))
                    if (chat.messages.isEmpty() && chat.canSend) {
                        val hint = stringResource(Res.string.messages__chat__startHint, chat.shownName)
                        CenteredHint(hint, Modifier.padding(top = GhemotocSpace.large))
                    }
                }
            }
        }
    }
    toReport?.let { ReportSheet(it, onClose = { toReport = null }) }
}

/** The day a message was sent, on this phone's calendar. */
private fun dayFor(message: MessageAnswer): CalendarDay? = Instant.parseOrNull(message.at)?.let { dayOf(it) }

/** "Today", or the date. */
@Composable
private fun DayLine(message: MessageAnswer) {
    val moment = Instant.parseOrNull(message.at) ?: return
    val isToday = dayOf(moment) == dayOf(Clock.System.now())
    val words = if (isToday) stringResource(Res.string.messages__chat__today) else longDate(moment)
    CenteredHint(words, Modifier.padding(top = GhemotocSpace.medium).semantics { heading() })
}

/** One message. Holding it opens Copy and Report; a screen reader offers the same as actions. */
@Composable
private fun ChatMessage(chat: ChatAnswer, message: MessageAnswer, onReport: (ReportedItem) -> Unit) {
    val name = if (message.isFromMe) stringResource(Res.string.messages__chat__you) else chat.shownName
    val time = Instant.parseOrNull(message.at)?.let { RowEnd(clockTime(it)) }
    val item = reportedMessage(chat.handle, chat.shownName, message)
    val actions = messageActions(message, onReport = { onReport(item) })
    var isMenuOpen by remember { mutableStateOf(false) }
    val body = message.body
    Box {
        PostRow(
            name,
            time,
            text = if (body == null) stringResource(Res.string.messages__chat__removed) else withoutLastLink(body, GhemotocBrand.siteUrl),
            modifier = if (actions.isEmpty()) Modifier else Modifier.heldFor(actions) { isMenuOpen = true },
            isRemoved = body == null,
        ) {
            storyLinksIn(body.orEmpty(), GhemotocBrand.siteUrl).forEach { StoryLinkCard(it) }
        }
        DropdownMenu(isMenuOpen, onDismissRequest = { isMenuOpen = false }, containerColor = GhemotocTokens.colors.paper) {
            actions.forEach { MenuLine(it.words, onClose = { isMenuOpen = false }, onPick = it.run) }
        }
    }
}

/** One thing to do with a message. */
private class MessageAction(val words: String, val run: () -> Unit)

/** Copy text and, for the other person's message, Report. A removed message has neither. */
@Composable
private fun messageActions(message: MessageAnswer, onReport: () -> Unit): List<MessageAction> {
    val body = message.body ?: return emptyList()
    val copy = copyText()
    val copyAction = MessageAction(stringResource(Res.string.appInbox__copyText)) { copy(body) }
    if (message.isFromMe) return listOf(copyAction)
    return listOf(copyAction, MessageAction(stringResource(Res.string.common__actions__report), onReport))
}

/** Puts text on the clipboard. */
@Composable
@Suppress("DEPRECATION") // The newer clipboard has no shared way to make a text entry on both phones.
private fun copyText(): (String) -> Unit {
    val clipboard = LocalClipboardManager.current
    return { clipboard.setText(AnnotatedString(it)) }
}

/** Opens the menu when the message is held, with the same [actions] for screen readers. */
@Composable
private fun Modifier.heldFor(actions: List<MessageAction>, onHeld: () -> Unit): Modifier {
    val haptics = LocalHapticFeedback.current
    val open by rememberUpdatedState(onHeld)
    return this
        .pointerInput(Unit) {
            detectTapGestures(onLongPress = {
                haptics.performHapticFeedback(HapticFeedbackType.LongPress)
                open()
            })
        }
        .semantics(mergeDescendants = true) {
            customActions = actions.map { action ->
                CustomAccessibilityAction(action.words) {
                    action.run()
                    true
                }
            }
        }
}

/** A story someone linked: its title and length, or the plain address while they aren't known. */
@Composable
private fun StoryLinkCard(link: StoryLink) {
    val navigator = LocalAppNavigator.current
    val stories = LocalGhemotocBackend.current.stories
    val story by produceState<StoryPageAnswer?>(null, link.storySlug) {
        value = (stories.storyPage(link.storySlug) as? DataResult.Success)?.value
    }
    val shape = RoundedCornerShape(GhemotocRadii.card)
    ContentCard(
        Modifier.padding(top = GhemotocSpace.small).clip(shape).clickable(role = Role.Button) { navigator.open(link.route) },
        gap = GhemotocSpace.hairline,
    ) {
        val shown = story
        val title = shown?.title ?: "${GhemotocBrand.siteUrl.substringAfter("://")}/s/${link.storySlug}"
        Text(title, style = GhemotocText.titleCard, color = GhemotocTokens.colors.heading)
        shown?.let { chapterCountLine(it) }?.let { FactsText(it, style = GhemotocText.meta, color = GhemotocTokens.colors.meta) }
    }
}
