/*
 * The Profile tab for a member: who they are, and their published stories (APPS-ME-1; board X30).
 * Who calls it: ProfileRoot.
 * What it calls next: MyProfileRepository.page(), and the routes Settings, Edit profile and Story.
 */
package tech.ghemotoc.ui.profile

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.MyProfile
import tech.ghemotoc.data.ProfileStory
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.SectionHeading
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__followerCount
import tech.ghemotoc.ui.resources.appProfile__stories
import tech.ghemotoc.ui.resources.appProfile__storyCount
import tech.ghemotoc.ui.resources.chapterEndAbout__status__completed
import tech.ghemotoc.ui.resources.chapterEndAbout__status__ongoing
import tech.ghemotoc.ui.resources.common__nav__editProfile
import tech.ghemotoc.ui.resources.people__profile__noStoriesMine
import tech.ghemotoc.ui.resources.people__profile__noStoriesTitle
import tech.ghemotoc.ui.resources.people__profile__storyMeta
import tech.ghemotoc.ui.signin.PageText
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Keeps the tab while the phone turns or another screen is on top. */
class ProfileViewModel(backend: GhemotocBackend) : ViewModel() {
    /** Loads the member's page. */
    val loader = LibraryPageLoader(viewModelScope, backend.session.signInState) { backend.myProfile.page() }
}

/** The page once it is loaded. */
@Composable
internal fun MyProfilePage(page: MyProfile) {
    val navigator = LocalAppNavigator.current
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        WhoIAm(page)
        Spacer(Modifier.height(GhemotocSpace.large))
        QuietButton(
            stringResource(Res.string.common__nav__editProfile),
            onClick = { navigator.open(AppRoute.SettingsPart(SettingsPage.EditProfile)) },
            Modifier.fillMaxWidth(),
        )
        Spacer(Modifier.height(GhemotocSpace.huge))
        SectionHeading(stringResource(Res.string.appProfile__stories))
        if (page.stories.isEmpty()) NoStories()
        page.stories.forEach { story ->
            TitleRow(story.title, storyFacts(story), onOpen = { navigator.open(AppRoute.Story(story.slug)) })
        }
    }
}

/** The circle, the name, the facts and the headline. */
@Composable
private fun ColumnScope.WhoIAm(page: MyProfile) {
    val profile = page.profile
    val colors = GhemotocTokens.colors
    PersonCircle(profile.shownName, profile.handle.orEmpty(), profile.initialsColour, size = GhemotocSize.portrait)
    Spacer(Modifier.height(GhemotocSpace.medium))
    Text(
        profile.shownName,
        Modifier.semantics { heading() },
        style = GhemotocText.titleProfile,
        color = colors.heading,
        textAlign = TextAlign.Center,
    )
    val followers = page.followerCount?.let { pluralStringResource(Res.plurals.appProfile__followerCount, it, it) }
    val stories = page.stories.size
    Text(
        metaLine(
            profile.handle?.let { "@$it" },
            pluralStringResource(Res.plurals.appProfile__storyCount, stories, stories),
            followers,
        ),
        Modifier.padding(top = GhemotocSpace.tiny),
        style = GhemotocText.meta,
        color = colors.meta,
        textAlign = TextAlign.Center,
    )
    val headline = profile.headline
    if (!headline.isNullOrBlank()) {
        Text(
            headline,
            Modifier.padding(top = GhemotocSpace.medium),
            style = GhemotocText.body,
            color = colors.body,
            textAlign = TextAlign.Center,
        )
    }
}

/** "3 chapters · Ongoing". */
@Composable
private fun storyFacts(story: ProfileStory): String = metaLine(
    pluralStringResource(Res.plurals.people__profile__storyMeta, story.chapterCount, story.chapterCount),
    when (story.completionStatus) {
        "ongoing" -> stringResource(Res.string.chapterEndAbout__status__ongoing)
        "completed" -> stringResource(Res.string.chapterEndAbout__status__completed)
        else -> null
    },
)

/** Nothing published yet, and what puts something here. */
@Composable
private fun NoStories() {
    Column(Modifier.fillMaxWidth().padding(top = GhemotocSpace.small), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
        Text(
            stringResource(Res.string.people__profile__noStoriesTitle),
            style = GhemotocText.label,
            color = GhemotocTokens.colors.heading,
        )
        PageText(stringResource(Res.string.people__profile__noStoriesMine))
    }
}

/** Grey blocks in the shape of the circle, the name, the button and two stories. */
@Composable
internal fun ColumnScope.MyProfileSkeleton() {
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        SkeletonBlock(Modifier.size(GhemotocSize.portrait), CircleShape)
        Spacer(Modifier.height(GhemotocSpace.large))
        SkeletonBlock(Modifier.fillMaxWidth(0.4f).height(GhemotocSize.placeholderTitle))
        Spacer(Modifier.height(GhemotocSpace.large))
        SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.button))
    }
    repeat(2) {
        Spacer(Modifier.height(GhemotocSpace.section))
        SkeletonBlock(Modifier.fillMaxWidth().height(GhemotocSize.button))
    }
}
