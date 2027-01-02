/*
 * Keep the Settings pages while the phone turns (APPS-ME-1).
 * Who calls it: each Settings screen, one per page.
 * What it calls next: the models, which hold the rules and can be tested without a phone.
 */
package tech.ghemotoc.ui.settings

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import tech.ghemotoc.data.GhemotocBackend
import kotlin.time.Clock

/** Privacy. */
class PrivacyViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its state and changes. */
    val model = SettingsPageModel(viewModelScope, backend.session.signInState, backend.memberSettings::privacy)
}

/** Messages. */
class MessageSettingsViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its state and changes. */
    val model = SettingsPageModel(viewModelScope, backend.session.signInState, backend.memberSettings::messages)
}

/** Notifications. */
class EmailSettingsViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its state and changes. */
    val model = SettingsPageModel(viewModelScope, backend.session.signInState, backend.memberSettings::emailSettings)
}

/** Blocked accounts. */
class BlockedAccountsViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its state and changes. */
    val model =
        SettingsPageModel(viewModelScope, backend.session.signInState, backend.memberSettings::blockedAccounts)
}

/** Edit profile. */
class EditProfileViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its state and actions. */
    val model =
        EditProfileModel(viewModelScope, backend.session.signInState, backend.myProfile, backend.memberSettings)
}

/** Change email. */
class ChangeEmailViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its state and actions. */
    val model = ChangeEmailModel(viewModelScope, backend, now = { Clock.System.now() })
}

/** Delete account. */
class DeleteAccountViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its state and actions. */
    val model = DeleteAccountModel(viewModelScope, backend, now = { Clock.System.now() })
}

/** Download data. */
class DataCopyViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Its state and actions. */
    val model = DataCopyModel(viewModelScope, backend.session.signInState, backend.dataCopies)
}
