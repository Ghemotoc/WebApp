/*
 * Settings › Privacy (APPS-ME-1; board J03, story S1-E13-01 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: PrivacyViewModel. The database holds the rules for under 18s; this page only
 * leaves out the choices it would refuse.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.core.database.LibraryAudience
import tech.ghemotoc.core.database.ProfileAudience
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.PrivacySettings
import tech.ghemotoc.data.PrivacySwitch
import tech.ghemotoc.data.isOn
import tech.ghemotoc.data.with
import tech.ghemotoc.ui.components.ChoiceGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__askParentOnWebsite
import tech.ghemotoc.ui.resources.appProfile__contactDetailsHint
import tech.ghemotoc.ui.resources.appProfile__contactDetailsHintUnder18
import tech.ghemotoc.ui.resources.privacy__library__everyone
import tech.ghemotoc.ui.resources.privacy__library__hint
import tech.ghemotoc.ui.resources.privacy__library__legend
import tech.ghemotoc.ui.resources.privacy__library__only_me
import tech.ghemotoc.ui.resources.privacy__library__people_i_follow
import tech.ghemotoc.ui.resources.privacy__library__publicFrom18
import tech.ghemotoc.ui.resources.privacy__online__hint
import tech.ghemotoc.ui.resources.privacy__online__label
import tech.ghemotoc.ui.resources.privacy__personalDetails__label
import tech.ghemotoc.ui.resources.privacy__profile__everyone
import tech.ghemotoc.ui.resources.privacy__profile__hint
import tech.ghemotoc.ui.resources.privacy__profile__legend
import tech.ghemotoc.ui.resources.privacy__profile__members
import tech.ghemotoc.ui.resources.privacy__profile__people_i_follow
import tech.ghemotoc.ui.resources.privacy__readerLevel__hidden
import tech.ghemotoc.ui.resources.privacy__readerLevel__hint
import tech.ghemotoc.ui.resources.privacy__readerLevel__legend
import tech.ghemotoc.ui.resources.privacy__readerLevel__shown
import tech.ghemotoc.ui.resources.privacy__readingSuggestions__hint
import tech.ghemotoc.ui.resources.privacy__readingSuggestions__label
import tech.ghemotoc.ui.resources.privacy__settings__heading
import tech.ghemotoc.ui.resources.privacy__settings__intro
import tech.ghemotoc.ui.resources.privacy__settings__saveFailed
import tech.ghemotoc.ui.resources.privacy__settings__under18
import tech.ghemotoc.ui.resources.privacy__storiesInSearch__hint
import tech.ghemotoc.ui.resources.privacy__storiesInSearch__label
import tech.ghemotoc.ui.resources.privacy__suggest__hint
import tech.ghemotoc.ui.resources.privacy__suggest__label
import tech.ghemotoc.ui.resources.privacy__suggest__parentAgreed
import tech.ghemotoc.ui.resources.privacy__suggest__waiting
import tech.ghemotoc.ui.resources.privacy__writingNow__hint
import tech.ghemotoc.ui.resources.privacy__writingNow__label
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.theme.GhemotocSpace

/** Sends one change: how the settings look with it, and the call that saves it. */
private typealias PrivacyChange = (PrivacySettings.() -> PrivacySettings, suspend () -> DataResult<Unit>) -> Unit

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun PrivacyScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val repository = backend.memberSettings
    val model = viewModel(key = "privacy") { PrivacyViewModel(backend) }.model
    val title = stringResource(Res.string.privacy__settings__heading)
    val change: PrivacyChange = { apply, save -> model.change({ it.apply() }, save) }
    val onSwitch: (PrivacySwitch, Boolean) -> Unit = { switch, isOn ->
        change({ with(switch, isOn) }, { repository.setSwitch(switch, isOn) })
    }
    SettingsFrame(title, modifier) {
        PageText(stringResource(Res.string.privacy__settings__intro))
        SavedSettings(model, title, stringResource(Res.string.privacy__settings__saveFailed)) { settings ->
            if (settings.isUnder18) PageText(stringResource(Res.string.privacy__settings__under18))
            ProfileAudienceChoice(settings) { audience ->
                change({ copy(profileAudience = audience) }, { repository.setProfileAudience(audience) })
            }
            LibraryAudienceChoice(settings) { audience ->
                change({ copy(libraryAudience = audience) }, { repository.setLibraryAudience(audience) })
            }
            ReadingLevelChoice(settings) { isShown -> onSwitch(PrivacySwitch.ReaderLevel, isShown) }
            Switches(settings, onSwitch)
        }
    }
}

/** Who can see the profile. */
@Composable
private fun ProfileAudienceChoice(settings: PrivacySettings, onPick: (ProfileAudience) -> Unit) {
    ChoiceGroup(
        stringResource(Res.string.privacy__profile__legend),
        ProfileAudience.entries,
        settings.profileAudience,
        { stringResource(profileAudienceName(it)) },
        onPick,
        stringResource(Res.string.privacy__profile__hint),
    )
}

