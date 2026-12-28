/*
 * What still stands between a member and writing: new terms and a missing date of birth
 * (S1-E16-37), an age check or a parent's yes (S1-E16-21; board X05).
 * Who calls it: HomeRepository asks noticeOnHome(); HomeList draws HomeNoticeCard first of all.
 * What it calls next: TermsCard, the routes FinishAccount, AgeCheck and AskParent, and ParentConsentFlow to send the email again.
 */
package tech.ghemotoc.ui.home

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AccountGaps
import tech.ghemotoc.data.AgeCheck
import tech.ghemotoc.data.ConsentStatus
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.LegalUpdate
import tech.ghemotoc.data.ParentConsent
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.parentconsent.ParentConsentViewModel
import tech.ghemotoc.ui.parentconsent.deadlineWords
import tech.ghemotoc.ui.parentconsent.failureWords
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__ageCheck__notice__action
import tech.ghemotoc.ui.resources.account__ageCheck__notice__body
import tech.ghemotoc.ui.resources.account__finishAccountNotice__action
import tech.ghemotoc.ui.resources.account__finishAccountNotice__body
import tech.ghemotoc.ui.resources.account__onboarding__notice__action
import tech.ghemotoc.ui.resources.account__parentConsent__notice__action
import tech.ghemotoc.ui.resources.account__parentConsent__notice__body
import tech.ghemotoc.ui.resources.account__parentConsent__notice__graceBody
import tech.ghemotoc.ui.resources.account__parentConsent__withdrawnHeading
import tech.ghemotoc.ui.resources.appSignIn__firstChoices__noticeBody
import tech.ghemotoc.ui.resources.parentConsent__opensAfter
import tech.ghemotoc.ui.resources.parentConsent__sendAgain
import tech.ghemotoc.ui.resources.parentConsent__sentAgain
import tech.ghemotoc.ui.resources.parentConsent__sentHeading
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.terms.TermsCard
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** What the box at the top of Home says. */
sealed interface HomeNotice {
    /** The terms changed and wait for a yes. @property updates what changed. */
    data class NewTerms(val updates: List<LegalUpdate>) : HomeNotice

    /** The date of birth is missing or the email isn't confirmed. */
    data object FinishAccount : HomeNotice

    /** The first choices weren't made yet; every one can be skipped. */
    data object FirstChoices : HomeNotice

    /** The law of the country asks for an age check. */
    data object AgeCheck : HomeNotice

    /** A parent has to agree. @property consent whether one was asked, and until when. */
    data class Parent(val consent: ParentConsent) : HomeNotice
}

/** The one step that is due, in the database's order; null when there is none or it couldn't be read. */
fun homeNoticeFrom(
    gaps: DataResult<AccountGaps>,
    ageCheck: DataResult<AgeCheck>,
    consent: DataResult<ParentConsent>,
): HomeNotice? {
    if ((gaps as? DataResult.Success)?.value?.isOpen == true) return HomeNotice.FinishAccount
    if ((ageCheck as? DataResult.Success)?.value?.needsCheck == true) return HomeNotice.AgeCheck
    val request = (consent as? DataResult.Success)?.value ?: return null
    return if (request.needsConsent) HomeNotice.Parent(request) else null
}

/** The first choices, offered only when no step before writing is due, so there is one box at a time. */
private suspend fun GhemotocBackend.firstChoicesNotice(): HomeNotice? {
    val mine = (firstChoices.mine() as? DataResult.Success)?.value ?: return null
    // Without a username the Write tab asks for one first.
    return if (mine.isDue && mine.hasHandle) HomeNotice.FirstChoices else null
}

/** Asks the questions side by side. New terms come alone and first: they wait for everyone, and one box is enough. */
internal suspend fun GhemotocBackend.noticeOnHome(): HomeNotice? = coroutineScope {
    val updates = async { (legalUpdates.waiting() as? DataResult.Success)?.value.orEmpty() }
    val gaps = async { finishAccount.read() }
    val check = async { ageCheck.read() }
    val consent = async { parentConsent.read() }
    val terms = updates.await().takeIf { it.isNotEmpty() }?.let { HomeNotice.NewTerms(it) }
    val step = homeNoticeFrom(gaps.await(), check.await(), consent.await())
    terms ?: step ?: firstChoicesNotice()
}

