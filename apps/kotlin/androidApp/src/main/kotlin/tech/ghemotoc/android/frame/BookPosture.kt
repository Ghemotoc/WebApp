/*
 * A foldable phone held half open like a book: the list stands on the left of the fold, the page of the
 * row that was opened on the right (S1-E16-39).
 * Who calls it: PhoneFrame, around each of its screens.
 * What it calls next: Android's window library for the posture; BookSides in :shared:ui, which draws both
 * sides; holdsBeside(), which says which page belongs beside which list.
 *
 * How the back stack stays right: beside a list the open page is not on the stack, the list is. Bending
 * the phone takes the page off the stack and puts it beside its list; opening the phone flat puts it back
 * on top. What a person typed is kept by the page itself, as when it closes for another reason.
 */
package tech.ghemotoc.android.frame

import android.app.Activity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.LocalActivity
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.navigation.NavBackStackEntry
import androidx.navigation.NavHostController
import androidx.window.layout.FoldingFeature
import androidx.window.layout.WindowInfoTracker
import androidx.window.layout.WindowLayoutInfo
import tech.ghemotoc.ui.components.BookSides
import tech.ghemotoc.ui.components.Fold
import tech.ghemotoc.ui.components.OpenPage
import tech.ghemotoc.ui.components.rememberOpenPage
import tech.ghemotoc.ui.components.windowSize
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.LocalSideMenu
import tech.ghemotoc.ui.navigation.MenuPage
import tech.ghemotoc.ui.navigation.MenuPageRoot
import tech.ghemotoc.ui.navigation.RouteScreen
import tech.ghemotoc.ui.navigation.holdsBeside
import tech.ghemotoc.ui.theme.GhemotocFixed

/** Where a list finds the page that was on top of it when the phone was bent. */
private const val PAGE_FROM_TOP = "page-from-top"

/** Where the phone folds while it is half open like a book; null for every other phone, tablet and posture. */
val LocalFold = compositionLocalOf<Fold?> { null }

/** The fold now; it changes as the phone is bent. */
@Composable
internal fun currentFold(): Fold? {
    val activity: Activity = LocalActivity.current ?: return null
    val density = LocalDensity.current
    val layout by produceState<WindowLayoutInfo?>(null, activity) {
        WindowInfoTracker.getOrCreate(activity).windowLayoutInfo(activity).collect { value = it }
    }
    val hinge = layout?.displayFeatures?.filterIsInstance<FoldingFeature>()?.firstOrNull() ?: return null
    return foldOf(hinge, windowSize().width, density)
}

/**
 * The fold as the screens use it.
 *
 * @param windowWidth the whole window; a side too narrow for a phone's page gives no fold.
 * @return null unless the phone is half open and its fold goes from top to bottom.
 */
internal fun foldOf(hinge: FoldingFeature, windowWidth: Dp, density: Density): Fold? {
    if (hinge.state != FoldingFeature.State.HALF_OPENED || hinge.orientation != FoldingFeature.Orientation.VERTICAL) return null
    val fold = with(density) { Fold(hinge.bounds.left.toDp(), hinge.bounds.right.toDp()) }
    val hasRoom = fold.start >= GhemotocFixed.bookSideFromWidth && windowWidth - fold.end >= GhemotocFixed.bookSideFromWidth
    return fold.takeIf { hasRoom }
}

/** One screen of the frame, with its open row beside it on a half-open phone. @param route null for a page's first screen. */
@Composable
internal fun ScreenOrSides(entry: NavBackStackEntry, menuPage: MenuPage, route: AppRoute?) {
    val fold = LocalFold.current
    val page = rememberOpenPage(first = null)
    val isBeside = remember(menuPage, route) {
        { other: AppRoute -> route?.holdsBeside(other) ?: menuPage.holdsBeside(other) }
    }
    TakePageFromTop(entry, page)
    PutPageOnTop(isHalfOpen = fold != null, page)
    BackHandler(enabled = fold != null && page.route != null) { page.show(null) }
    BookSides(fold, page, isBeside, openPage = { RouteScreen(it) }) {
        if (route == null) MenuPageRoot(menuPage, LocalSideMenu.current.hasEveryPage) else RouteScreen(route)
    }
}

/** The phone was bent with a page on top of this list: it opens beside it. */
@Composable
private fun TakePageFromTop(entry: NavBackStackEntry, page: OpenPage) {
    LaunchedEffect(entry) {
        entry.savedStateHandle.getStateFlow<String?>(PAGE_FROM_TOP, null).collect { key ->
            if (key == null) return@collect
            page.show(AppRoute.fromKey(key))
            entry.savedStateHandle[PAGE_FROM_TOP] = null
        }
    }
}

/** The phone was opened flat: the page beside the list stays in front, and Back shows the list. */
@Composable
private fun PutPageOnTop(isHalfOpen: Boolean, page: OpenPage) {
    val navigator = LocalAppNavigator.current
    // Only while the list is in front: another page may have opened on top of it.
    LifecycleResumeEffect(isHalfOpen, navigator) {
        val open = page.route
        if (!isHalfOpen && open != null) {
            navigator.open(open)
            page.show(null)
        }
        onPauseOrDispose { }
    }
}

/** The phone is bent while a page is on top of its list: the page goes beside the list. */
@Composable
internal fun PutOpenPageBesideItsList(navController: NavHostController, top: NavBackStackEntry?) {
    val isHalfOpen = LocalFold.current != null
    // Only the bending does it: a page opened on purpose while half open stays as it is.
    var wasHalfOpen by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(isHalfOpen, top) {
        if (top == null) return@LaunchedEffect
        val wasBentNow = isHalfOpen && !wasHalfOpen
        wasHalfOpen = isHalfOpen
        if (!wasBentNow) return@LaunchedEffect
        val open = top.shownRoute ?: return@LaunchedEffect
        val list = navController.previousBackStackEntry ?: return@LaunchedEffect
        if (!list.holdsBeside(open)) return@LaunchedEffect
        list.savedStateHandle[PAGE_FROM_TOP] = open.key
        navController.popBackStack()
    }
}

/** The shared screen an entry shows, or null for a page's first screen. */
private val NavBackStackEntry.shownRoute: AppRoute?
    get() = arguments?.getString(ROUTE_KEY_ARGUMENT)?.let(AppRoute::fromKey)

/** Whether the screen in this entry is a list that [page] stands beside. */
private fun NavBackStackEntry.holdsBeside(page: AppRoute): Boolean =
    shownRoute?.holdsBeside(page) ?: (pageForScreen(destination.route)?.holdsBeside(page) == true)
