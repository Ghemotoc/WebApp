/*
 * Help center: search, topics and questions, a topic's pages, and one page (S1-E16-22; boards J25
 * and J26; on the website stories S1-E11-12 and CMS-4).
 * Who calls it: SettingsPartScreen and RouteScreen.
 * What it calls next: HelpRepository, whose one answer the three pages share.
 */
package tech.ghemotoc.ui.help

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Instant
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.HelpContent
import tech.ghemotoc.data.HelpPage
import tech.ghemotoc.data.HelpQuestion
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.LibraryPage
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.pagetext.OpenPageModel
import tech.ghemotoc.ui.pagetext.PageMarkdown
import tech.ghemotoc.ui.pagetext.brandedMarkdown
import tech.ghemotoc.ui.pagetext.brandedWords
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHelp__helpCenter
import tech.ghemotoc.ui.resources.appHelp__topics
import tech.ghemotoc.ui.resources.common__website__help__notFound
import tech.ghemotoc.ui.resources.common__website__help__notFoundHeading
import tech.ghemotoc.ui.resources.common__website__help__questions
import tech.ghemotoc.ui.resources.common__website__help__searchLabel
import tech.ghemotoc.ui.resources.common__website__help__searchResults
import tech.ghemotoc.ui.resources.common__website__help__searchResults_zero
import tech.ghemotoc.ui.resources.reading__storyPage__updated
import tech.ghemotoc.ui.resources.search__form__clearLabel
import tech.ghemotoc.ui.search.SearchRow
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.settings.SettingsSkeleton
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The model of Help in the app's language; the repository keeps the answer between the pages. */
@Composable
private fun helpModel(): OpenPageModel<HelpContent> {
    val help = LocalGhemotocBackend.current.help
    val language = interfaceLanguage()
    return viewModel(key = "help-$language") { OpenPageModel { isFresh -> help.read(language, isFresh) } }
}

/** One page of Help: its name, then what [content] draws from everything Help holds. */
@Composable
private fun HelpFrame(title: String, modifier: Modifier, content: @Composable ColumnScope.(HelpContent) -> Unit) {
    val model = helpModel()
    val state by model.state.collectAsStateWithLifecycle()
    SettingsFrame(title, modifier) {
        LibraryPage(state, title, model::tryAgain, { SettingsSkeleton() }) { help ->
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) { content(help) }
        }
        AskForHelpButton()
    }
}

/** Search, the topics and the questions. @param modifier size and padding from the frame. */
@Composable
internal fun HelpCenterScreen(modifier: Modifier) {
    var typed by rememberSaveable { mutableStateOf("") }
    // What the results are for. It follows the field only on Search (S1-E5-28; Robert, 25 Dec 2026).
    var searched by rememberSaveable { mutableStateOf("") }
    val navigator = LocalAppNavigator.current
    HelpFrame(stringResource(Res.string.appHelp__helpCenter), modifier) { help ->
        SearchHelp(
            typed,
            onType = {
                typed = it
                // An emptied field brings the topics back.
                if (it.isEmpty()) searched = ""
            },
            onSearch = { searched = typed.trim() },
        )
        if (searched.isEmpty()) {
            SettingsGroup(stringResource(Res.string.appHelp__topics)) {
                help.topics.keys.forEach { topic -> row { SettingRow(topic, { navigator.open(AppRoute.HelpTopic(topic)) }) } }
            }
            Questions(help.questions)
        } else {
            Results(help.matching(searched))
        }
    }
}

