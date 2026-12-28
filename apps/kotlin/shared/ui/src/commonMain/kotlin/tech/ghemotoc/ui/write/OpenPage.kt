/*
 * Which chapter stands beside the list of stories, and what that page keeps while it is open
 * (S1-E16-33).
 * Who calls it: WritePanes.
 * What it calls next: AppRoute, whose key is saved while the tablet turns or the app is closed in
 * the background.
 */
package tech.ghemotoc.ui.write

import androidx.compose.runtime.Composable
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelStore
import androidx.lifecycle.ViewModelStoreOwner
import tech.ghemotoc.data.MyStory
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute

/** The page beside the list: a chapter, or the chapters of a story that has none yet. */
class OpenPage internal constructor(private val savedKey: MutableState<String?>) {
    /** The page, or null until the stories are there. */
    val route: AppRoute? get() = savedKey.value?.let(AppRoute::fromKey)

    /** Puts [route] beside the list; null for none. */
    fun show(route: AppRoute?) {
        savedKey.value = route?.key
    }
}

/** The open page. @param first the one to begin with, or null to wait for the stories. */
@Composable
internal fun rememberOpenPage(first: AppRoute?): OpenPage {
    val savedKey = rememberSaveable { mutableStateOf(first?.key) }
    return remember(savedKey) { OpenPage(savedKey) }
}

/** What a story opens: its newest draft, else its last chapter, else the page that adds the first one. */
fun pageOf(story: MyStory): AppRoute {
    val chapter = story.latestDraft ?: story.chapters.lastOrNull()
    return if (chapter == null) AppRoute.StoryChapters(story.slug) else AppRoute.ChapterEditor(chapter.code)
}

/** What stands beside the list at first: the draft to go on with, else the first story. Null while there is nothing to write in. */
fun firstPageOf(content: WriteContent): AppRoute? {
    if (content.off != null) return null
    val draft = content.lastDraft?.second
    return if (draft != null) AppRoute.ChapterEditor(draft.code) else content.stories.firstOrNull()?.let(::pageOf)
}

/** The story [route] belongs to, or null when the list doesn't have it. */
fun WriteContent.storyOf(route: AppRoute): MyStory? = when (route) {
    is AppRoute.ChapterEditor -> stories.firstOrNull { story -> story.chapters.any { it.code == route.chapterCode } }
    is AppRoute.StoryChapters -> stories.firstOrNull { it.slug == route.storySlug }
    else -> null
}

/** Opens a chapter beside the list; every other page opens on top, as [outside] does it. */
internal class BesideNavigator(private val outside: AppNavigator, private val page: OpenPage) : AppNavigator {
    override fun open(route: AppRoute) = if (route is AppRoute.ChapterEditor) page.show(route) else outside.open(route)

    override fun back() = outside.back()
}

/**
 * Gives each page beside the list models of its own, and clears them when another page takes its
 * place. Without this every chapter opened in a sitting would stay open behind the last one.
 */
class OpenPageModels : ViewModel() {
    private val owners = mutableMapOf<String, ViewModelStoreOwner>()

    /** The place where the page called [key] keeps its models. */
    fun ownerOf(key: String): ViewModelStoreOwner = owners.getOrPut(key) {
        object : ViewModelStoreOwner {
            override val viewModelStore = ViewModelStore()
        }
    }

    /** Closes every page but [key]. The editor saves its text as it closes. */
    fun keepOnly(key: String) {
        val closed = owners.keys - key
        closed.forEach { owners.remove(it)?.viewModelStore?.clear() }
    }

    override fun onCleared() = owners.values.forEach { it.viewModelStore.clear() }
}
