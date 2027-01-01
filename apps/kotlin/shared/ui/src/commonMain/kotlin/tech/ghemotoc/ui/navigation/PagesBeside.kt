/*
 * Which page stands beside which list on a foldable phone that is half open, like a book (S1-E16-39,
 * boards A01, A11, B22, C01, D01, E12, E22, F03, G04 and X32).
 * Who calls it: the Android frame (BookPosture.kt).
 * What it calls next: nothing.
 *
 * Only a list with one of its own rows open beside it is drawn on two sides (Sasha's rules, 23 Dec
 * 2026). A page that isn't here opens alone, as when the phone lies flat.
 */
package tech.ghemotoc.ui.navigation

import tech.ghemotoc.ui.atlas.AtlasPage

/** Whether [page] stands beside the first screen of this menu page. */
fun MenuPage.holdsBeside(page: AppRoute): Boolean = when (this) {
    MenuPage.Home, MenuPage.Library -> page is AppRoute.Story
    MenuPage.Write -> page is AppRoute.StoryChapters
    MenuPage.Search -> AppRoute.Search.holdsBeside(page)
    MenuPage.Inbox -> AppRoute.Inbox.holdsBeside(page)
    MenuPage.Together -> AppRoute.Together.holdsBeside(page)
    // The member's own page is no list.
    MenuPage.Profile -> false
}

/** Whether [page] stands beside this list. */
fun AppRoute.holdsBeside(page: AppRoute): Boolean = when (this) {
    is AppRoute.StoryContents -> page is AppRoute.Chapter && page.storySlug == storySlug
    AppRoute.Inbox -> page is AppRoute.Chat || page == AppRoute.MessageRequests
    AppRoute.MessageRequests -> page is AppRoute.Chat
    AppRoute.Guides -> page is AppRoute.Guide
    AppRoute.Settings -> page is AppRoute.SettingsPart
    is AppRoute.HelpTopic -> page is AppRoute.HelpPage
    AppRoute.Certificates -> page is AppRoute.Certificate
    is AppRoute.Atlas -> this.page == AtlasPage.Characters && page is AppRoute.Atlas && page.page == AtlasPage.Character
    else -> (isStoryList && page is AppRoute.Story) || (isThreadList && page is AppRoute.Thread)
}

/** True for a page whose rows are stories. */
private val AppRoute.isStoryList: Boolean
    get() = when (this) {
        AppRoute.Browse, AppRoute.Classics, AppRoute.Search, AppRoute.Following -> true
        is AppRoute.StoryList, is AppRoute.Shelf, is AppRoute.LibraryList, is AppRoute.ClassStories, is AppRoute.WriterShelves -> true
        else -> false
    }

/** True for a page whose rows are threads. */
private val AppRoute.isThreadList: Boolean
    get() = when (this) {
        AppRoute.Together, AppRoute.Search -> true
        is AppRoute.Forum, is AppRoute.ForumSearch, is AppRoute.Space -> true
        else -> false
    }

/** Whether both lead to the same page: a thread is the same whichever post it opens at. */
internal fun AppRoute.isSamePageAs(other: AppRoute): Boolean =
    if (this is AppRoute.Thread && other is AppRoute.Thread) number == other.number else this == other
