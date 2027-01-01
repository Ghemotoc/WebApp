/*
 * The first choices after joining: the language and county, what to read and write, and staying
 * safe for members under 18 (S1-E16-37; the steps Sasha approved on 28 Dec 2026; website story S1-E2-06).
 * Who calls it: RouteScreen, for AppRoute.FirstChoices, from the box on Home.
 * What it calls next: FirstChoicesModel, and Browse once the steps are done.
 */
package tech.ghemotoc.ui.firstchoices

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.AppLanguages
import tech.ghemotoc.data.ChoicesPage
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.FirstChoices
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FormPage
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.platform.rememberAppChoices
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.account__onboarding__heading
import tech.ghemotoc.ui.resources.account__onboarding__likes__heading
import tech.ghemotoc.ui.resources.account__onboarding__name__headingLanguage
import tech.ghemotoc.ui.resources.account__onboarding__name__languageHint
import tech.ghemotoc.ui.resources.account__onboarding__name__languageLabel
import tech.ghemotoc.ui.resources.account__onboarding__next
import tech.ghemotoc.ui.resources.account__onboarding__safety__blockBody
import tech.ghemotoc.ui.resources.account__onboarding__safety__blockHeading
import tech.ghemotoc.ui.resources.account__onboarding__safety__fullGuidelines
import tech.ghemotoc.ui.resources.account__onboarding__safety__guidelineKind
import tech.ghemotoc.ui.resources.account__onboarding__safety__guidelineOwnWork
import tech.ghemotoc.ui.resources.account__onboarding__safety__guidelinePrivate
import tech.ghemotoc.ui.resources.account__onboarding__safety__guidelineRate
import tech.ghemotoc.ui.resources.account__onboarding__safety__guidelinesHeading
import tech.ghemotoc.ui.resources.account__onboarding__safety__heading
import tech.ghemotoc.ui.resources.account__onboarding__safety__messagesHeading
import tech.ghemotoc.ui.resources.account__onboarding__safety__messagesSwitch
import tech.ghemotoc.ui.resources.account__onboarding__safety__messagesTeenBody
import tech.ghemotoc.ui.resources.account__onboarding__safety__messagesUnder16
import tech.ghemotoc.ui.resources.account__onboarding__safety__reportBody
import tech.ghemotoc.ui.resources.account__onboarding__safety__reportHeading
import tech.ghemotoc.ui.resources.account__onboarding__saveFailed
import tech.ghemotoc.ui.resources.account__onboarding__saving
import tech.ghemotoc.ui.resources.account__onboarding__skip
import tech.ghemotoc.ui.resources.account__onboarding__stepOf
import tech.ghemotoc.ui.resources.appSignIn__firstChoices__goToBrowse
import tech.ghemotoc.ui.resources.appSignIn__firstChoices__likesIntro
import tech.ghemotoc.ui.settings.LanguageViewModel
import tech.ghemotoc.ui.settings.appLanguageName
import tech.ghemotoc.ui.signin.JoinOrLogIn
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.state.LoadingPlaceholder
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.signin.LinkLine
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun FirstChoicesScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val language = interfaceLanguage()
    val model = viewModel(key = "first-choices") { FirstChoicesViewModel(backend, language) }.model
    val page by model.loader.state.collectAsStateWithLifecycle()
    val state by model.state.collectAsStateWithLifecycle()
    LaunchedEffect(language) { model.speak(language) }
    LaunchedEffect(state.isDone) {
        if (!state.isDone) return@LaunchedEffect
        // Back from Browse goes to Home, not to the finished steps.
        navigator.back()
        navigator.open(AppRoute.Browse)
    }
    when (val now = page) {
        is ScreenState.Ready -> Step(now.value, state, model, modifier)
        else -> {
            val title = stringResource(Res.string.account__onboarding__heading)
            FormPage(title, modifier) {
                when {
                    now !is ScreenState.Problem -> LoadingPlaceholder(pageName = title) { }
                    now.problem == DataProblem.SignedOut -> JoinOrLogIn()
                    else -> CouldNotLoad(now.problem, rememberFailedTries(now), model.loader::tryAgain)
                }
            }
        }
    }
}

