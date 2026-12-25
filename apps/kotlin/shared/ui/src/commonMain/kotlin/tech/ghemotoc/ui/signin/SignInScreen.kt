/*
 * Log in and Join free, one pushed screen that changes page inside itself, so going back once
 * always returns to where the reader was (APPS-3f).
 * Who calls it: RouteScreen, for the routes LogIn, Join and FinishJoining.
 * What it calls next: SignInViewModel, then LogInPage or JoinPage, and CompanyPage for Google and Apple. It closes itself once a member
 * is in; every screen under it follows the sign-in state on its own.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.intl.Locale
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.interfaceLanguageFor
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.CompanyPage

/**
 * The screen.
 *
 * @param firstPage the page it opens on.
 * @param modifier size and padding from the frame.
 */
@Composable
fun SignInScreen(firstPage: SignInPage, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguageFor(Locale.current.language)
    val model = viewModel(key = "sign-in-$firstPage") { SignInViewModel(backend, language, firstPage) }
    val page by model.page.collectAsStateWithLifecycle()
    val isDone by model.isDone.collectAsStateWithLifecycle()
    LaunchedEffect(isDone) { if (isDone) navigator.back() }

    // Outside the pages, because it has to be there when the person comes back from the browser.
    val company by model.company.state.collectAsStateWithLifecycle()
    CompanyPage(company.pageToOpen, model.company)

    // Each page starts at its top.
    key(page) {
        when (page) {
            SignInPage.LogIn -> LogInPage(model.logIn, model.company, modifier, onJoin = model::openJoin)
            SignInPage.Join -> JoinPage(model.join, model.company, modifier, onLogIn = model::openLogIn)
            SignInPage.Finish -> JoinPage(model.finish, company = null, modifier, onLogIn = model::openLogIn)
        }
    }
}
