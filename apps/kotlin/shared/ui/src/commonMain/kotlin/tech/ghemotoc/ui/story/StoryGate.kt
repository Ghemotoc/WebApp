/*
 * The question in front of a work for adults (APPS-HUB-2; boards B23 and B23b for mature content,
 * B25 to B25e for a historical document; the website's MatureGate and HistoricalGateParts).
 * Who calls it: StoryFrame, over the frosted page. The reader uses it too.
 * What it calls next: onAccept → StoryPageLoader.openWork(); onGoBack leaves the page.
 *
 * Where the law asks for a real age check the box explains why and offers Go back alone, until
 * the apps have the check.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.api.HistoricalDocumentAnswer
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.adultGate__adultGate__title
import tech.ghemotoc.ui.resources.appStates__ageQuestion
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__acceptance
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__confirm
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__saveFailed
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__title
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__why
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__work
import tech.ghemotoc.ui.resources.historicalDocument__historicalGate__workNoYear
import tech.ghemotoc.ui.resources.matureGate__matureGate__adultsOnly
import tech.ghemotoc.ui.resources.matureGate__matureGate__askedEachVisit
import tech.ghemotoc.ui.resources.matureGate__matureGate__askedOnce
import tech.ghemotoc.ui.resources.matureGate__matureGate__confirm
import tech.ghemotoc.ui.resources.matureGate__matureGate__decline
import tech.ghemotoc.ui.resources.matureGate__matureGate__goBack
import tech.ghemotoc.ui.resources.matureGate__matureGate__lawAsks
import tech.ghemotoc.ui.resources.matureGate__matureGate__logInFirst
import tech.ghemotoc.ui.resources.matureGate__matureGate__saveFailed
import tech.ghemotoc.ui.resources.matureGate__matureGate__title
import tech.ghemotoc.ui.resources.matureGate__matureGate__work
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Terms of use, section 16, where the acceptance line points. */
private const val TERMS_ADDRESS = "${GhemotocBrand.siteUrl}/legal/terms#section-16"

/**
 * What the box says about the work.
 *
 * @property contentNote the writer's own note, or blank.
 * @property asksAgeOnly true for the question before a Young Adult or Adult text, which isn't mature content.
 * @property historical set when the work is published as a historical document.
 */
data class GateWork(
    val question: GateQuestion,
    val title: String,
    val author: String,
    val contentNote: String,
    val historical: HistoricalDocumentAnswer?,
    val isMember: Boolean,
    val asksAgeOnly: Boolean = false,
)

/** What a tap in the box does. */
class GateActions(val accept: (HistoricalAcceptance?) -> Unit, val goBack: () -> Unit)

/** The words around a marked part of a text: "before <mark>inside</mark> after". */
data class MarkedText(val before: String, val inside: String, val after: String)

/**
 * Splits [text] around its one <[mark]> part. The last closing mark counts, so a title that holds
 * the same letters can't cut the sentence short.
 *
 * @return the three parts; a text without the mark is all "before".
 */
fun splitMarked(text: String, mark: String): MarkedText {
    val opening = "<$mark>"
    val closing = "</$mark>"
    val start = text.indexOf(opening)
    val end = text.lastIndexOf(closing)
    if (start < 0 || end < start) return MarkedText(text, "", "")
    return MarkedText(text.take(start), text.substring(start + opening.length, end), text.substring(end + closing.length))
}

/**
 * The acceptance as the record keeps it: the line and the button's words, with no work named
 * (GDPR art. 9: which works a person opens can reveal political opinions).
 */
fun shownAcceptance(acceptanceLine: String, confirmWords: String): String {
    val line = splitMarked(acceptanceLine, "terms")
    return "${line.before}${line.inside}${line.after}\n$confirmWords"
}

/**
 * The staff-written line on what the document argues for, in the app's language, else English.
 */
fun viewLine(historical: HistoricalDocumentAnswer, language: String): String =
    historical.views?.let { it[language] ?: it["en"] }.orEmpty()

/** The box. The system's back leaves the page; a tap beside it does nothing. */
@Composable
fun StoryGate(work: GateWork, step: GateStep, actions: GateActions) {
    Dialog(onDismissRequest = actions.goBack, properties = DialogProperties(dismissOnClickOutside = false)) {
        GateBox(work, step, actions)
    }
}

/** The box's content; it scrolls when large text makes it taller than the phone. */
@Composable
fun GateBox(work: GateWork, step: GateStep, actions: GateActions) {
    val title = stringResource(
        when {
            work.historical != null -> Res.string.historicalDocument__historicalGate__title
            work.asksAgeOnly -> Res.string.adultGate__adultGate__title
            else -> Res.string.matureGate__matureGate__title
        },
    )
    Column(
        Modifier
            .semantics { paneTitle = title }
            .widthIn(max = GhemotocSize.widestText)
            .fillMaxWidth()
            .background(GhemotocTokens.colors.paper, RoundedCornerShape(GhemotocRadii.dialog))
            .verticalScroll(rememberScrollState())
            .padding(GhemotocSpace.dialogInside),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large),
    ) {
        Icon(GhemotocIcons.Shield, null, Modifier.size(GhemotocSize.iconHero), tint = GhemotocTokens.colors.heading)
        Text(
            title,
            modifier = Modifier.semantics { heading() },
            style = GhemotocText.titleMessage,
            color = GhemotocTokens.colors.heading,
            textAlign = TextAlign.Center,
        )
        when {
            work.historical != null -> HistoricalWords(work, work.historical)
            work.asksAgeOnly -> GateText(AnnotatedString(stringResource(Res.string.appStates__ageQuestion, work.author)))
            else -> MatureWords(work)
        }
        GateButtons(work, step, actions)
    }
}

