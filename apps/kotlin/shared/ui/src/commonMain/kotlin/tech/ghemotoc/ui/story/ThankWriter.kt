/*
 * "Thank the writer": fixed words that tell a writer a reader finished the story (S1-E16-107; the
 * website's FinishedThanksButton, IDEAS-1c).
 * Who calls it: the story page and the end of the last chapter.
 * What it calls next: send_finished_thanks(). The database allows it only for a member whose shelf
 * says Finished, never for the writer, and once per story.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.text.style.TextAlign
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__thanks__button
import tech.ghemotoc.ui.resources.library__thanks__hint
import tech.ghemotoc.ui.resources.library__thanks__sent
import kotlinx.serialization.Serializable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.SendFinishedThanksRpc
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.call
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What came of pressing the button. */
enum class ThanksOutcome {
    /** It went, now or earlier. */
    SENT,

    /** This account can't take part yet. */
    NOT_ACTIVE,

    /** It didn't go: no connection, or a refusal the reader can only try again. */
    FAILED,
}

@Serializable
private data class ThanksAnswer(val outcome: String)

/** Sends the thank-you for [storySlug]. */
suspend fun DatabaseCalls.sendThanks(storySlug: String): ThanksOutcome {
    val answer = call(
        SendFinishedThanksRpc.NAME,
        SendFinishedThanksRpc.Args(storySlug),
        SendFinishedThanksRpc.Args.serializer(),
        SendFinishedThanksRpc.result,
    )
    if (answer !is DataResult.Success) return ThanksOutcome.FAILED
    return when (DataJson.decodeFromJsonElement(ThanksAnswer.serializer(), answer.value).outcome) {
        "ok", "already_sent" -> ThanksOutcome.SENT
        "not_active" -> ThanksOutcome.NOT_ACTIVE
        else -> ThanksOutcome.FAILED
    }
}

/** The button with what it tells the writer under it, or "Sent" once it went. */
@Composable
internal fun ThankWriter(isSent: Boolean, onThank: () -> Unit) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny),
    ) {
        if (isSent) {
            QuietButton(stringResource(Res.string.library__thanks__sent), onClick = {}, isResting = true)
        } else {
            QuietButton(stringResource(Res.string.library__thanks__button), onClick = onThank)
            Text(
                stringResource(Res.string.library__thanks__hint),
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
                textAlign = TextAlign.Center,
            )
        }
    }
}
