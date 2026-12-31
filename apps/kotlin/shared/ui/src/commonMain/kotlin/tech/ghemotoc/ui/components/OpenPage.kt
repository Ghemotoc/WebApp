/*
 * Which page stands beside a list, and what that page keeps while it is open (S1-E16-33, S1-E16-34).
 * Who calls it: WritePanes for the stories and InboxPanes for the chats.
 * What it calls next: AppRoute, whose key is saved while the tablet turns or the app is closed in
 * the background.
 */
package tech.ghemotoc.ui.components

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelStore
import androidx.lifecycle.ViewModelStoreOwner
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.viewmodel.compose.LocalViewModelStoreOwner
import androidx.lifecycle.viewmodel.compose.viewModel
import tech.ghemotoc.ui.navigation.AppNavigator
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator

/** Where the models are kept while no page is open. */
private const val NOTHING_OPEN = "nothing"

/** The page beside the list, such as a chapter or a chat. */
class OpenPage internal constructor(private val savedKey: MutableState<String?>) {
    /** The page, or null while nothing is open. */
    val route: AppRoute? get() = savedKey.value?.let(AppRoute::fromKey)

    /** Puts [route] beside the list; null for none. */
    fun show(route: AppRoute?) {
        savedKey.value = route?.key
    }
}

/** The open page. @param first the one to begin with, or null for none yet. */
@Composable
internal fun rememberOpenPage(first: AppRoute?): OpenPage {
    val savedKey = rememberSaveable { mutableStateOf(first?.key) }
    return remember(savedKey) { OpenPage(savedKey) }
}

/**
 * Opens the pages [isBeside] knows beside the list; every other one opens on top, as [outside] does it.
 */
internal class BesideNavigator(
    private val outside: AppNavigator,
    private val page: OpenPage,
    private val isBeside: (AppRoute) -> Boolean,
) : AppNavigator {
    override fun open(route: AppRoute) = if (isBeside(route)) page.show(route) else outside.open(route)

    override fun back() = outside.back()
}

/**
 * Draws the page beside the list with a cursor, a scroll and models of its own.
 *
 * @param route the page, or null while nothing is open.
 * @param modelsName tells the lists of the app apart.
 * @param isBeside the pages that take this one's place instead of opening on top.
 * @param content draws the page, or what stands there while nothing is open.
 */
@Composable
internal fun BesideList(
    route: AppRoute?,
    page: OpenPage,
    modelsName: String,
    isBeside: (AppRoute) -> Boolean,
    content: @Composable () -> Unit,
) {
    val outside = LocalAppNavigator.current
    val models = viewModel(key = modelsName) { OpenPageModels() }
    key(route) {
        CompositionLocalProvider(
            LocalViewModelStoreOwner provides remember { models.ownerOf(route?.key ?: NOTHING_OPEN) },
            LocalAppNavigator provides remember(outside, page) { BesideNavigator(outside, page, isBeside) },
            content = content,
        )
    }
    LaunchedEffect(route) { models.keepOnly(route?.key) }
}

/**
 * The window became too narrow for both, such as an upright tablet: the open page stays in front, and
 * Back shows the list.
 *
 * @param isShown false while the page isn't beside the list for another reason.
 */
@Composable
internal fun OpenAloneWhenNarrow(hasRoom: Boolean, page: OpenPage, isShown: Boolean = true) {
    val navigator = LocalAppNavigator.current
    var stoodBeside by rememberSaveable { mutableStateOf(false) }
    // Only while the list's page is in front: another page may have opened on top of it.
    LifecycleResumeEffect(hasRoom, isShown, page.route) {
        val route = page.route
        if (!hasRoom && stoodBeside && route != null) navigator.open(route)
        stoodBeside = hasRoom && isShown && route != null
        onPauseOrDispose { }
    }
}

/**
 * Gives each page beside the list models of its own, and clears them when another page takes its
 * place. Without this every page opened in a sitting would stay open behind the last one.
 */
class OpenPageModels : ViewModel() {
    private val owners = mutableMapOf<String, ViewModelStoreOwner>()

    /** The place where the page called [key] keeps its models. */
    fun ownerOf(key: String): ViewModelStoreOwner = owners.getOrPut(key) {
        object : ViewModelStoreOwner {
            override val viewModelStore = ViewModelStore()
        }
    }

    /** Closes every page but [key]; null closes them all. What it typed is kept as it closes. */
    fun keepOnly(key: String?) {
        val closed = owners.keys.filter { it != key }
        closed.forEach { owners.remove(it)?.viewModelStore?.clear() }
    }

    override fun onCleared() = owners.values.forEach { it.viewModelStore.clear() }
}
