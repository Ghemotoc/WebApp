/*
 * Draws the screen for a pushed route (APPS-ANDROID-2; agreed with APPS Apple, 17 Dec 2026).
 * Who calls it: the Android frame (one NavHost destination per route key) and the iPhone bridge
 * (one hosted view controller per pushed route).
 * What it calls next: each area's screen, as the area builders add them. Until then a route
 * draws an empty page; opening and going back already work on both phones.
 */
package tech.ghemotoc.ui.navigation

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import tech.ghemotoc.ui.authors.AuthorScreen
import tech.ghemotoc.ui.account.AccountClosingGate
import tech.ghemotoc.ui.account.noteBeingHere
import tech.ghemotoc.ui.agecheck.AgeCheckScreen
import tech.ghemotoc.ui.atlas.AtlasScreen
import tech.ghemotoc.ui.browse.BrowseScreen
import tech.ghemotoc.ui.browse.ClassicsScreen
import tech.ghemotoc.ui.browse.StoryListScreen
import tech.ghemotoc.ui.certificates.CertificateScreen
import tech.ghemotoc.ui.certificates.CertificatesScreen
import tech.ghemotoc.ui.classes.ClassStoriesScreen
import tech.ghemotoc.ui.classes.JoinClassScreen
import tech.ghemotoc.ui.comments.CommentedChapter
import tech.ghemotoc.ui.comments.CommentsScreen
import tech.ghemotoc.ui.decisions.DecisionScreen
import tech.ghemotoc.ui.decisions.SentReportScreen
import tech.ghemotoc.ui.finishaccount.FinishAccountScreen
import tech.ghemotoc.ui.firstchoices.FirstChoicesScreen
import tech.ghemotoc.ui.forums.ForumScreen
import tech.ghemotoc.ui.forums.ForumSearchScreen
import tech.ghemotoc.ui.forums.ThreadScreen
import tech.ghemotoc.ui.forums.TogetherScreen
import tech.ghemotoc.ui.guides.GuideScreen
import tech.ghemotoc.ui.guides.GuidesScreen
import tech.ghemotoc.ui.help.HelpPageScreen
import tech.ghemotoc.ui.help.HelpTopicScreen
import tech.ghemotoc.ui.help.SupportRequestScreen
import tech.ghemotoc.ui.history.ChapterHistoryScreen
import tech.ghemotoc.ui.inbox.InboxPage
import tech.ghemotoc.ui.inbox.InboxScreen
import tech.ghemotoc.ui.inbox.TeamMessageScreen
import tech.ghemotoc.ui.legal.LegalDocumentScreen
import tech.ghemotoc.ui.library.EditShelfScreen
import tech.ghemotoc.ui.library.FollowingScreen
import tech.ghemotoc.ui.library.LibraryListScreen
import tech.ghemotoc.ui.library.ReadingDaysScreen
import tech.ghemotoc.ui.library.ShelfScreen
import tech.ghemotoc.ui.names.CharacterNamesScreen
import tech.ghemotoc.ui.names.NameSearchScreen
import tech.ghemotoc.ui.names.NamesByLetterScreen
import tech.ghemotoc.ui.ownstory.LeaveWhenDeleted
import tech.ghemotoc.ui.ownstory.StorySettingsScreen
import tech.ghemotoc.ui.parentconsent.ParentConsentScreen
import tech.ghemotoc.ui.prompts.EarlierPromptsScreen
import tech.ghemotoc.ui.prompts.OnePromptScreen
import tech.ghemotoc.ui.prompts.PromptListScreen
import tech.ghemotoc.ui.prompts.PromptsScreen
import tech.ghemotoc.ui.reader.ReaderScreen
import tech.ghemotoc.ui.search.SearchScreen
import tech.ghemotoc.ui.series.PublicSeriesScreen
import tech.ghemotoc.ui.series.SeriesScreen
import tech.ghemotoc.ui.settings.SettingsPartScreen
import tech.ghemotoc.ui.settings.SettingsScreen
import tech.ghemotoc.ui.signin.SignInPage
import tech.ghemotoc.ui.signin.SignInScreen
import tech.ghemotoc.ui.spaces.SpaceScreen
import tech.ghemotoc.ui.spaces.SpaceSearchScreen
import tech.ghemotoc.ui.spaces.SpacesScreen
import tech.ghemotoc.ui.story.ContentsScreen
import tech.ghemotoc.ui.story.StoryScreen
import tech.ghemotoc.ui.storylanguages.StoryLanguagesScreen
import tech.ghemotoc.ui.storylanguages.TranslateChapterScreen
import tech.ghemotoc.ui.storylanguages.TranslationChaptersScreen
import tech.ghemotoc.ui.storystats.StoryStatsScreen
import tech.ghemotoc.ui.write.ReaderCommentsScreen
import tech.ghemotoc.ui.storyworld.SharedPlace
import tech.ghemotoc.ui.storyworld.StoryWorldScreen
import tech.ghemotoc.ui.write.ChapterEditorPage
import tech.ghemotoc.ui.write.StoryChaptersScreen
import tech.ghemotoc.ui.writer.WriterScreen
import tech.ghemotoc.ui.writer.WriterShelvesScreen
import tech.ghemotoc.ui.writingdays.WritingDaysScreen