/** One step with its buttons. */
@Composable
private fun Step(page: ChoicesPage, state: ChoicesState, model: FirstChoicesModel, modifier: Modifier) {
    val steps = stepsFor(page.mine)
    val title = stringResource(titleOf(state.step))
    val picked = state.picked ?: page.mine
    // Each step is a page of its own, so it starts at its top and screen readers say its title.
    key(state.step) {
        FormPage(
            title,
            modifier.semantics { paneTitle = title },
            line = stringResource(Res.string.account__onboarding__stepOf, steps.indexOf(state.step) + 1, steps.size),
            onBack = if (state.step == ChoiceStep.Language) null else ({ model.back() }),
        ) {
            when (state.step) {
                ChoiceStep.Language -> LanguageStep(page, picked, model)
                ChoiceStep.Likes -> {
                    HintLine(stringResource(Res.string.appSignIn__firstChoices__likesIntro))
                    LikesFields(page, picked, model::change)
                }
                ChoiceStep.Safety -> SafetyStep(picked, state.isSaving, model)
            }
            if (state.hasFailed) ProblemLine(stringResource(Res.string.account__onboarding__saveFailed))
            StepButtons(isLast = state.step == steps.last(), state.isSaving, model)
        }
    }
}

/** Next, or the way out of the last step; Skip leaves the step as it was. */
@Composable
private fun StepButtons(isLast: Boolean, isSaving: Boolean, model: FirstChoicesModel) {
    val next = if (isLast) Res.string.appSignIn__firstChoices__goToBrowse else Res.string.account__onboarding__next
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        ButtonGroup {
            MainButton(stringResource(if (isSaving) Res.string.account__onboarding__saving else next), model::next, isResting = isSaving)
        }
        LinkLine { LinkButton(stringResource(Res.string.account__onboarding__skip), model::skip) }
    }
}

/** The app's language, and the county in a country that has a list of them. */
@Composable
private fun LanguageStep(page: ChoicesPage, picked: FirstChoices, model: FirstChoicesModel) {
    val backend = LocalGhemotocBackend.current
    val account = viewModel(key = "language") { LanguageViewModel(backend) }
    val choices = rememberAppChoices()
    val language = interfaceLanguage()
    val label = stringResource(Res.string.account__onboarding__name__languageLabel)
    SettingsGroup(hint = stringResource(Res.string.account__onboarding__name__languageHint)) {
        row {
            if (isApplePhone) {
                // On an iPhone the language of an app is picked on Apple's own page.
                SettingRow(label, onOpen = { choices.pickLanguage(null) }, value = appLanguageName(language))
            } else {
                val offered = AppLanguages.codes.map { PickChoice(it, appLanguageName(it)) }
                PickRow(label, offered, language) {
                    account.save(it)
                    choices.pickLanguage(it)
                }
            }
        }
    }
    CountyField(page.counties, picked.regionCode) { code -> model.change { it.copy(regionCode = code) } }
}

/** Block, report, who can write and the guidelines, in short. */
@Composable
private fun SafetyStep(picked: FirstChoices, isSaving: Boolean, model: FirstChoicesModel) {
    val navigator = LocalAppNavigator.current
    SafetyPart(Res.string.account__onboarding__safety__blockHeading, Res.string.account__onboarding__safety__blockBody)
    SafetyPart(Res.string.account__onboarding__safety__reportHeading, Res.string.account__onboarding__safety__reportBody)
    if (picked.isTeen) {
        PartName(Res.string.account__onboarding__safety__messagesHeading)
        SwitchRow(
            stringResource(Res.string.account__onboarding__safety__messagesSwitch),
            hint = stringResource(Res.string.account__onboarding__safety__messagesTeenBody),
            isOn = picked.adultsMayMessage,
            onChange = model::letAdultsWrite,
            isLocked = isSaving,
        )
    } else {
        SafetyPart(Res.string.account__onboarding__safety__messagesHeading, Res.string.account__onboarding__safety__messagesUnder16)
    }
    SafetyPart(
        Res.string.account__onboarding__safety__guidelinesHeading,
        Res.string.account__onboarding__safety__guidelineKind,
        Res.string.account__onboarding__safety__guidelineOwnWork,
        Res.string.account__onboarding__safety__guidelinePrivate,
        Res.string.account__onboarding__safety__guidelineRate,
    )
    LinkButton(stringResource(Res.string.account__onboarding__safety__fullGuidelines), { navigator.open(AppRoute.LegalDocument("guidelines")) })
}

/** A heading with its lines. */
@Composable
private fun SafetyPart(name: StringResource, vararg lines: StringResource) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        PartName(name)
        lines.forEach { Text(stringResource(it), style = GhemotocText.body, color = GhemotocTokens.colors.body) }
    }
}

/** The heading over a part of the step. */
@Composable
private fun PartName(name: StringResource) =
    Text(stringResource(name), Modifier.semantics { heading() }, style = GhemotocText.label, color = GhemotocTokens.colors.heading)

/** The title of a step. */
private fun titleOf(step: ChoiceStep): StringResource = when (step) {
    ChoiceStep.Language -> Res.string.account__onboarding__name__headingLanguage
    ChoiceStep.Likes -> Res.string.account__onboarding__likes__heading
    ChoiceStep.Safety -> Res.string.account__onboarding__safety__heading
}
