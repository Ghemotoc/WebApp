/*
 * "Help me pick" a name: three short questions, each in a small window, and the window with the languages
 * (S1-E16-83; boards D36b, D36e, D36f and D37).
 * Who calls it: CharacterNamesScreen, which shows the name on its card.
 * What it calls next: HelpStep and NamesViewModel.
 */
package tech.ghemotoc.ui.names

import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.ListedLanguage
import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.data.NamesPage
import tech.ghemotoc.data.NamesWish
import tech.ghemotoc.data.languagesLike
import tech.ghemotoc.data.plainNameLetters
import tech.ghemotoc.ui.components.AppIcon
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.HelpStep
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SaidAfterPress
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.names__helper__anyLetter
import tech.ghemotoc.ui.resources.names__helper__language
import tech.ghemotoc.ui.resources.names__helper__letter
import tech.ghemotoc.ui.resources.names__helper__missing
import tech.ghemotoc.ui.resources.names__helper__missingFirst
import tech.ghemotoc.ui.resources.names__helper__missingLast
import tech.ghemotoc.ui.resources.names__helper__step
import tech.ghemotoc.ui.resources.names__helper__title
import tech.ghemotoc.ui.resources.names__list__anyLanguage
import tech.ghemotoc.ui.resources.names__list__byLanguage
import tech.ghemotoc.ui.resources.names__list__findLanguage
import tech.ghemotoc.ui.resources.names__list__languagesFound
import tech.ghemotoc.ui.resources.names__list__noLanguage
import tech.ghemotoc.ui.resources.names__list__notSure
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Stands for "Any language", which is an answer too. */
private const val ANY = ""

/**
 * The questions. The first one is left out while there are no last names, and the last one for a language without letters.
 *
 * @param place what the page shows; another kind in the first answer changes the page too.
 */
@Composable
internal fun NameHelp(page: NamesPage, place: NamesPlace, model: NamesViewModel, onClose: () -> Unit) {
    val asksKind = page.hasLastNames
    var hasKind by rememberSaveable { mutableStateOf(!asksKind) }
    var language by rememberSaveable { mutableStateOf<String?>(null) }
    val title = stringResource(Res.string.names__helper__title)
    val questions = if (asksKind) 3 else 2
    val finish = { slug: String, letter: String? ->
        onClose()
        model.help(NamesWish(place.kind, slug.ifEmpty { null }, letter))
    }
    val slug = language
    when {
        !hasKind -> HelpStep(title, step(1, questions), stringResource(Res.string.names__helper__missing), onClose, onBack = null) {
            SettingsGroup {
                NamesKind.entries.forEach { kind ->
                    row {
                        SettingRow(kindAnswer(kind), {
                            if (kind != place.kind) model.show(NamesPlace(kind))
                            hasKind = true
                        })
                    }
                }
            }
        }
        slug == null -> HelpStep(
            title, step(questions - 1, questions), stringResource(Res.string.names__helper__language), onClose,
            onBack = { hasKind = false }.takeIf { asksKind },
        ) {
            LanguageSearch(page.languages) { shown, isWhole ->
                SettingsGroup {
                    if (isWhole) row { SettingRow(stringResource(Res.string.names__list__anyLanguage), { language = ANY }) }
                    shown.forEach { choice ->
                        row { SettingRow(labelOf(choice), { if (choice.letters.isEmpty()) finish(choice.slug, null) else language = choice.slug }) }
                    }
                }
            }
        }
        else -> HelpStep(
            title, step(questions, questions), stringResource(Res.string.names__helper__letter), onClose, onBack = { language = null },
        ) {
            val letters = page.languages.firstOrNull { it.slug == slug }?.letters ?: plainNameLetters
            ButtonGroup(Modifier.padding(bottom = GhemotocSpace.medium), fillsColumn = true) {
                QuietButton(stringResource(Res.string.names__helper__anyLetter), { finish(slug, null) })
            }
            LetterGrid(letters, place.kind) { finish(slug, it) }
        }
    }
}

/** "2 of 3". */
@Composable
private fun step(number: Int, questions: Int): String = stringResource(Res.string.names__helper__step, number, questions)

/** "A first name" or "A last name". */
@Composable
private fun kindAnswer(kind: NamesKind): String =
    stringResource(if (kind == NamesKind.Last) Res.string.names__helper__missingLast else Res.string.names__helper__missingFirst)

/** "Swedish", or "We're not sure" for the names without a known language. */
@Composable
internal fun labelOf(language: ListedLanguage): String = language.label ?: stringResource(Res.string.names__list__notSure)

/** Picks the language of the page; a press closes the window. @param picked the one in use, or null for any. */
@Composable
internal fun LanguageOfNamesWindow(languages: List<ListedLanguage>, picked: String?, onClose: () -> Unit, onPick: (String?) -> Unit) {
    val any = stringResource(Res.string.names__list__anyLanguage)
    WindowPage(stringResource(Res.string.names__list__byLanguage), onClose) {
        LanguageSearch(languages) { shown, isWhole ->
            val choices: List<ListedLanguage?> = if (isWhole) listOf(null) + shown else shown
            ChoiceRows(choices, choices.firstOrNull { it?.slug == picked }, nameOf = { if (it == null) any else labelOf(it) }) { onPick(it?.slug) }
        }
    }
}

/**
 * A field that leaves only the languages that match, at once.
 *
 * @param rows draws them; isWhole is true while nothing is typed, when "Any language" stands first.
 */
@Composable
private fun LanguageSearch(languages: List<ListedLanguage>, rows: @Composable (shown: List<ListedLanguage>, isWhole: Boolean) -> Unit) {
    var typed by rememberSaveable { mutableStateOf("") }
    val label = stringResource(Res.string.names__list__findLanguage)
    FieldBox(
        typed,
        onValueChange = { typed = it },
        label,
        Modifier.padding(bottom = GhemotocSpace.tiny),
        placeholder = label,
        leading = { AppIcon(GhemotocIcons.Search, spokenName = null, tint = GhemotocTokens.colors.meta) },
    )
    val shown = remember(languages, typed) { languagesLike(languages, typed) { languageName(it, it) } }
    when {
        shown.isEmpty() -> HintLine(stringResource(Res.string.names__list__noLanguage))
        else -> rows(shown, typed.isBlank())
    }
    SaidAfterPress(if (typed.isBlank()) null else pluralStringResource(Res.plurals.names__list__languagesFound, shown.size, shown.size))
}