/** Who can see the library; Everyone is offered from 18. */
@Composable
private fun LibraryAudienceChoice(settings: PrivacySettings, onPick: (LibraryAudience) -> Unit) {
    val choices = LibraryAudience.entries.filter { it != LibraryAudience.EVERYONE || !settings.isUnder18 }
    val hint = stringResource(Res.string.privacy__library__hint)
    val from18 = stringResource(Res.string.privacy__library__publicFrom18)
    ChoiceGroup(
        stringResource(Res.string.privacy__library__legend),
        choices,
        settings.libraryAudience,
        { stringResource(libraryAudienceName(it)) },
        onPick,
        if (settings.isUnder18) "$hint $from18" else hint,
    )
}

/** Whether the reading level shows on the profile. */
@Composable
private fun ReadingLevelChoice(settings: PrivacySettings, onPick: (Boolean) -> Unit) {
    ChoiceGroup(
        stringResource(Res.string.privacy__readerLevel__legend),
        listOf(false, true),
        settings.showsReaderLevel,
        { isShown ->
            stringResource(
                if (isShown) Res.string.privacy__readerLevel__shown else Res.string.privacy__readerLevel__hidden,
            )
        },
        onPick,
        stringResource(Res.string.privacy__readerLevel__hint),
    )
}

/** The switches this member can use. */
@Composable
private fun Switches(settings: PrivacySettings, onSwitch: (PrivacySwitch, Boolean) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        switchesFor(settings).forEach { switch ->
            SwitchRow(
                stringResource(switchName(switch)),
                switchHint(switch, settings),
                settings.isOn(switch),
                onChange = { isOn -> onSwitch(switch, isOn) },
                // Under 18 the check for contact details is always on (story S1-E13-01).
                isLocked = switch == PrivacySwitch.ContactDetailsCheck && settings.isUnder18,
            )
        }
    }
}

/**
 * The switches to draw, in the website's order. The reading level has its own choice above;
 * Writing right now is for adults, and search engines are asked about from 16.
 */
fun switchesFor(settings: PrivacySettings): List<PrivacySwitch> = buildList {
    add(PrivacySwitch.OnlineStatus)
    add(PrivacySwitch.SuggestMe)
    add(PrivacySwitch.SuggestionsFromReading)
    if (!settings.isUnder18) add(PrivacySwitch.WritingNow)
    if (settings.canShowStoriesInSearch) add(PrivacySwitch.StoriesInSearch)
    add(PrivacySwitch.ContactDetailsCheck)
}

private fun switchName(switch: PrivacySwitch): StringResource = when (switch) {
    PrivacySwitch.OnlineStatus -> Res.string.privacy__online__label
    PrivacySwitch.SuggestMe -> Res.string.privacy__suggest__label
    PrivacySwitch.SuggestionsFromReading -> Res.string.privacy__readingSuggestions__label
    PrivacySwitch.ReaderLevel -> Res.string.privacy__readerLevel__legend
    PrivacySwitch.WritingNow -> Res.string.privacy__writingNow__label
    PrivacySwitch.StoriesInSearch -> Res.string.privacy__storiesInSearch__label
    PrivacySwitch.ContactDetailsCheck -> Res.string.privacy__personalDetails__label
}

/** What a switch means, with the parent's answer under 16. */
@Composable
private fun switchHint(switch: PrivacySwitch, settings: PrivacySettings): String = when (switch) {
    PrivacySwitch.OnlineStatus -> stringResource(Res.string.privacy__online__hint)
    PrivacySwitch.SuggestMe ->
        listOfNotNull(stringResource(Res.string.privacy__suggest__hint), parentLine(settings)).joinToString(" ")
    PrivacySwitch.SuggestionsFromReading -> stringResource(Res.string.privacy__readingSuggestions__hint)
    PrivacySwitch.ReaderLevel -> stringResource(Res.string.privacy__readerLevel__hint)
    PrivacySwitch.WritingNow -> stringResource(Res.string.privacy__writingNow__hint)
    PrivacySwitch.StoriesInSearch -> stringResource(Res.string.privacy__storiesInSearch__hint)
    PrivacySwitch.ContactDetailsCheck -> stringResource(
        if (settings.isUnder18) {
            Res.string.appProfile__contactDetailsHintUnder18
        } else {
            Res.string.appProfile__contactDetailsHint
        },
    )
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
    ProfileAudience.EVERYONE -> Res.string.privacy__profile__everyone
    ProfileAudience.MEMBERS -> Res.string.privacy__profile__members
    ProfileAudience.PEOPLE_I_FOLLOW -> Res.string.privacy__profile__people_i_follow
}

private fun libraryAudienceName(audience: LibraryAudience): StringResource = when (audience) {
    LibraryAudience.ONLY_ME -> Res.string.privacy__library__only_me
    LibraryAudience.PEOPLE_I_FOLLOW -> Res.string.privacy__library__people_i_follow
    LibraryAudience.EVERYONE -> Res.string.privacy__library__everyone
}
