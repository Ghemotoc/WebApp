/*
 * Settings › Privacy (APPS-ME-1; as groups since S1-E16-22; board J03, story S1-E13-01 on the
 * website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: PrivacyViewModel, and OnlineStatusKeeper when that choice changes. The database holds the rules for under 18s; this page only
 * leaves out the choices it would refuse.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.LibraryAudience
import tech.ghemotoc.core.database.ProfileAudience
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.MemberSettingsRepository
import tech.ghemotoc.data.OnlineStatusKeeper
import tech.ghemotoc.data.PrivacySettings
import tech.ghemotoc.data.PrivacySwitch
import tech.ghemotoc.data.isOn
import tech.ghemotoc.data.with
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.decisions.MODERATOR_MAIL_PATH
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__settings__groups__profile
import tech.ghemotoc.ui.resources.appProfile__askParentOnWebsite
import tech.ghemotoc.ui.resources.appProfile__contactDetailsHintUnder18
import tech.ghemotoc.ui.resources.appSettings__askBeforeContact
import tech.ghemotoc.ui.resources.appSettings__neverShown
import tech.ghemotoc.ui.resources.appSettings__onProfile
import tech.ghemotoc.ui.resources.appSettings__peopleWithAccount
import tech.ghemotoc.ui.resources.appSettings__reading
import tech.ghemotoc.ui.resources.appSettings__reportsAndDecisions
import tech.ghemotoc.ui.resources.appSettings__safety
import tech.ghemotoc.ui.resources.appSettings__showOnline
import tech.ghemotoc.ui.resources.appSettings__showOnlineHint
import tech.ghemotoc.ui.resources.appSettings__storiesInSearch
import tech.ghemotoc.ui.resources.appSettings__suggestToOthers
import tech.ghemotoc.ui.resources.appSettings__whoSeesProfile
import tech.ghemotoc.ui.resources.appSettings__writingNow
import tech.ghemotoc.ui.resources.legal__documents__privacy__name
import tech.ghemotoc.ui.resources.mail__list__intro
import tech.ghemotoc.ui.resources.mail__list__title
import tech.ghemotoc.ui.resources.messages__about__audience__people_i_follow
import tech.ghemotoc.ui.resources.privacy__library__everyone
import tech.ghemotoc.ui.resources.privacy__library__legend
import tech.ghemotoc.ui.resources.privacy__library__only_me
import tech.ghemotoc.ui.resources.privacy__readerLevel__hidden
import tech.ghemotoc.ui.resources.privacy__readerLevel__legend
import tech.ghemotoc.ui.resources.privacy__readingSuggestions__label
import tech.ghemotoc.ui.resources.privacy__settings__heading
import tech.ghemotoc.ui.resources.privacy__settings__saveFailed
import tech.ghemotoc.ui.resources.privacy__storiesInSearch__hint
import tech.ghemotoc.ui.resources.privacy__suggest__parentAgreed
import tech.ghemotoc.ui.resources.privacy__suggest__waiting
import tech.ghemotoc.ui.resources.privacy__writingNow__hint

/** What the page's rows can change. */
private class PrivacyActions(
    val pickProfile: (ProfileAudience) -> Unit,
    val pickLibrary: (LibraryAudience) -> Unit,
    val setSwitch: (PrivacySwitch, Boolean) -> Unit,
)

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun PrivacyScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "privacy") { PrivacyViewModel(backend) }.model
    val title = stringResource(Res.string.privacy__settings__heading)
    val actions = remember(model) { privacyActions(model, backend.memberSettings, backend.onlineStatus) }
    SettingsFrame(title, modifier) {
        SavedSettings(model, title, stringResource(Res.string.privacy__settings__saveFailed)) { settings ->
            ProfileGroup(settings, actions)
            ReadingGroup(settings, actions)
            SafetyGroup(settings, actions)
        }
    }
}

