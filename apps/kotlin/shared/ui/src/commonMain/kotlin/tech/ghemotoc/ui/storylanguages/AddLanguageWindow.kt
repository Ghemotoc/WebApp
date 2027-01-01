/*
 * Adds a language to a story: which one, and the title and blurb in it (S1-E16-40; the website's
 * "Add a language").
 * Who calls it: StoryLanguagesScreen.
 * What it calls next: StoryLanguagesModel; LanguageWindow of a new story to pick the language.
 */
package tech.ghemotoc.ui.storylanguages

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.LanguageAnswer
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PickField
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.ownstory.BlurbField
import tech.ghemotoc.ui.ownstory.LanguageWindow
import tech.ghemotoc.ui.ownstory.TitleField
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.storyLanguages__add__adding
import tech.ghemotoc.ui.resources.storyLanguages__add__blurb
import tech.ghemotoc.ui.resources.storyLanguages__add__chooseLanguage
import tech.ghemotoc.ui.resources.storyLanguages__add__heading
import tech.ghemotoc.ui.resources.storyLanguages__add__language
import tech.ghemotoc.ui.resources.storyLanguages__add__note
import tech.ghemotoc.ui.resources.storyLanguages__add__problems__failed
import tech.ghemotoc.ui.resources.storyLanguages__add__problems__languageMissing
import tech.ghemotoc.ui.resources.storyLanguages__add__problems__languageTaken
import tech.ghemotoc.ui.resources.storyLanguages__add__problems__notActive
import tech.ghemotoc.ui.resources.storyLanguages__add__problems__titleMissing
import tech.ghemotoc.ui.resources.storyLanguages__add__problems__tooMany
import tech.ghemotoc.ui.resources.storyLanguages__add__submit
import tech.ghemotoc.ui.resources.storyLanguages__add__title
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The window. @param onDone gets the new edition's address. */
@Composable
internal fun AddLanguageWindow(page: LanguagesPage, model: StoryLanguagesModel, onClose: () -> Unit, onDone: (String) -> Unit) {
    var language by rememberSaveable { mutableStateOf("") }
    var title by rememberSaveable { mutableStateOf("") }
    var blurb by rememberSaveable { mutableStateOf("") }
    var wasPressed by rememberSaveable { mutableStateOf(false) }
    var isPicking by rememberSaveable { mutableStateOf(false) }
    val adding by model.adding.collectAsStateWithLifecycle()
    if (isPicking) {
        LanguageWindow(page.free, language, onClose = { isPicking = false }, stringResource(Res.string.storyLanguages__add__language)) { language = it }
        return
    }
    val isBusy = adding == LanguageChange.Busy
    WindowPage(
        stringResource(Res.string.storyLanguages__add__heading),
        onClose,
        buttons = {
            val words = if (isBusy) Res.string.storyLanguages__add__adding else Res.string.storyLanguages__add__submit
            MainButton(
                stringResource(words),
                {
                    wasPressed = true
                    if (language.isNotEmpty() && title.isNotBlank()) model.add(language, title, blurb, onDone)
                },
                isResting = isBusy,
            )
        },
        problem = (adding as? LanguageChange.Refused)?.let { problemWith(it.answer, page.editions.mostLanguages) },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
            WindowText(stringResource(Res.string.storyLanguages__add__note))
            LanguageField(language, needsOne = wasPressed) { isPicking = true }
            val titleMissing = stringResource(Res.string.storyLanguages__add__problems__titleMissing).takeIf { wasPressed && title.isBlank() }
            TitleField(stringResource(Res.string.storyLanguages__add__title), title, titleMissing) { title = it }
            BlurbField(stringResource(Res.string.storyLanguages__add__blurb), blurb, problem = null) { blurb = it }
        }
    }
}

/** The language, or the words that ask for one. @param needsOne the button was pressed. */
@Composable
private fun LanguageField(code: String, needsOne: Boolean, onOpen: () -> Unit) {
    val shown = if (code.isEmpty()) stringResource(Res.string.storyLanguages__add__chooseLanguage) else languageNameHere(code)
    val label = stringResource(Res.string.storyLanguages__add__language)
    val problem = stringResource(Res.string.storyLanguages__add__problems__languageMissing).takeIf { needsOne && code.isEmpty() }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        FieldLabel(label)
        PickField(shown, isChosen = code.isNotEmpty(), spokenName = "$label $shown", problem = problem, onOpen = onOpen)
        problem?.let { ProblemLine(it) }
    }
}

/** Why the language wasn't added. */
@Composable
private fun problemWith(answer: LanguageAnswer, most: Int): String = when (answer) {
    LanguageAnswer.Taken -> stringResource(Res.string.storyLanguages__add__problems__languageTaken)
    LanguageAnswer.TooMany -> stringResource(Res.string.storyLanguages__add__problems__tooMany, most)
    LanguageAnswer.NotActive -> stringResource(Res.string.storyLanguages__add__problems__notActive)
    LanguageAnswer.Failed, is LanguageAnswer.Done -> stringResource(Res.string.storyLanguages__add__problems__failed)
}
