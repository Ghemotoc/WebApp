/*
 * What a closing account sees until it is deleted for good or kept (APPS-ME-2; board J18), and
 * the moment an unused account opens again.
 * Who calls it: AccountClosingGate.
 * What it calls next: AccountDeletionKeeper to keep the account, signing out, and the website for
 * a copy of the data (GDPR art. 15 and 20: the right to it lasts until the deletion).
 */
package tech.ghemotoc.ui.account

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import kotlin.time.Instant
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.accountDeletion__closing__heading
import tech.ghemotoc.ui.resources.accountDeletion__closing__keep
import tech.ghemotoc.ui.resources.accountDeletion__closing__keepFailed
import tech.ghemotoc.ui.resources.accountDeletion__closing__keeping
import tech.ghemotoc.ui.resources.accountDeletion__closing__logOut
import tech.ghemotoc.ui.resources.accountDeletion__closing__stateText
import tech.ghemotoc.ui.resources.accountDeletion__closing__stateTitle
import tech.ghemotoc.ui.resources.common__nav__logOutFailed
import tech.ghemotoc.ui.settings.DownloadDataLink
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param deleteAfter when the account is deleted for good. */
@Composable
internal fun ClosingAccountPage(deleteAfter: Instant, modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val scope = rememberCoroutineScope()
    val actions = remember(backend, scope) { ClosingActions(backend, scope) }
    SettingsFrame(stringResource(Res.string.accountDeletion__closing__heading), modifier, hasBack = false) {
        ClosingState(deleteAfter)
        actions.problem?.let { ProblemLine(stringResource(it)) }
        ButtonGroup {
            MainButton(
                stringResource(Res.string.accountDeletion__closing__keep),
                actions::keep,
                isResting = actions.isBusy,
            )
            QuietButton(
                stringResource(Res.string.accountDeletion__closing__logOut),
                actions::logOut,
                isResting = actions.isBusy,
            )
        }
        DownloadDataLink()
    }
}

/** The two ways on, one at a time, and what to say when one didn't work. */
private class ClosingActions(private val backend: GhemotocBackend, private val scope: CoroutineScope) {
    var isBusy by mutableStateOf(false)
        private set
    var problem by mutableStateOf<StringResource?>(null)
        private set

    /** Opens the account again; the gate then shows the screen that was there. */
    fun keep() = run(Res.string.accountDeletion__closing__keepFailed) { backend.accountDeletion.keep() }

    /** Signs out; the account stays closed. */
    fun logOut() = run(Res.string.common__nav__logOutFailed) { backend.session.signOut() }

    private fun run(failed: StringResource, action: suspend () -> DataResult<Unit>) {
        isBusy = true
        problem = null
        scope.launch {
            if (action() is DataResult.Failure) problem = failed
            isBusy = false
        }
    }
}

/** The date, and what it means until then. */
@Composable
private fun ClosingState(deleteAfter: Instant) {
    Column(
        Modifier
            .fillMaxWidth()
            .background(GhemotocTokens.colors.surfaceBox, RoundedCornerShape(GhemotocRadii.card))
            .padding(GhemotocSpace.cardInside),
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        Text(
            stringResource(Res.string.accountDeletion__closing__stateTitle, longDate(deleteAfter)),
            style = GhemotocText.label,
            color = GhemotocTokens.colors.heading,
        )
        PageText(stringResource(Res.string.accountDeletion__closing__stateText))
    }
}

/**
 * An account nobody used for 5 years, while it opens again.
 * @param hasFailed true when it couldn't be opened; the button then tries again.
 */
@Composable
internal fun ReopeningPage(hasFailed: Boolean, onTryAgain: () -> Unit, modifier: Modifier) {
    SettingsFrame(stringResource(Res.string.accountDeletion__closing__heading), modifier, hasBack = false) {
        if (hasFailed) ReopeningFailed(onTryAgain) else ReopeningLine()
    }
}

/** "Opening the account again…", read out as it appears. */
@Composable
private fun ReopeningLine() {
    Text(
        stringResource(Res.string.accountDeletion__closing__keeping),
        Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        style = GhemotocText.body,
        color = GhemotocTokens.colors.body,
    )
}

/** It didn't work: say so, and try again. */
@Composable
private fun ColumnScope.ReopeningFailed(onTryAgain: () -> Unit) {
    ProblemLine(stringResource(Res.string.accountDeletion__closing__keepFailed))
    ButtonGroup { MainButton(stringResource(Res.string.accountDeletion__closing__keep), onTryAgain) }
}
