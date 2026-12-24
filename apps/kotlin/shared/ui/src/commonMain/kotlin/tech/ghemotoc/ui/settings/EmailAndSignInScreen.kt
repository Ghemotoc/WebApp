/*
 * Settings › Email and sign-in: the ways in, the devices that are logged in, and deleting the
 * account (S1-E16-22; board J07; stories S1-E2-05 and S1-E2-09 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: LoginSettingsViewModel, the pages Change email and Delete account, and the
 * website for connecting Google, Apple or a passkey, which only a browser can do.
 */
package tech.ghemotoc.ui.settings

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
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.LoggedInDevice
import tech.ghemotoc.data.LoginMethods
import tech.ghemotoc.data.LoginSettings
import tech.ghemotoc.data.SendEmailResult
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.accountDeletion__settings__heading
import tech.ghemotoc.ui.resources.account__devices__actionFailed
import tech.ghemotoc.ui.resources.account__devices__deviceName
import tech.ghemotoc.ui.resources.account__devices__lagNote
import tech.ghemotoc.ui.resources.account__devices__lastActive
import tech.ghemotoc.ui.resources.account__devices__signOut
import tech.ghemotoc.ui.resources.account__devices__signOutOthers
import tech.ghemotoc.ui.resources.account__devices__unknownBrowser
import tech.ghemotoc.ui.resources.account__email__heading
import tech.ghemotoc.ui.resources.appSettings__activeNow
import tech.ghemotoc.ui.resources.appSettings__appOnPhone
import tech.ghemotoc.ui.resources.appSettings__devices
import tech.ghemotoc.ui.resources.appSettings__emailAndSignIn
import tech.ghemotoc.ui.resources.appSettings__logInWith
import tech.ghemotoc.ui.resources.appSettings__passwordLink
import tech.ghemotoc.ui.resources.appSettings__passwordNotSet
import tech.ghemotoc.ui.resources.appSettings__passwordSet
import tech.ghemotoc.ui.resources.appSettings__sendLink
import tech.ghemotoc.ui.resources.appSettings__thisPhone
import tech.ghemotoc.ui.resources.auth__signIn__password
import tech.ghemotoc.ui.resources.loginMethods__apple__detail
import tech.ghemotoc.ui.resources.loginMethods__apple__name
import tech.ghemotoc.ui.resources.loginMethods__connected
import tech.ghemotoc.ui.resources.loginMethods__google__detail
import tech.ghemotoc.ui.resources.loginMethods__google__name
import tech.ghemotoc.ui.resources.loginMethods__notConnected
import tech.ghemotoc.ui.resources.loginMethods__notes__actionFailed
import tech.ghemotoc.ui.resources.loginMethods__notes__passwordLinkSent
import tech.ghemotoc.ui.resources.loginMethods__notes__tooManyAttempts
import tech.ghemotoc.ui.resources.loginMethods__passkey__detail
import tech.ghemotoc.ui.resources.loginMethods__passkey__name

/** Settings › Account on the website. */
private const val ACCOUNT_ADDRESS = "${GhemotocBrand.siteUrl}/settings#account"

/** Keeps the page. */
class LoginSettingsViewModel(private val backend: GhemotocBackend) : ViewModel() {
    /** Its state and changes. */
    val model = SettingsPageModel(viewModelScope, backend.session.signInState, backend.loginSettings::read)

    /** Logs one device out. */
    fun logOut(device: LoggedInDevice) = model.change(
        { settings -> settings.copy(devices = settings.devices.filterNot { it.sessionId == device.sessionId }) },
        { backend.loginSettings.logOut(device) },
    )

    /** Logs every device out but this one. */
    fun logOutOthers() = model.change(
        { settings -> settings.copy(devices = settings.devices.filter { it.isThisOne }) },
        { backend.loginSettings.logOutOthers() },
    )
}

/** What a tap on a row opens over the page. */
private sealed interface LoginWindow {
    /** Setting a password by email. */
    data object Password : LoginWindow

    /** A way to log in that is connected on the website. */
    data class Connection(val way: ConnectedWay) : LoginWindow

    /** Logging one device out. */
    data class Device(val device: LoggedInDevice) : LoginWindow
}

/** The ways the website connects. @property provider its name in the database. */
private enum class ConnectedWay(val title: StringResource, val line: StringResource, val provider: String) {
    Google(Res.string.loginMethods__google__name, Res.string.loginMethods__google__detail, "google"),
    Apple(Res.string.loginMethods__apple__name, Res.string.loginMethods__apple__detail, "apple"),
    Passkey(Res.string.loginMethods__passkey__name, Res.string.loginMethods__passkey__detail, "passkey"),
    ;

    /** How the row says it stands: connected or not, and how many passkeys. */
    @Composable
    fun standing(methods: LoginMethods): String = when {
        this == Passkey && methods.passkeys > 0 -> methods.passkeys.toString()
        provider in methods.providers -> stringResource(Res.string.loginMethods__connected)
        else -> stringResource(Res.string.loginMethods__notConnected)
    }
}

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun EmailAndSignInScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val page = viewModel(key = "login-settings") { LoginSettingsViewModel(backend) }
    val navigator = LocalAppNavigator.current
    var window by remember { mutableStateOf<LoginWindow?>(null) }
    val title = stringResource(Res.string.appSettings__emailAndSignIn)
    SettingsFrame(title, modifier) {
        SavedSettings(page.model, title, stringResource(Res.string.account__devices__actionFailed)) { settings ->
            WaysIn(settings) { window = it }
            Devices(settings.devices, onOpen = { window = LoginWindow.Device(it) }, onLogOutOthers = page::logOutOthers)
            SettingsGroup {
                row {
                    SettingRow(
                        stringResource(Res.string.accountDeletion__settings__heading),
                        onOpen = { navigator.open(AppRoute.SettingsPart(SettingsPage.DeleteAccount)) },
                    )
                }
            }
            OpenWindow(window, settings, page::logOut) { window = null }
        }
    }
}