/** Each change with the call that saves it. */
private fun privacyActions(
    model: SettingsPageModel<PrivacySettings>,
    repository: MemberSettingsRepository,
    online: OnlineStatusKeeper,
) = PrivacyActions(
    pickProfile = { audience ->
        model.change({ it.copy(profileAudience = audience) }, { repository.setProfileAudience(audience) })
    },
    pickLibrary = { audience ->
        model.change({ it.copy(libraryAudience = audience) }, { repository.setLibraryAudience(audience) })
    },
    setSwitch = { switch, isOn ->
        model.change({ it.with(switch, isOn) }, {
            repository.setSwitch(switch, isOn).also { answer ->
                // The app starts or stops saying it at once, not at the next start.
                if (switch == PrivacySwitch.OnlineStatus && answer is DataResult.Success) online.choiceSaved(isOn)
            }
        })
    },
)

/** What others see of the member. */
@Composable
private fun ProfileGroup(settings: PrivacySettings, actions: PrivacyActions) {
    val audiences = ProfileAudience.entries.map { PickChoice(it, stringResource(profileAudienceName(it))) }
    SettingsGroup(
        stringResource(Res.string.account__settings__groups__profile),
        hint = stringResource(Res.string.appSettings__neverShown),
    ) {
        row {
            PickRow(stringResource(Res.string.appSettings__whoSeesProfile), audiences, settings.profileAudience, actions.pickProfile)
        }
        profileSwitchesFor(settings).forEach { switch -> row { PrivacySwitchRow(switch, settings, actions) } }
        row { ReadingLevelRow(settings, actions) }
    }
}

/** Whether the reading level shows on the profile. */
@Composable
private fun ReadingLevelRow(settings: PrivacySettings, actions: PrivacyActions) {
    val choices = listOf(
        PickChoice(false, stringResource(Res.string.privacy__readerLevel__hidden)),
        PickChoice(true, stringResource(Res.string.appSettings__onProfile)),
    )
    PickRow(stringResource(Res.string.privacy__readerLevel__legend), choices, settings.showsReaderLevel) { isShown ->
        actions.setSwitch(PrivacySwitch.ReaderLevel, isShown)
    }
}

/** What reading shows and what it is used for. */
@Composable
private fun ReadingGroup(settings: PrivacySettings, actions: PrivacyActions) {
    // Everyone is offered from 18: the database refuses it to anyone younger.
    val audiences = LibraryAudience.entries
        .filter { it != LibraryAudience.EVERYONE || !settings.isUnder18 }
        .map { PickChoice(it, stringResource(libraryAudienceName(it))) }
    SettingsGroup(stringResource(Res.string.appSettings__reading)) {
        row {
            PickRow(stringResource(Res.string.privacy__library__legend), audiences, settings.libraryAudience, actions.pickLibrary)
        }
        row { PrivacySwitchRow(PrivacySwitch.SuggestionsFromReading, settings, actions) }
    }
}

/** What keeps the member safe, and the ways to what moderators decided. */
@Composable
private fun SafetyGroup(settings: PrivacySettings, actions: PrivacyActions) {
    var isMailOpen by remember { mutableStateOf(false) }
    val navigator = LocalAppNavigator.current
    SettingsGroup(stringResource(Res.string.appSettings__safety)) {
        row { ContactDetailsRow(settings, actions) }
        row { BlockedAccountsRow() }
        row {
            SettingRow(
                stringResource(Res.string.appSettings__reportsAndDecisions),
                onOpen = { navigator.open(AppRoute.SettingsPart(SettingsPage.ReportsAndDecisions)) },
            )
        }
        row { SettingRow(stringResource(Res.string.mail__list__title), onOpen = { isMailOpen = true }) }
        row {
            SettingRow(
                stringResource(Res.string.legal__documents__privacy__name),
                onOpen = { navigator.open(AppRoute.LegalDocument("privacy")) },
            )
        }
    }
    // The apps have no page for letters to the moderators.
    if (isMailOpen) {
        WebsiteWindow(
            stringResource(Res.string.mail__list__title),
            stringResource(Res.string.mail__list__intro),
            MODERATOR_MAIL_PATH,
            onClose = { isMailOpen = false },
        )
    }
}