/** The card. @param onOpen opens the step's own page. @param onAccepted the new terms have a yes. */
@Composable
internal fun HomeNoticeCard(notice: HomeNotice, onOpen: (AppRoute) -> Unit, onAccepted: () -> Unit) = when (notice) {
    is HomeNotice.NewTerms -> TermsCard(notice.updates, onAccepted)
    HomeNotice.FirstChoices -> NoticeCard(
        lines = listOf(stringResource(Res.string.appSignIn__firstChoices__noticeBody)),
        action = stringResource(Res.string.account__onboarding__notice__action),
        onAction = { onOpen(AppRoute.FirstChoices) },
    )
    HomeNotice.FinishAccount -> NoticeCard(
        lines = listOf(stringResource(Res.string.account__finishAccountNotice__body)),
        action = stringResource(Res.string.account__finishAccountNotice__action),
        onAction = { onOpen(AppRoute.FinishAccount) },
    )
    HomeNotice.AgeCheck -> NoticeCard(
        lines = listOf(stringResource(Res.string.account__ageCheck__notice__body)),
        action = stringResource(Res.string.account__ageCheck__notice__action),
        onAction = { onOpen(AppRoute.AgeCheck) },
    )
    is HomeNotice.Parent -> when (notice.consent.status) {
        ConsentStatus.Waiting -> ParentAskedCard(notice.consent)
        else -> NoticeCard(
            lines = listOfNotNull(reasonToAsk(notice.consent), deadlineWords(notice.consent)),
            action = stringResource(Res.string.account__parentConsent__notice__action),
            onAction = { onOpen(AppRoute.AskParent) },
        )
    }
}

/** The email is on its way; its button sends it once more, from here (board X05). */
@Composable
private fun ParentAskedCard(consent: ParentConsent) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val flow = viewModel(key = "ask-parent-again") { ParentConsentViewModel(backend, language) }.flow
    val state by flow.state.collectAsStateWithLifecycle()
    val sent = "${stringResource(Res.string.parentConsent__sentHeading)}. ${stringResource(Res.string.parentConsent__opensAfter)}"
    val outcome = if (state.wasSentAgain) stringResource(Res.string.parentConsent__sentAgain) else failureWords(state.failure)
    NoticeCard(
        lines = listOfNotNull(sent, deadlineWords(consent)),
        action = stringResource(Res.string.parentConsent__sendAgain),
        onAction = { flow.sendAgain(consent) },
        isResting = state.isBusy,
        outcome = outcome,
    )
}

/** Why a parent has to be asked now. */
@Composable
private fun reasonToAsk(consent: ParentConsent): String {
    val graceEnd = consent.graceUntil?.let { Instant.parseOrNull(it) }
    return when {
        consent.status == ConsentStatus.Withdrawn -> stringResource(Res.string.account__parentConsent__withdrawnHeading) + "."
        graceEnd != null -> stringResource(Res.string.account__parentConsent__notice__graceBody, longDate(graceEnd))
        else -> stringResource(Res.string.account__parentConsent__notice__body)
    }
}

/** Yellow, its words in the middle and one quiet button. @param outcome what the button did, read out at once. */
@Composable
private fun NoticeCard(
    lines: List<String>,
    action: String,
    onAction: () -> Unit,
    isResting: Boolean = false,
    outcome: String? = null,
) {
    val colors = GhemotocTokens.colors
    ContentCard(color = colors.cardYellow, gap = GhemotocSpace.small) {
        lines.forEach { line ->
            Text(line, Modifier.fillMaxWidth(), style = GhemotocText.body.centered(), color = colors.onCard)
        }
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
            QuietButton(action, onAction, isResting = isResting, isSmall = true)
        }
        if (outcome != null) {
            Text(
                outcome,
                Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
                style = GhemotocText.meta.centered(),
                color = colors.onCard,
            )
        }
    }
}
