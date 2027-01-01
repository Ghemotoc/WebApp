/*
 * The foot of a tablet's open menu (S1-E16-53): the story to continue, the account, Settings and Log out.
 * Who calls it: the iPad's menu (MenuBridge.kt); Android's menu can call it too.
 * What it calls next: ContinueBox, and the actions it is given.
 */
package tech.ghemotoc.ui.menu

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.OwnProfile
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.continuing.ContinueBox
import tech.ghemotoc.ui.home.ContinueReadingAnswer
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.profile.PersonCircle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__groups__profile
import tech.ghemotoc.ui.resources.account__settings__heading
import tech.ghemotoc.ui.resources.common__nav__logIn
import tech.ghemotoc.ui.resources.common__nav__logOut
import tech.ghemotoc.ui.resources.common__nav__logOutFailed
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocRadii
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/**
 * What the foot shows.
 *
 * @property isVisitor nobody is logged in: the foot then has only "Log in" and "Settings".
 * @property account the member's names, or null until they are read.
 * @property isProfileOpen Profile, or the visitor's "Log in" page, is the open page.
 * @property toContinue the story to go on with, or null.
 */
class MenuFootState(
    val isVisitor: Boolean,
    val account: OwnProfile?,
    val isProfileOpen: Boolean,
    val toContinue: ContinueReadingAnswer?,
)

/**
 * The foot. It has no room around it: the menu gives it 12 on every side.
 *
 * @param openProfile opens the member's page, or for a visitor the page with both ways in.
 */
@Composable
fun MenuFoot(
    state: MenuFootState,
    logOut: LogOutAction,
    openProfile: () -> Unit,
    openSettings: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Column(modifier.fillMaxWidth()) {
        if (!state.isVisitor && state.toContinue != null) {
            ContinueBox(state.toContinue, LocalAppNavigator.current, Modifier.padding(bottom = GhemotocSpace.small))
        }
        AccountRow(state, openProfile)
        if (logOut.hasFailed) ProblemLine(stringResource(Res.string.common__nav__logOutFailed), Modifier.padding(horizontal = GhemotocSpace.medium))
        LastRows(state.isVisitor, logOut, openSettings)
    }
}

/** The circle and the name of the member, or "Log in" for a visitor. */
@Composable
private fun AccountRow(state: MenuFootState, onOpen: () -> Unit) {
    val colors = GhemotocTokens.colors
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(GhemotocRadii.nav))
            .background(if (state.isProfileOpen) colors.field else Color.Transparent)
            .selectable(state.isProfileOpen, role = Role.Tab, onClick = onOpen)
            .heightIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.medium),
        Arrangement.spacedBy(GhemotocSpace.medium),
        Alignment.CenterVertically,
    ) {
        val account = state.account
        if (state.isVisitor || account == null) {
            Icon(GhemotocIcons.Profile, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = if (state.isProfileOpen) colors.accent else colors.heading)
        } else {
            PersonCircle(account.shownName, account.handle.orEmpty(), account.initialsColour, GhemotocSize.menuPortrait)
        }
        // Until the name is read, the row says what it opens.
        val words = when {
            state.isVisitor -> stringResource(Res.string.common__nav__logIn)
            account == null -> stringResource(Res.string.account__settings__groups__profile)
            else -> account.shownName
        }
        val style = GhemotocText.menuRow
        Text(words, Modifier.weight(1f), colors.heading, style = if (state.isVisitor && !state.isProfileOpen) style else style.copy(fontWeight = FontWeight.SemiBold))
    }
}

/** "Settings" at the left and "Log out" at the right; under each other where large text needs the width. */
@Composable
private fun LastRows(isVisitor: Boolean, logOut: LogOutAction, openSettings: () -> Unit) {
    val settings = @Composable { SmallRow(GhemotocIcons.Settings, stringResource(Res.string.account__settings__heading), openSettings) }
    val leave = @Composable {
        if (!isVisitor) SmallRow(GhemotocIcons.LogOut, stringResource(Res.string.common__nav__logOut), logOut::logOut, isResting = logOut.isBusy)
    }
    if (hasLargeText()) {
        Column(Modifier.fillMaxWidth()) {
            settings()
            leave()
        }
    } else {
        Row(Modifier.fillMaxWidth(), Arrangement.SpaceBetween) {
            settings()
            leave()
        }
    }
}

/** One small button: an icon and a word. */
@Composable
private fun SmallRow(icon: ImageVector, words: String, onClick: () -> Unit, isResting: Boolean = false) {
    val ink = GhemotocTokens.colors.meta
    Row(
        Modifier
            .clip(RoundedCornerShape(GhemotocRadii.nav))
            .clickable(enabled = !isResting, role = Role.Button, onClick = onClick)
            .heightIn(min = GhemotocSize.touch)
            .padding(horizontal = GhemotocSpace.medium),
        Arrangement.spacedBy(GhemotocSpace.labelToField),
        Alignment.CenterVertically,
    ) {
        Icon(icon, contentDescription = null, Modifier.size(GhemotocSize.iconSmall), tint = ink)
        Text(words, style = GhemotocText.meta, color = ink)
    }
}