/** "The Salt Mine Choir by @inkwolf.", the writer's note and "adults only". */
@Composable
private fun MatureWords(work: GateWork) {
    val sentence = stringResource(Res.string.matureGate__matureGate__work, work.title, work.author)
    val rest = listOf(work.contentNote.trim(), stringResource(Res.string.matureGate__matureGate__adultsOnly), lawLine(work))
    GateText(withBoldWork(sentence, rest.filter { it.isNotEmpty() }.joinToString(" ")))
}

/** The work with its year, what it argues for, why it is published, and the acceptance line. */
@Composable
private fun HistoricalWords(work: GateWork, historical: HistoricalDocumentAnswer) {
    val year = historical.year
    val sentence = if (year == null) {
        stringResource(Res.string.historicalDocument__historicalGate__workNoYear, work.title, work.author)
    } else {
        stringResource(Res.string.historicalDocument__historicalGate__work, work.title, work.author, year)
    }
    val why = stringResource(Res.string.historicalDocument__historicalGate__why)
    val rest = listOf(viewLine(historical, interfaceLanguage()), why).filter { it.isNotEmpty() }
    GateText(withBoldWork(sentence, rest.joinToString(" ")))
    if (work.question == GateQuestion.ANSWER) AcceptanceLine() else GateText(AnnotatedString(lawLine(work)))
}

/** Why the law stands in the way, or blank when it doesn't. */
@Composable
private fun lawLine(work: GateWork): String {
    val asks = stringResource(Res.string.matureGate__matureGate__lawAsks)
    val logIn = stringResource(Res.string.matureGate__matureGate__logInFirst)
    return when (work.question) {
        GateQuestion.ANSWER -> ""
        GateQuestion.AGE_CHECK -> asks
        GateQuestion.LOG_IN -> "$asks $logIn"
    }
}

/** The waiver, with its link to the Terms on the website. */
@Composable
private fun AcceptanceLine() {
    val line = splitMarked(stringResource(Res.string.historicalDocument__historicalGate__acceptance), "terms")
    val linkLook = TextLinkStyles(SpanStyle(GhemotocTokens.colors.link, textDecoration = TextDecoration.Underline))
    GateText(
        buildAnnotatedString {
            append(line.before)
            withLink(LinkAnnotation.Url(TERMS_ADDRESS, linkLook)) { append(line.inside) }
            append(line.after)
        },
    )
}

/** The sentence with the work's title in bold, then the rest. */
private fun withBoldWork(sentence: String, rest: String): AnnotatedString = buildAnnotatedString {
    val parts = splitMarked(sentence, "work")
    append(parts.before)
    withStyle(SpanStyle(fontWeight = FontWeight.SemiBold)) { append(parts.inside) }
    append(parts.after)
    if (rest.isNotEmpty()) append(" $rest")
}

/** A paragraph of the box. */
@Composable
private fun GateText(text: AnnotatedString) {
    Text(
        text,
        style = GhemotocText.body,
        color = GhemotocTokens.colors.body,
        textAlign = TextAlign.Center,
    )
}

/** The answer, Go back, what went wrong and how long the answer lasts. */
@Composable
private fun GateButtons(work: GateWork, step: GateStep, actions: GateActions) {
    val asksAnswer = work.question == GateQuestion.ANSWER
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        if (asksAnswer) AcceptButton(work.historical, actions.accept)
        OutlinedButton(
            onClick = actions.goBack,
            modifier = Modifier.fillMaxWidth().heightIn(min = GhemotocSize.button),
            shape = RoundedCornerShape(GhemotocRadii.field),
        ) {
            val no = if (asksAnswer) Res.string.matureGate__matureGate__decline else Res.string.matureGate__matureGate__goBack
            Text(stringResource(no), style = GhemotocText.button)
        }
        if (step == GateStep.Failed) SaveFailed(isHistorical = work.historical != null)
        if (asksAnswer) {
            val lasts = when {
                work.isMember -> Res.string.matureGate__matureGate__askedOnce
                else -> Res.string.matureGate__matureGate__askedEachVisit
            }
            Text(
                stringResource(lasts),
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
                textAlign = TextAlign.Center,
            )
        }
    }
}

/** "I'm 18 or over, open it", or the historical document's acceptance. A second tap does nothing. */
@Composable
private fun AcceptButton(historical: HistoricalDocumentAnswer?, onAccept: (HistoricalAcceptance?) -> Unit) {
    if (historical == null) {
        val words = stringResource(Res.string.matureGate__matureGate__confirm)
        MainButton(words, onClick = { onAccept(null) }, Modifier.fillMaxWidth())
        return
    }
    val words = stringResource(Res.string.historicalDocument__historicalGate__confirm)
    val line = stringResource(Res.string.historicalDocument__historicalGate__acceptance)
    val language = interfaceLanguage()
    MainButton(
        words,
        onClick = { onAccept(HistoricalAcceptance(historical.textVersion, language, shownAcceptance(line, words))) },
        Modifier.fillMaxWidth(),
    )
}

/** The answer wasn't saved; read out as soon as it appears. */
@Composable
private fun SaveFailed(isHistorical: Boolean) {
    val words =
        if (isHistorical) Res.string.historicalDocument__historicalGate__saveFailed else Res.string.matureGate__matureGate__saveFailed
    Text(
        stringResource(words),
        modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        style = GhemotocText.body,
        color = MaterialTheme.colorScheme.error,
        textAlign = TextAlign.Center,
    )
}
