/*
 * Names for characters (S1-E16-83; boards D36 to D37b; the website's /character-names): a name by chance, more names,
 * and the names of one language by letter.
 * Who calls it: RouteScreen for the route CharacterNames, from the Write tab and from a new character.
 * What it calls next: NamesViewModel, PickCard, NameRow, and the windows in this folder.
 *
 * Tips, questions and closing words stay on the website (Sasha, 2 Jan 2027). First and last names never show
 * together (LEGAL, 1 Jan 2027).
 */
package tech.ghemotoc.ui.names

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.NameLanguage
import tech.ghemotoc.data.NamesKind
import tech.ghemotoc.data.NamesPage
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.PickCard
import tech.ghemotoc.ui.components.PickLinks
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SaidAfterPress
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.TabsRow
import tech.ghemotoc.ui.components.hasSideMenu
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appDownload__checkConnection
import tech.ghemotoc.ui.resources.appWrite__characterNames
import tech.ghemotoc.ui.resources.names__card__announced
import tech.ghemotoc.ui.resources.names__card__label
import tech.ghemotoc.ui.resources.names__card__surprise
import tech.ghemotoc.ui.resources.names__helper__again
import tech.ghemotoc.ui.resources.names__helper__title
import tech.ghemotoc.ui.resources.names__kind__first
import tech.ghemotoc.ui.resources.names__kind__last
import tech.ghemotoc.ui.resources.names__letters__lastTitle
import tech.ghemotoc.ui.resources.names__letters__title
import tech.ghemotoc.ui.resources.names__list__anyLanguage
import tech.ghemotoc.ui.resources.names__list__languageLabel
import tech.ghemotoc.ui.resources.names__list__lastTitle
import tech.ghemotoc.ui.resources.names__list__noMeaningNote
import tech.ghemotoc.ui.resources.names__list__notSure
import tech.ghemotoc.ui.resources.names__list__showNew
import tech.ghemotoc.ui.resources.names__list__title
import tech.ghemotoc.ui.resources.names__list__titlePlain
import tech.ghemotoc.ui.resources.names__search__label
import tech.ghemotoc.ui.resources.names__use__button
import tech.ghemotoc.ui.resources.names__use__buttonLabel
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How many names the list shows on a phone, and on a tablet. */
private const val NAMES_ON_PHONE = 3
private const val NAMES_ON_TABLET = 6

/** The page. @param languageSlug the language it opens on, or null for any. */
@Composable
fun CharacterNamesScreen(kind: NamesKind, languageSlug: String?, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "names-${kind.key}-$languageSlug-$language") { NamesViewModel(backend, language, NamesPlace(kind, languageSlug)) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val title = stringResource(Res.string.appWrite__characterNames)
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, model.loader::tryAgain, { RowsSkeleton() }) { page -> Names(page, model) }
    }
}

/** The parts under each other. */
@Composable
private fun Names(page: NamesPage, model: NamesViewModel) {
    val place by model.place.collectAsStateWithLifecycle()
    val news by model.news.collectAsStateWithLifecycle()
    val useName = rememberUseName()
    val shown = (news.names ?: page.names).take(if (hasSideMenu(windowSize())) NAMES_ON_TABLET else NAMES_ON_PHONE)
    PageList {
        if (page.hasLastNames) item(key = "tabs") { PageSection(top = GhemotocSpace.small) { KindTabs(place, page, model::show) } }
        item(key = "card") { PageSection(top = GhemotocSpace.medium) { NameCard(page, news, model, useName) } }
        item(key = "title") { PageSection(top = GhemotocSpace.large) { ListTop(page, place, model::show) } }
        // The place in the list is part of the key: two names of a language can be written alike.
        pageRows(shown.withIndex().toList(), key = { "name-${it.index}" }) { (_, name) ->
            NameRow(name, showsLanguages = page.language == null, useName)
        }
        item(key = "new") { PageSection(top = GhemotocSpace.medium) { NewNamesButton(page, news, model::showNewNames) } }
        ofTheLanguage(page, place.kind, useName)
    }
}

/** First names and last names; each changes the whole page. The language stays where it has both. */
@Composable
private fun KindTabs(place: NamesPlace, page: NamesPage, show: (NamesPlace) -> Unit) {
    val names = listOf(stringResource(Res.string.names__kind__first), stringResource(Res.string.names__kind__last))
    TabsRow(names, place.kind.ordinal, onPick = { index ->
        show(NamesPlace(NamesKind.entries[index], place.languageSlug.takeIf { page.hasOtherKind }))
    })
}