/** The search field; the keyboard goes once a search starts, so the results have the page. */
@Composable
private fun SearchHelp(typed: String, onType: (String) -> Unit, onSearch: () -> Unit) {
    val focus = LocalFocusManager.current
    val label = stringResource(Res.string.common__website__help__searchLabel)
    val search = {
        onSearch()
        if (typed.isNotBlank()) focus.clearFocus()
    }
    SearchRow(typed, search) {
        FieldBox(
            typed,
            onType,
            label,
            typing = FieldTyping(KeyboardOptions(imeAction = ImeAction.Search), onKeyboardDone = search),
            placeholder = label,
            leading = {
                Icon(GhemotocIcons.Search, contentDescription = null, Modifier.size(GhemotocSize.icon), tint = GhemotocTokens.colors.meta)
            },
            trailing = if (typed.isEmpty()) {
                null
            } else {
                { IconButton(GhemotocIcons.Close, stringResource(Res.string.search__form__clearLabel), { onType("") }) }
            },
        )
    }
}

/** What the search found; how many is read out, because the list changes under the field. */
@Composable
private fun Results(found: HelpContent) {
    val count = found.pages.size + found.questions.size
    val words = if (count == 0) {
        stringResource(Res.string.common__website__help__searchResults_zero)
    } else {
        pluralStringResource(Res.plurals.common__website__help__searchResults, count, count.toString())
    }
    HintLine(words, Modifier.semantics { liveRegion = LiveRegionMode.Polite })
    if (found.pages.isNotEmpty()) PageRows(found.pages)
    Questions(found.questions)
}

/** A row for each page. */
@Composable
private fun PageRows(pages: List<HelpPage>) {
    val navigator = LocalAppNavigator.current
    SettingsGroup {
        pages.forEach { page -> row { HelpPageRow(brandedWords(page.title), AppRoute.HelpPage(page.key)) } }
    }
}

/** A row for each question; its answer opens as a page. */
@Composable
private fun Questions(questions: List<HelpQuestion>) {
    if (questions.isEmpty()) return
    val navigator = LocalAppNavigator.current
    SettingsGroup(stringResource(Res.string.common__website__help__questions)) {
        questions.forEach { question ->
            row { HelpPageRow(brandedWords(question.question), AppRoute.HelpPage(question.key)) }
        }
    }
}

/** The pages of one topic. @param topic its name, as staff wrote it. */
@Composable
internal fun HelpTopicScreen(topic: String, modifier: Modifier) {
    HelpFrame(topic, modifier) { help -> PageRows(help.topics[topic].orEmpty()) }
}

/** One help page or one answered question. @param entryKey its name in the CMS. */
@Composable
internal fun HelpPageScreen(entryKey: String, modifier: Modifier) {
    HelpFrame(stringResource(Res.string.appHelp__helpCenter), modifier) { help ->
        val page = help.pages.firstOrNull { it.key == entryKey }
        val question = help.questions.firstOrNull { it.key == entryKey }
        when {
            page != null -> HelpText(page.title, page.body, page.language, page.updated)
            question != null -> HelpText(question.question, question.answer, question.language, updated = null)
            else -> StartMessage(
                stringResource(Res.string.common__website__help__notFoundHeading),
                stringResource(Res.string.common__website__help__notFound),
            )
        }
    }
}

/** The title and the date in the middle, then the text. */
@Composable
private fun HelpText(title: String, body: String, language: String, updated: String?) {
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        Text(
            brandedWords(title),
            Modifier.fillMaxWidth().semantics { heading() },
            style = GhemotocText.titlePage,
            color = GhemotocTokens.colors.heading,
            textAlign = TextAlign.Center,
        )
        updated?.let { Instant.parseOrNull(it) }?.let { moment ->
            Text(
                stringResource(Res.string.reading__storyPage__updated, longDate(moment)),
                Modifier.fillMaxWidth(),
                style = GhemotocText.meta,
                color = GhemotocTokens.colors.meta,
                textAlign = TextAlign.Center,
            )
        }
    }
    PageMarkdown(brandedMarkdown(body), language)
}

/** A page or a question of the help, by its name. */
@Composable
private fun HelpPageRow(name: String, route: AppRoute.HelpPage) {
    val navigator = LocalAppNavigator.current
    RowTo(route) { SettingRow(name, { navigator.open(route) }) }
}
