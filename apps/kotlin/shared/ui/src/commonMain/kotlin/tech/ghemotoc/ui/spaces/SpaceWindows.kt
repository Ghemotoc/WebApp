/*
 * What can stand over a space: a new thread, its rules and people, "Leave?" and a report
 * (S1-E16-24; boards F08e, F08f and F09).
 * Who calls it: SpaceScreen.
 * What it calls next: SpaceLoader to leave, NewThreadWindow, ReportSheet, a person's page.
 */
package tech.ghemotoc.ui.spaces

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.forums.ForumPerson
import tech.ghemotoc.ui.forums.NewThreadWindow
import tech.ghemotoc.ui.forums.NumberedLines
import tech.ghemotoc.ui.forums.ThreadPlace
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__leaveNote
import tech.ghemotoc.ui.resources.appForums__guidelinesApply
import tech.ghemotoc.ui.resources.appForums__moderator
import tech.ghemotoc.ui.resources.appForums__rulesAndPeople
import tech.ghemotoc.ui.resources.spaces__join__leaveConfirm
import tech.ghemotoc.ui.resources.spaces__join__leaveTextApprove
import tech.ghemotoc.ui.resources.spaces__join__leaveTextOpen
import tech.ghemotoc.ui.resources.spaces__join__leaveTitle
import tech.ghemotoc.ui.resources.spaces__join__stay
import tech.ghemotoc.ui.resources.spaces__rules__none
import tech.ghemotoc.ui.resources.spaces__rules__title
import tech.ghemotoc.ui.resources.spaces__runs__owner
import tech.ghemotoc.ui.resources.spaces__runs__title
import tech.ghemotoc.ui.resources.spaces__space__reportLabel
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The window that is open, if one is. */
@Composable
internal fun SpaceWindows(window: SpaceWindow?, page: SpacePage, acting: SpaceActing, loader: SpaceLoader, onClose: () -> Unit) {
    val space = page.space
    when (window) {
        // The contest's report needs the class, so SpaceScreen opens it.
        null, SpaceWindow.ReportContest -> Unit
        SpaceWindow.NewThread -> NewThreadWindow(ThreadPlace.InSpace(space.forumSlug, space.name, rulesOf(space)), onClose)
        SpaceWindow.RulesAndPeople -> RulesAndPeople(page, onClose)
        SpaceWindow.Leave -> LeaveSpaceWindow(space, acting, loader, onClose)
        SpaceWindow.Members -> MembersWindow(page.space.slug, onClose)
        SpaceWindow.Report -> {
            val label = stringResource(Res.string.spaces__space__reportLabel, space.name)
            ReportSheet(ReportedItem(ReportableType.SPACE, space.id, label), onClose)
        }
    }
}

/** The owner's rules, and who to turn to. */
@Composable
private fun RulesAndPeople(page: SpacePage, onClose: () -> Unit) {
    val rules = rulesOf(page.space)
    WindowPage(stringResource(Res.string.appForums__rulesAndPeople), onClose) {
        SectionTitle(stringResource(Res.string.spaces__rules__title))
        if (rules.isEmpty()) HintLine(stringResource(Res.string.spaces__rules__none)) else NumberedLines(rules)
        HintLine(stringResource(Res.string.appForums__guidelinesApply))
        val owner = page.space.owner
        if (owner != null || page.moderators.isNotEmpty()) {
            SectionTitle(stringResource(Res.string.spaces__runs__title), Modifier.padding(top = GhemotocSpace.medium))
            Column {
                if (owner != null) RunsItRow(owner, stringResource(Res.string.spaces__runs__owner), page.moderators.isEmpty(), onClose)
                page.moderators.forEachIndexed { index, moderator ->
                    RunsItRow(
                        moderator.person,
                        stringResource(Res.string.appForums__moderator),
                        isLast = index == page.moderators.lastIndex,
                        onClose,
                    )
                }
            }
        }
    }
}

/** A person and what they do; a tap opens their page. */
@Composable
private fun RunsItRow(person: ForumPerson, role: String, isLast: Boolean, onClose: () -> Unit) {
    val navigator = LocalAppNavigator.current
    CompositionLocalProvider(LocalHasLineUnder provides !isLast) {
        SettingRow(
            person.shownName,
            {
                onClose()
                navigator.open(AppRoute.Writer(person.handle))
            },
            value = role,
        )
    }
}

/** Asks before leaving, and says what coming back takes. */
@Composable
private fun LeaveSpaceWindow(space: SpaceAnswer, acting: SpaceActing, loader: SpaceLoader, onClose: () -> Unit) {
    val note = when {
        space.isClass -> Res.string.appClasses__leaveNote
        space.asksOwner -> Res.string.spaces__join__leaveTextApprove
        else -> Res.string.spaces__join__leaveTextOpen
    }
    WindowPage(
        stringResource(Res.string.spaces__join__leaveTitle, space.name),
        onClose,
        buttons = {
            MainButton(stringResource(Res.string.spaces__join__leaveConfirm), loader::leave, isResting = acting.isSaving)
            QuietButton(stringResource(Res.string.spaces__join__stay), onClose)
        },
    ) {
        WindowText(stringResource(note))
        acting.problem?.let { ProblemLine(spaceProblemWords(it)) }
    }
}
