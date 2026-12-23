/*
 * Log in and Join free, one pushed screen that changes page inside itself, so going back once
 * always returns to where the reader was (APPS-3f).
 * Who calls it: RouteScreen, for the routes LogIn, Join and FinishJoining.
 * What it calls next: SignInViewModel, then LogInPage or JoinPage, and CompanyPage for Google and Apple. It closes itself once a member
 * is in; every screen under it follows the sign-in state on its own.
 */
package tech.ghemotoc.ui.signin

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.intl.Locale
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StatusBarStrip
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.home.interfaceLanguageFor
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalDrawsBackButton
import tech.ghemotoc.ui.platform.CompanyPage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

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
        ScrollingForm(modifier) {
            when (page) {
                SignInPage.LogIn -> LogInPage(model.logIn, model.company, onJoin = model::openJoin)
                SignInPage.Join -> JoinPage(model.join, model.company, onLogIn = model::openLogIn)
                SignInPage.Finish -> JoinPage(model.finish, company = null, onLogIn = model::openLogIn)
            }
        }
    }
}

/** A page that scrolls and stays clear of the camera, the bars and the keyboard. */
@Composable
private fun ScrollingForm(modifier: Modifier, content: @Composable () -> Unit) {
    // safeDrawing counts the open keyboard too, so the field being typed in stays in view.
    val belowTheBar = WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal + WindowInsetsSides.Bottom)
    Column(modifier.fillMaxSize().background(GhemotocTokens.colors.paper)) {
        StatusBarStrip()
        // The heading changes with each step, so it stands on the page and the bar takes the page's colour.
        if (LocalDrawsBackButton.current) ScreenTopBar(background = GhemotocTokens.colors.paper)
        Column(
            Modifier
                .weight(1f)
                .fillMaxWidth()
                .windowInsetsPadding(belowTheBar)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = GhemotocSpace.pageMargin, vertical = GhemotocSpace.section),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Box(Modifier.widthIn(max = GhemotocSize.widestForm).fillMaxWidth()) { content() }
        }
    }
}
