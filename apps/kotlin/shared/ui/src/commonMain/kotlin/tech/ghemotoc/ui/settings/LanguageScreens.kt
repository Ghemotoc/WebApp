/*
 * Settings › Language: the app's language, and the languages stories are read in (S1-E16-22; board
 * J06; bundle MARKETS-2 on the website).
 * Who calls it: SettingsPartScreen.
 * What it calls next: AppChoices for the app, LanguageViewModel so that emails come in the same
 * language, and StoryLanguagesViewModel for the stories.
 */
package tech.ghemotoc.ui.settings

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.AppLanguages
import tech.ghemotoc.core.database.StoryLanguagesWrittenInRpc
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.map
import tech.ghemotoc.data.with
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.help.isVisitor
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.platform.isApplePhone
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.platform.rememberAppChoices
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__stories
import tech.ghemotoc.ui.resources.appSettings__app
import tech.ghemotoc.ui.resources.appSettings__languageOnIphone
import tech.ghemotoc.ui.resources.appSettings__languages
import tech.ghemotoc.ui.resources.appSettings__languagesFirst
import tech.ghemotoc.ui.resources.appSettings__samePhone
import tech.ghemotoc.ui.resources.common__language__da
import tech.ghemotoc.ui.resources.common__language__de
import tech.ghemotoc.ui.resources.common__language__en
import tech.ghemotoc.ui.resources.common__language__es
import tech.ghemotoc.ui.resources.common__language__fr
import tech.ghemotoc.ui.resources.common__language__it
import tech.ghemotoc.ui.resources.common__language__keptOnDevice
import tech.ghemotoc.ui.resources.common__language__nb
import tech.ghemotoc.ui.resources.common__language__pt
import tech.ghemotoc.ui.resources.common__language__readingSaveFailed
import tech.ghemotoc.ui.resources.common__language__ro
import tech.ghemotoc.ui.resources.common__language__settingsHeading
import tech.ghemotoc.ui.resources.common__language__sv
import tech.ghemotoc.ui.stories.defaultLanguages
import tech.ghemotoc.ui.story.interfaceLanguage

/** The name of each language in its own words; one line for every language of the website. */
private val languageNames = mapOf(
    "en" to Res.string.common__language__en,
    "ro" to Res.string.common__language__ro,
    "sv" to Res.string.common__language__sv,
    "nb" to Res.string.common__language__nb,
    "da" to Res.string.common__language__da,
    "de" to Res.string.common__language__de,
    "fr" to Res.string.common__language__fr,
    "es" to Res.string.common__language__es,
    "it" to Res.string.common__language__it,
    "pt" to Res.string.common__language__pt,
)

/** Keeps the language of the emails in step with the app's. */
class LanguageViewModel(private val backend: GhemotocBackend) : ViewModel() {
    private val lastFailed = MutableStateFlow(false)

    /** True when the account still has the language from before. */
    val hasFailed: StateFlow<Boolean> = lastFailed.asStateFlow()

    /**
     * Saves [language] on the account. It goes on while Android opens the window again. A visitor has no
     * account, so the phone alone keeps the choice and nothing has failed (S1-E16-75).
     */
    fun save(language: String) {
        lastFailed.value = false
        viewModelScope.launch {
            if (backend.session.signInState.first { it != SignInState.Checking } == SignInState.SignedOut) return@launch
            lastFailed.value = backend.memberSettings.setInterfaceLanguage(language) is DataResult.Failure
        }
    }
}

/** The page. @param modifier size and padding from the frame. */
@Composable
internal fun LanguageScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val model = viewModel(key = "language") { LanguageViewModel(backend) }
    val hasFailed by model.hasFailed.collectAsStateWithLifecycle()
    SettingsFrame(stringResource(Res.string.common__language__settingsHeading), modifier) {
        if (hasFailed) ProblemLine(stringResource(Res.string.common__language__keptOnDevice))
        AppLanguageGroup(onSave = model::save)
        // The list is saved with the account, so a visitor has none (S1-E16-75).
        if (!isVisitor()) StoryLanguagesGroup()
    }
}

/** The way to the languages of stories, with the picked ones under it. */
@Composable
private fun StoryLanguagesGroup() {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    SettingsGroup(
        stringResource(Res.string.appProfile__stories),
        hint = stringResource(Res.string.appSettings__languagesFirst),
    ) {
        row {
            val read = rememberAnswer { backend.readingLanguages.mine() }
            SettingRow(
                stringResource(Res.string.appSettings__languages),
                onOpen = { navigator.open(AppRoute.SettingsPart(SettingsPage.StoryLanguages)) },
                line = read?.let { namesOf(it) },
            )
        }
    }
}

