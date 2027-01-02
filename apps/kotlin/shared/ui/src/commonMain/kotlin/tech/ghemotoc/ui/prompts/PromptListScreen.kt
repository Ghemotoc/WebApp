/*
 * The prompts of a kind or of one of its topics (S1-E16-83; boards D34 and D34b; the website's /prompts/stories
 * and /prompts/stories/fantasy).
 * Who calls it: RouteScreen for the route PromptList, from "See more" and from a prompt's own page.
 * What it calls next: PromptListViewModel and PromptRow.
 *
 * Any kind shows the first 24, as on the website; a topic shows every prompt it has.
 */
package tech.ghemotoc.ui.prompts

import androidx.compose.foundation.layout.Column
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.map
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.pageRows
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.prompts__helper__anyKind
import tech.ghemotoc.ui.resources.prompts__topic__line
import tech.ghemotoc.ui.resources.prompts__topic__topics
import tech.ghemotoc.ui.state.PageLoader
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps the list and the topic that is picked. */
internal class PromptListViewModel(backend: GhemotocBackend, language: String, private val kind: WritingKind, first: String?) : ViewModel() {
    private val library = PromptLibraryRepository(backend.calls, language)
    private val picked = MutableStateFlow(first)

    /** The list; empty when the language has no such prompts. */
    val loader = PageLoader(viewModelScope, backend.session.signInState) { library.list(kind, picked.value).map { it ?: LibraryList() } }

    /** The topic, or null for any. */
    val pickedTopic: StateFlow<String?> = picked.asStateFlow()

    /** Shows another topic's prompts. */
    fun pick(topic: String?) {
        if (topic == picked.value) return
        picked.value = topic
        loader.tryAgain()
    }
}

/** The page. @param topic the topic it opens on, or null for any. */
@Composable
fun PromptListScreen(kind: WritingKind, topic: String?, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "prompt-list-${kind.key}-$topic-$language") { PromptListViewModel(backend, language, kind, topic) }
    val state by model.loader.state.collectAsStateWithLifecycle()
    val picked by model.pickedTopic.collectAsStateWithLifecycle()
    val title = picked?.let { topicHeading(kind, it) }.orEmpty().ifEmpty { kindTitle(kind) }
    ListPage(modifier, bar = { ScreenTopBar(title) }) {
        ListPageState(state, title, model.loader::tryAgain, { RowsSkeleton() }) { list ->
            PageList {
                item(key = "top") { PageSection(top = GhemotocSpace.small) { TopOfList(kind, list, picked, model::pick) } }
                pageRows(list.prompts, key = { it.number }) { PromptRow(it) }
            }
        }
    }
}

/** A line, and the topic in use. */
@Composable
private fun TopOfList(kind: WritingKind, list: LibraryList, topic: String?, onPick: (String?) -> Unit) {
    var picksTopic by rememberSaveable { mutableStateOf(false) }
    val anyKind = stringResource(Res.string.prompts__helper__anyKind)
    val nameOf: @Composable (String?) -> String = { if (it == null) anyKind else topicLabel(kind, it) }
    Column {
        Text(stringResource(Res.string.prompts__topic__line), style = GhemotocText.body, color = GhemotocTokens.colors.body)
        SettingRow(stringResource(Res.string.prompts__topic__topics), { picksTopic = true }, value = nameOf(topic))
    }
    if (picksTopic) {
        WindowPage(stringResource(Res.string.prompts__topic__topics), onClose = { picksTopic = false }) {
            ChoiceRows(listOf(null) + list.topics.topicsOf(kind), topic, nameOf) {
                picksTopic = false
                onPick(it)
            }
        }
    }
}