/** The check for contact details: a switch from 18, and always on under 18 (story S1-E13-01). */
@Composable
private fun ContactDetailsRow(settings: PrivacySettings, actions: PrivacyActions) {
    if (settings.isUnder18) {
        SettingRow(
            stringResource(Res.string.appSettings__askBeforeContact),
            onOpen = null,
            line = stringResource(Res.string.appProfile__contactDetailsHintUnder18),
        )
    } else {
        PrivacySwitchRow(PrivacySwitch.ContactDetailsCheck, settings, actions)
    }
}

/** One switch. */
@Composable
private fun PrivacySwitchRow(switch: PrivacySwitch, settings: PrivacySettings, actions: PrivacyActions) {
    SwitchRow(
        stringResource(switchName(switch)),
        switchHint(switch, settings),
        settings.isOn(switch),
        onChange = { isOn -> actions.setSwitch(switch, isOn) },
    )
}

/**
 * The switches about the profile. Writing right now is for adults, and search engines are asked
 * about from 16.
 */
fun profileSwitchesFor(settings: PrivacySettings): List<PrivacySwitch> = buildList {
    add(PrivacySwitch.OnlineStatus)
    add(PrivacySwitch.SuggestMe)
    if (!settings.isUnder18) add(PrivacySwitch.WritingNow)
    if (settings.canShowStoriesInSearch) add(PrivacySwitch.StoriesInSearch)
}

private fun switchName(switch: PrivacySwitch): StringResource = when (switch) {
    PrivacySwitch.OnlineStatus -> Res.string.appSettings__showOnline
    PrivacySwitch.SuggestMe -> Res.string.appSettings__suggestToOthers
    PrivacySwitch.SuggestionsFromReading -> Res.string.privacy__readingSuggestions__label
    PrivacySwitch.ReaderLevel -> Res.string.privacy__readerLevel__legend
    PrivacySwitch.WritingNow -> Res.string.appSettings__writingNow
    PrivacySwitch.StoriesInSearch -> Res.string.appSettings__storiesInSearch
    PrivacySwitch.ContactDetailsCheck -> Res.string.appSettings__askBeforeContact
}

/** What a switch means, where its name doesn't say it; and the parent's answer under 16. */
@Composable
private fun switchHint(switch: PrivacySwitch, settings: PrivacySettings): String? = when (switch) {
    PrivacySwitch.OnlineStatus -> stringResource(Res.string.appSettings__showOnlineHint)
    PrivacySwitch.SuggestMe -> parentLine(settings)
    PrivacySwitch.WritingNow -> stringResource(Res.string.privacy__writingNow__hint)
    PrivacySwitch.StoriesInSearch -> stringResource(Res.string.privacy__storiesInSearch__hint)
    else -> null
}

/** Where the parent's yes to suggestions stands; nothing when the member needs no parent. */
@Composable
private fun parentLine(settings: PrivacySettings): String? = when (settings.parentSpotlight) {
    "not_needed" -> null
    "agreed" -> stringResource(Res.string.privacy__suggest__parentAgreed)
    "asked" -> stringResource(Res.string.privacy__suggest__waiting)
    else -> stringResource(Res.string.appProfile__askParentOnWebsite, GhemotocBrand.siteDomain)
}

private fun profileAudienceName(audience: ProfileAudience): StringResource = when (audience) {
    ProfileAudience.EVERYONE -> Res.string.privacy__library__everyone
    ProfileAudience.MEMBERS -> Res.string.appSettings__peopleWithAccount
    ProfileAudience.PEOPLE_I_FOLLOW -> Res.string.messages__about__audience__people_i_follow
}

private fun libraryAudienceName(audience: LibraryAudience): StringResource = when (audience) {
    LibraryAudience.ONLY_ME -> Res.string.privacy__library__only_me
    LibraryAudience.PEOPLE_I_FOLLOW -> Res.string.messages__about__audience__people_i_follow
    LibraryAudience.EVERYONE -> Res.string.privacy__library__everyone
}