/** The name by chance, and the questions that bring one. */
@Composable
private fun NameCard(page: NamesPage, news: NewNames, model: NamesViewModel, useName: (String) -> Unit) {
    val place by model.place.collectAsStateWithLifecycle()
    var asks by rememberSaveable { mutableStateOf(false) }
    val name = news.card ?: page.card
    val links = PickLinks(
        stringResource(Res.string.names__card__surprise),
        model::surprise,
        stringResource(if (news.wish != null) Res.string.names__helper__again else Res.string.names__helper__title),
        { asks = true },
        news.cardFailed,
    )
    val useWords = stringResource(Res.string.names__use__button)
    val useSpoken = stringResource(Res.string.names__use__buttonLabel, name.name)
    val button = @Composable { MainButton(useWords, { useName(name.name) }, spokenText = useSpoken) }
    PickCard(stringResource(Res.string.names__card__label), links, button) {
        val colors = GhemotocTokens.colors
        Text(name.name, style = GhemotocText.characterName.inLanguage(name.spokenLanguage), color = colors.heading)
        meaningOf(name)?.let { Text(it, Modifier.padding(top = GhemotocSpace.small), style = meaningStyle(name), color = colors.body) }
        // On a language's own page a name is that language's, also when others use it too.
        val origin = page.language?.one(place.kind)?.takeIf { news.wish == null } ?: originOf(name, place.kind)
        if (origin.isNotEmpty()) Text(origin, Modifier.padding(top = GhemotocSpace.tiny), style = GhemotocText.meta, color = colors.meta)
    }
    SaidAfterPress(news.card?.let { stringResource(Res.string.names__card__announced, it.name) })
    if (asks) NameHelp(page, place, model, onClose = { asks = false })
}

/** The list's name, the language in use and the way to the search. */
@Composable
private fun ListTop(page: NamesPage, place: NamesPlace, show: (NamesPlace) -> Unit) {
    val navigator = LocalAppNavigator.current
    var picksLanguage by rememberSaveable { mutableStateOf(false) }
    val title = page.language?.many(place.kind) ?: listTitle(place.kind, page.hasMeanings)
    val current = when {
        page.language == null -> stringResource(Res.string.names__list__anyLanguage)
        else -> page.language?.label ?: stringResource(Res.string.names__list__notSure)
    }
    val spoken = stringResource(Res.string.names__list__languageLabel, current)
    Column {
        SectionTitle(title)
        SettingRow(current, { picksLanguage = true }, Modifier.semantics { contentDescription = spoken })
        // A search needs meanings; last names have none yet.
        if (page.hasMeanings) {
            SettingRow(stringResource(Res.string.names__search__label), { navigator.open(AppRoute.NameSearch(place.kind, place.languageSlug)) })
        }
    }
    if (picksLanguage) {
        LanguageOfNamesWindow(page.languages, place.languageSlug, onClose = { picksLanguage = false }) { slug ->
            picksLanguage = false
            show(place.copy(languageSlug = slug))
        }
    }
}

/** "Names and meanings", or plain words while no name has a meaning. */
@Composable
private fun listTitle(kind: NamesKind, hasMeanings: Boolean): String = stringResource(
    when {
        kind == NamesKind.Last -> if (hasMeanings) Res.string.names__list__lastTitle else Res.string.names__kind__last
        else -> if (hasMeanings) Res.string.names__list__title else Res.string.names__list__titlePlain
    },
)

/** The button under the names, and why some have no meaning. */
@Composable
private fun NewNamesButton(page: NamesPage, news: NewNames, onPress: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        ButtonGroup(fillsColumn = true) { QuietButton(stringResource(Res.string.names__list__showNew), onPress) }
        if (news.listFailed) ProblemLine(stringResource(Res.string.appDownload__checkConnection))
        if (page.hasMeanings) HintLine(stringResource(Res.string.names__list__noMeaningNote))
    }
}

/** The letters of the language that is picked, or its whole list when it is a short one. */
private fun LazyListScope.ofTheLanguage(page: NamesPage, kind: NamesKind, useName: (String) -> Unit) {
    val list = page.list ?: return
    if (list.letters.isNotEmpty()) {
        item(key = "letters") {
            val navigator = LocalAppNavigator.current
            PageSection(top = GhemotocSpace.section) {
                Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
                    SectionTitle(lettersTitle(list.language, kind))
                    LetterGrid(list.letters, kind) { navigator.open(AppRoute.NamesByLetter(kind, list.language.slug, it)) }
                }
            }
        }
        return
    }
    item(key = "space") { PageSection(top = GhemotocSpace.section) { SectionTitle(listTitle(kind, list.hasMeanings)) } }
    pageRows(list.names.withIndex().toList(), key = { "list-${it.index}" }) { (_, name) -> NameRow(name, showsLanguages = false, useName) }
}

/** "Swedish first names by letter". */
@Composable
private fun lettersTitle(language: NameLanguage, kind: NamesKind): String {
    val many = language.many(kind) ?: return stringResource(Res.string.names__list__notSure)
    return stringResource(if (kind == NamesKind.Last) Res.string.names__letters__lastTitle else Res.string.names__letters__title, many)
}