/** The email address, the password and the connected ways. */
@Composable
private fun WaysIn(settings: LoginSettings, onOpen: (LoginWindow) -> Unit) {
    val navigator = LocalAppNavigator.current
    // The address may have changed on the page this one opens.
    val backend = LocalGhemotocBackend.current
    val emails = rememberAnswer { backend.loginSettings.emails() } ?: settings.emails
    SettingsGroup(stringResource(Res.string.appSettings__logInWith)) {
        row {
            SettingRow(
                stringResource(Res.string.account__email__heading),
                onOpen = { navigator.open(AppRoute.SettingsPart(SettingsPage.ChangeEmail)) },
                line = emails.current,
            )
        }
        row {
            val isSet = settings.methods.hasPassword
            SettingRow(
                stringResource(Res.string.auth__signIn__password),
                onOpen = { onOpen(LoginWindow.Password) },
                value = stringResource(if (isSet) Res.string.appSettings__passwordSet else Res.string.appSettings__passwordNotSet),
            )
        }
        ConnectedWay.entries.forEach { way ->
            row {
                SettingRow(
                    stringResource(way.title),
                    onOpen = { onOpen(LoginWindow.Connection(way)) },
                    value = way.standing(settings.methods),
                )
            }
        }
    }
}

/** This phone, then the others; and the way to log the others out at once. */
@Composable
private fun Devices(devices: List<LoggedInDevice>, onOpen: (LoggedInDevice) -> Unit, onLogOutOthers: () -> Unit) {
    val hasOthers = devices.any { !it.isThisOne }
    SettingsGroup(stringResource(Res.string.appSettings__devices)) {
        devices.forEach { device ->
            row {
                SettingRow(
                    deviceName(device),
                    onOpen = if (device.isThisOne) null else ({ onOpen(device) }),
                    value = if (device.isThisOne) stringResource(Res.string.appSettings__activeNow) else null,
                    line = if (device.isThisOne) null else lastActive(device),
                )
            }
        }
    }
    if (hasOthers) LinkButton(stringResource(Res.string.account__devices__signOutOthers), onLogOutOthers)
}

/** When it was last used, or null when nobody knows. */
@Composable
private fun lastActive(device: LoggedInDevice): String? =
    device.lastActiveAt?.let { stringResource(Res.string.account__devices__lastActive, longDate(it)) }

/** "This phone", or "Chrome on Windows". */
@Composable
private fun deviceName(device: LoggedInDevice): String {
    if (device.isThisOne) return stringResource(Res.string.appSettings__thisPhone)
    val kind = describeDevice(device.userAgent)
    if (kind.isApp) return stringResource(Res.string.appSettings__appOnPhone)
    val browser = kind.browser ?: stringResource(Res.string.account__devices__unknownBrowser)
    return kind.system?.let { stringResource(Res.string.account__devices__deviceName, browser, it) } ?: browser
}

/** The window a tap opened. */
@Composable
private fun OpenWindow(window: LoginWindow?, settings: LoginSettings, onLogOut: (LoggedInDevice) -> Unit, onClose: () -> Unit) {
    when (window) {
        null -> Unit
        LoginWindow.Password -> PasswordWindow(settings.emails.current.orEmpty(), onClose)
        is LoginWindow.Connection ->
            WebsiteWindow(stringResource(window.way.title), stringResource(window.way.line), ACCOUNT_ADDRESS, onClose)
        is LoginWindow.Device -> WindowPage(
            deviceName(window.device),
            onClose,
            buttons = {
                MainButton(
                    stringResource(Res.string.account__devices__signOut),
                    onClick = {
                        onClose()
                        onLogOut(window.device)
                    },
                )
            },
        ) { WindowText(stringResource(Res.string.account__devices__lagNote)) }
    }
}

/** Emails a link that sets the password; the link opens on the website. */
@Composable
private fun PasswordWindow(email: String, onClose: () -> Unit) {
    val signIn = LocalGhemotocBackend.current.signIn
    val scope = rememberCoroutineScope()
    var isSending by remember { mutableStateOf(false) }
    var result by remember { mutableStateOf<SendEmailResult?>(null) }
    val isSent = result == SendEmailResult.Sent
    WindowPage(
        stringResource(Res.string.auth__signIn__password),
        onClose,
        buttons = {
            if (!isSent) {
                MainButton(
                    stringResource(Res.string.appSettings__sendLink),
                    onClick = {
                        isSending = true
                        scope.launch {
                            result = signIn.sendResetLink(email)
                            isSending = false
                        }
                    },
                    isResting = isSending,
                )
            }
        },
    ) {
        WindowText(
            if (isSent) {
                stringResource(Res.string.loginMethods__notes__passwordLinkSent)
            } else {
                stringResource(Res.string.appSettings__passwordLink, email)
            },
            Modifier.semantics { liveRegion = LiveRegionMode.Polite },
        )
        when (result) {
            null, SendEmailResult.Sent -> Unit
            SendEmailResult.TooManyTries -> ProblemLine(stringResource(Res.string.loginMethods__notes__tooManyAttempts))
            is SendEmailResult.Failed -> ProblemLine(stringResource(Res.string.loginMethods__notes__actionFailed))
        }
    }
}
