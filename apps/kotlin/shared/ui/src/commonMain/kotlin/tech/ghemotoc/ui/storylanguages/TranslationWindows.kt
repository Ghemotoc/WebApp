/*
 * The two windows of a translation: its title and blurb, and its removal (S1-E16-40).
 * Who calls it: TranslationChaptersScreen.
 * What it calls next: TranslationChaptersModel.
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
import tech.ghemotoc.data.StoryEdition
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.ownstory.BlurbField
import tech.ghemotoc.ui.ownstory.TitleField
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appWrite__languages__removeQuestion
import tech.ghemotoc.ui.resources.appWrite__languages__restoreWithin
import tech.ghemotoc.ui.resources.storyLanguages__details__blurb
import tech.ghemotoc.ui.resources.storyLanguages__details__failed
import tech.ghemotoc.ui.resources.storyLanguages__details__heading
import tech.ghemotoc.ui.resources.storyLanguages__details__save
import tech.ghemotoc.ui.resources.storyLanguages__details__saving
import tech.ghemotoc.ui.resources.storyLanguages__details__title
import tech.ghemotoc.ui.resources.storyLanguages__details__titleMissing
import tech.ghemotoc.ui.resources.storyLanguages__remove__body
import tech.ghemotoc.ui.resources.storyLanguages__remove__failed
import tech.ghemotoc.ui.resources.storyLanguages__remove__no
import tech.ghemotoc.ui.resources.storyLanguages__remove__yes
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The open window, or nothing. @param onRemoved the language is gone, and its page with it. */
@Composable
internal fun TranslationWindows(edition: StoryEdition, model: TranslationChaptersModel, onRemoved: () -> Unit) {
    val open by model.window.collectAsStateWithLifecycle()
    when (open) {
        null -> Unit
        TranslationWindow.Details -> DetailsWindow(edition, model)
        TranslationWindow.Remove -> RemoveWindow(edition, model, onRemoved)
    }
}

/** The title and the blurb in this language. */
@Composable
private fun DetailsWindow(edition: StoryEdition, model: TranslationChaptersModel) {
    var title by rememberSaveable { mutableStateOf(edition.title) }
    var blurb by rememberSaveable { mutableStateOf(edition.blurb) }
    var wasPressed by rememberSaveable { mutableStateOf(false) }
    val saving by model.saving.collectAsStateWithLifecycle()
    val isBusy = saving == LanguageChange.Busy
    val language = languageNameHere(edition.languageCode)
    WindowPage(
        stringResource(Res.string.storyLanguages__details__heading),
        model::close,
        buttons = {
            val words = if (isBusy) Res.string.storyLanguages__details__saving else Res.string.storyLanguages__details__save
            MainButton(
                stringResource(words),
                {
                    wasPressed = true
                    if (title.isNotBlank()) model.describe(title, blurb)
                },
                isResting = isBusy,
            )
        },
        problem = stringResource(Res.string.storyLanguages__details__failed).takeIf { saving is LanguageChange.Refused },
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.large)) {
            val missing = stringResource(Res.string.storyLanguages__details__titleMissing).takeIf { wasPressed && title.isBlank() }
            TitleField(stringResource(Res.string.storyLanguages__details__title, language), title, missing) { title = it }
            BlurbField(stringResource(Res.string.storyLanguages__details__blurb, language), blurb, problem = null) { blurb = it }
        }
    }
}

/** "Remove Romanian?", with what goes and how it comes back. */
@Composable
private fun RemoveWindow(edition: StoryEdition, model: TranslationChaptersModel, onRemoved: () -> Unit) {
    val saving by model.saving.collectAsStateWithLifecycle()
    val language = languageNameHere(edition.languageCode)
    WindowPage(
        stringResource(Res.string.appWrite__languages__removeQuestion, language),
        model::close,
        buttons = {
            MainButton(
                stringResource(Res.string.storyLanguages__remove__yes),
                { model.remove(onRemoved) },
                isResting = saving == LanguageChange.Busy,
            )
            QuietButton(stringResource(Res.string.storyLanguages__remove__no), model::close)
        },
        problem = stringResource(Res.string.storyLanguages__remove__failed).takeIf { saving is LanguageChange.Refused },
    ) {
        WindowText(stringResource(Res.string.storyLanguages__remove__body, language))
        WindowText(stringResource(Res.string.appWrite__languages__restoreWithin))
    }
}