/**
 * Draws one pushed screen.
 *
 * @param route which screen.
 * @param modifier size and padding from the frame.
 */
@Composable
fun RouteScreen(route: AppRoute, modifier: Modifier = Modifier) {
    // Logging in as someone else stays possible while an account is closing.
    if (route.isWayIn) {
        NoticeOverPage(modifier) { page -> ScreenOf(route, page) }
    } else {
        NoticeOverPage(modifier.noteBeingHere(isReading = route is AppRoute.Chapter)) { page ->
            AccountClosingGate(page) { ScreenOf(route, page) }
        }
    }
}

/** The screen itself. */
@Composable
private fun ScreenOf(route: AppRoute, modifier: Modifier) {
    // Each branch is the entry point an area builder replaces with its screen.
    when (route) {
        is AppRoute.Story -> StoryScreen(route.storySlug, modifier)
        is AppRoute.StoryContents -> ContentsScreen(route.storySlug, modifier)
        is AppRoute.Chapter -> ReaderScreen(route.storySlug, route.chapterCode, route.atPlace, modifier)
        is AppRoute.ChapterComments ->
            CommentsScreen(CommentedChapter(route.storySlug, route.chapterCode), route.commentId, modifier)
        is AppRoute.Writer -> WriterScreen(route.handle, modifier)
        is AppRoute.Author -> AuthorScreen(route.slug, modifier)
        is AppRoute.WriterShelves -> WriterShelvesScreen(route.handle, modifier)
        is AppRoute.StoryList -> StoryListScreen(route.kind, route.listKey, route.language, modifier, route.mood)
        AppRoute.Browse -> BrowseScreen(modifier)
        AppRoute.Classics -> ClassicsScreen(modifier)
        AppRoute.Search -> SearchScreen(modifier)
        AppRoute.Settings -> SettingsScreen(modifier)
        is AppRoute.SettingsPart -> SettingsPartScreen(route.page, modifier)
        AppRoute.LogIn -> SignInScreen(SignInPage.LogIn, modifier)
        AppRoute.Join -> SignInScreen(SignInPage.Join, modifier)
        AppRoute.FinishJoining -> SignInScreen(SignInPage.Finish, modifier)
        AppRoute.FinishAccount -> FinishAccountScreen(modifier)
        AppRoute.FirstChoices -> FirstChoicesScreen(modifier)
        AppRoute.AgeCheck -> AgeCheckScreen(modifier)
        AppRoute.AskParent -> ParentConsentScreen(modifier)
        is AppRoute.Shelf -> ShelfScreen(route.shelfId, modifier)
        is AppRoute.EditShelf -> EditShelfScreen(route.shelfId, modifier)
        is AppRoute.LibraryList -> LibraryListScreen(route.listName, modifier)
        AppRoute.Following -> FollowingScreen(modifier)
        AppRoute.Inbox -> InboxScreen(modifier)
        AppRoute.MessageRequests, is AppRoute.Chat -> InboxPage(route, modifier)
        is AppRoute.TeamMessage -> TeamMessageScreen(route.noteId, modifier)
        AppRoute.Together -> TogetherScreen(modifier)
        is AppRoute.ForumSearch -> ForumSearchScreen(route.forumSlug, modifier)
        is AppRoute.Forum -> ForumScreen(route.slug, modifier)
        is AppRoute.Thread -> ThreadScreen(route.number, route.post, modifier)
        AppRoute.Spaces -> SpacesScreen(modifier)
        AppRoute.SpaceSearch -> SpaceSearchScreen(modifier)
        is AppRoute.Space -> SpaceScreen(route.slug, modifier)
        is AppRoute.JoinClass -> JoinClassScreen(route.code, modifier)
        is AppRoute.ClassStories -> ClassStoriesScreen(route.slug, modifier)
        AppRoute.Certificates -> CertificatesScreen(modifier)
        is AppRoute.Certificate -> CertificateScreen(route.id, modifier)
        AppRoute.Prompts -> PromptsScreen(modifier)
        is AppRoute.EarlierPrompts -> EarlierPromptsScreen(route.promptId, modifier)
        is AppRoute.PromptList -> PromptListScreen(route.kind, route.topic, modifier)
        is AppRoute.LibraryPrompt -> OnePromptScreen(route.number, modifier)
        is AppRoute.CharacterNames -> CharacterNamesScreen(route.kind, route.languageSlug, modifier)
        is AppRoute.NamesByLetter -> NamesByLetterScreen(route, modifier)
        is AppRoute.NameSearch -> NameSearchScreen(route.kind, route.languageSlug, modifier)
        AppRoute.Guides -> GuidesScreen(modifier)
        is AppRoute.Guide -> GuideScreen(route.guideKey, modifier)
        is AppRoute.StoryChapters -> {
            LeaveWhenDeleted(route.storySlug)
            StoryChaptersScreen(route.storySlug, modifier)
        }
        is AppRoute.StorySettings -> StorySettingsScreen(route.storySlug, modifier)
        is AppRoute.StoryStats -> StoryStatsScreen(route.storySlug, modifier)
        AppRoute.ReaderComments -> ReaderCommentsScreen(modifier)
        AppRoute.WritingDays -> WritingDaysScreen(modifier)
        AppRoute.ReadingDays -> ReadingDaysScreen(modifier)
        is AppRoute.ChapterEditor -> ChapterEditorPage(route.chapterCode, modifier)
        is AppRoute.StoryLanguages -> StoryLanguagesScreen(route.storySlug, modifier)
        is AppRoute.TranslationChapters -> TranslationChaptersScreen(route.editionSlug, modifier)
        is AppRoute.TranslateChapter -> TranslateChapterScreen(route.chapterCode, modifier)
        is AppRoute.ChapterHistory -> ChapterHistoryScreen(route.chapterCode, modifier)
        is AppRoute.Atlas -> AtlasScreen(route.storySlug, route.page, route.itemId, modifier)
        is AppRoute.StoryWorld -> StoryWorldScreen(SharedPlace(route.storySlug), route.itemId, modifier)
        is AppRoute.StorySeries -> SeriesScreen(route.storySlug, modifier)
        is AppRoute.Series -> PublicSeriesScreen(route.seriesSlug, modifier)
        is AppRoute.HelpTopic -> HelpTopicScreen(route.topic, modifier)
        is AppRoute.HelpPage -> HelpPageScreen(route.entryKey, modifier)
        is AppRoute.SupportRequest -> SupportRequestScreen(route.number, modifier)
        is AppRoute.Decision -> DecisionScreen(route.reference, modifier)
        is AppRoute.SentReport -> SentReportScreen(route.reference, modifier)
        is AppRoute.LegalDocument -> LegalDocumentScreen(route.slug, modifier)
    }
}

/** A blank screen that takes the space it is given, until an area builder adds the real one. */
@Composable
private fun EmptyRouteScreen(modifier: Modifier) {
    Box(modifier = modifier.fillMaxSize())
}