/** The app's language: picked here on Android, on Apple's own page on an iPhone. */
@Composable
private fun AppLanguageGroup(onSave: (String) -> Unit) {
    val choices = rememberAppChoices()
    SettingsGroup(
        stringResource(Res.string.appSettings__app),
        hint = if (isApplePhone) stringResource(Res.string.appSettings__languageOnIphone) else null,
    ) {
        row {
            if (isApplePhone) {
                SettingRow(appLanguageName(interfaceLanguage()), onOpen = { choices.pickLanguage(null) })
            } else {
                val phoneLanguage = choices.phoneLanguage
                ChoiceRows(
                    listOf(null) + AppLanguages.codes,
                    choices.language,
                    nameOf = { if (it == null) stringResource(Res.string.appSettings__samePhone) else appLanguageName(it) },
                    hintOf = { if (it == null) appLanguageName(phoneLanguage) else null },
                    onPick = { language ->
                        onSave(language ?: phoneLanguage)
                        choices.pickLanguage(language)
                    },
                )
            }
        }
    }
}

/** A language of the app in its own words, so everyone finds theirs. */
@Composable
internal fun appLanguageName(language: String): String =
    stringResource(languageNames[language] ?: Res.string.common__language__en)

/** "English, Romanian", or the default's names when nothing was picked. */
@Composable
private fun namesOf(picked: List<String>): String {
    val appLanguage = interfaceLanguage()
    return languagesOrDefault(picked, appLanguage).joinToString(", ") { languageName(it, appLanguage) }
}

/** What stories show in: the pick, or the app's language and English. */
private fun languagesOrDefault(picked: List<String>, appLanguage: String): List<String> =
    picked.ifEmpty { defaultLanguages(appLanguage).split(',') }

/**
 * What the page of story languages shows.
 * @property offered the languages stories are written in, and the picked ones.
 * @property picked the languages switched on.
 */
data class StoryLanguageChoice(val offered: List<String>, val picked: List<String>) {
    /** The same with [language] switched on or off, in the order they were picked. */
    fun with(language: String, isOn: Boolean): StoryLanguageChoice =
        copy(picked = if (isOn) (picked + language).distinct() else picked - language)
}

/** Keeps the page of story languages. @param appLanguage the app's language, for a member who picked none. */
class StoryLanguagesViewModel(private val backend: GhemotocBackend, private val appLanguage: String) : ViewModel() {
    /** Its state and changes. */
    val model = SettingsPageModel(viewModelScope, backend.session.signInState) { read() }

    /** Switches one language on or off, and saves the whole pick. */
    fun switch(language: String, isOn: Boolean) {
        val now = (model.state.value as? ScreenState.Ready)?.value ?: return
        val next = now.with(language, isOn)
        model.change({ it.with(language, isOn) }, { backend.readingLanguages.save(next.picked).map { } })
    }

    private suspend fun read(): DataResult<StoryLanguageChoice> {
        val mine = when (val answer = backend.readingLanguages.mine()) {
            is DataResult.Failure -> return answer
            is DataResult.Success -> languagesOrDefault(answer.value, appLanguage)
        }
        return backend.calls.call(StoryLanguagesWrittenInRpc.NAME, null, StoryLanguagesWrittenInRpc.result)
            .map { written -> StoryLanguageChoice((written + mine).distinct(), mine) }
    }
}

/** The languages stories are read in, a switch for each. */
@Composable
internal fun StoryLanguagesScreen(modifier: Modifier) {
    val backend = LocalGhemotocBackend.current
    val appLanguage = interfaceLanguage()
    val page = viewModel(key = "story-languages") { StoryLanguagesViewModel(backend, appLanguage) }
    val title = stringResource(Res.string.appSettings__languages)
    SettingsFrame(title, modifier) {
        SavedSettings(page.model, title, stringResource(Res.string.common__language__readingSaveFailed)) { choice ->
            SettingsGroup(hint = stringResource(Res.string.appSettings__languagesFirst)) {
                choice.offered.sortedBy { languageName(it, appLanguage) }.forEach { language ->
                    row {
                        SwitchRow(languageName(language, appLanguage), null, language in choice.picked, { page.switch(language, it) })
                    }
                }
            }
        }
    }
}
