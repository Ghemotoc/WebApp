/*
 * The windows between a member's typed words and sending them (S1-E16-36; on the website
 * RulesWalkthrough, KindWordsNudge and PersonalDetailsQuestion).
 * Who calls it: CommentsScreen, while BeforePosting has something to ask.
 * What it calls next: PageMarkdown for a rule's words; the community guidelines.
 *
 * The safe answer is always the main button, and closing a window keeps the typed words.
 */
package tech.ghemotoc.ui.posting

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.HelpPage
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.pagetext.PageMarkdown
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.comments__nudge__edit
import tech.ghemotoc.ui.resources.comments__nudge__explain
import tech.ghemotoc.ui.resources.comments__nudge__question
import tech.ghemotoc.ui.resources.comments__nudge__sendAnyway
import tech.ghemotoc.ui.resources.common__nav__guidelines
import tech.ghemotoc.ui.resources.privacy__personalDetails__change
import tech.ghemotoc.ui.resources.privacy__personalDetails__explain
import tech.ghemotoc.ui.resources.privacy__personalDetails__postAnyway
import tech.ghemotoc.ui.resources.privacy__personalDetails__question
import tech.ghemotoc.ui.resources.safety__rulesWalkthrough__done
import tech.ghemotoc.ui.resources.safety__rulesWalkthrough__intro
import tech.ghemotoc.ui.resources.safety__rulesWalkthrough__next
import tech.ghemotoc.ui.resources.safety__rulesWalkthrough__progress
import tech.ghemotoc.ui.resources.safety__rulesWalkthrough__skip

/** The community guidelines among the legal pages. */
private const val GUIDELINES = "guidelines"

/**
 * The window for [question].
 *
 * @param onChange back to the text.
 * @param onSendAnyway sends it as it is.
 * @param onRulesDone the rules were read or skipped.
 */
@Composable
internal fun PostingWindows(
    question: PostingQuestion,
    language: String,
    onChange: () -> Unit,
    onSendAnyway: () -> Unit,
    onRulesDone: () -> Unit,
) = when (question) {
    is PostingQuestion.Rules -> RulesWindow(question.cards, language, onRulesDone, onChange)
    PostingQuestion.KindWords -> AskWindow(
        stringResource(Res.string.comments__nudge__question),
        stringResource(Res.string.comments__nudge__explain),
        change = stringResource(Res.string.comments__nudge__edit) to onChange,
        send = stringResource(Res.string.comments__nudge__sendAnyway) to onSendAnyway,
    )
    PostingQuestion.ContactDetails -> AskWindow(
        stringResource(Res.string.privacy__personalDetails__question),
        stringResource(Res.string.privacy__personalDetails__explain),
        change = stringResource(Res.string.privacy__personalDetails__change) to onChange,
        send = stringResource(Res.string.privacy__personalDetails__postAnyway) to onSendAnyway,
    )
}

/** A question with two answers, each a word and what it does. */
@Composable
private fun AskWindow(question: String, explanation: String, change: Pair<String, () -> Unit>, send: Pair<String, () -> Unit>) {
    WindowPage(
        question,
        onClose = change.second,
        buttons = {
            MainButton(change.first, change.second)
            QuietButton(send.first, send.second)
        },
    ) {
        WindowText(explanation)
    }
}

/** The short rules, one at a time. @param onClose closes them for now, so they come back at the next Send. */
@Composable
private fun RulesWindow(cards: List<HelpPage>, language: String, onDone: () -> Unit, onClose: () -> Unit) {
    var index by rememberSaveable { mutableStateOf(0) }
    val navigator = LocalAppNavigator.current
    val card = cards[index.coerceAtMost(cards.lastIndex)]
    val isLast = index >= cards.lastIndex
    WindowPage(
        card.title,
        onClose,
        onBack = if (index > 0) ({ index -= 1 }) else null,
        buttons = {
            val next = if (isLast) Res.string.safety__rulesWalkthrough__done else Res.string.safety__rulesWalkthrough__next
            MainButton(stringResource(next), { if (isLast) onDone() else index += 1 })
            if (!isLast) QuietButton(stringResource(Res.string.safety__rulesWalkthrough__skip), onDone)
        },
        contentKey = index,
    ) {
        if (index == 0) WindowText(stringResource(Res.string.safety__rulesWalkthrough__intro))
        HintLine(stringResource(Res.string.safety__rulesWalkthrough__progress, index + 1, cards.size))
        PageMarkdown(card.body, card.language.ifEmpty { language })
        LinkButton(
            stringResource(Res.string.common__nav__guidelines),
            {
                onClose()
                navigator.open(AppRoute.LegalDocument(GUIDELINES))
            },
        )
    }
}
