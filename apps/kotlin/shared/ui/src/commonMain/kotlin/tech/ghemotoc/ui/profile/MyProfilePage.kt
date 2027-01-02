/*
 * The Profile tab for a member: who they are, and their published stories (APPS-ME-1; board X30).
 * Who calls it: ProfileRoot.
 * What it calls next: MyProfileRepository.page(), and the routes Edit profile, Certificates
 * and Story, and FollowersWindow.
 */
package tech.ghemotoc.ui.profile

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
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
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
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.library.LibraryPageLoader
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.SettingsPage
import tech.ghemotoc.ui.people.FollowersWindow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appProfile__followerCount
import tech.ghemotoc.ui.resources.appProfile__stories
import tech.ghemotoc.ui.resources.appProfile__storyCount
import tech.ghemotoc.ui.resources.certificates__my__title
import tech.ghemotoc.ui.resources.common__nav__editProfile
import tech.ghemotoc.ui.resources.people__followers__title
import tech.ghemotoc.ui.resources.people__profile__noStoriesMine
import tech.ghemotoc.ui.resources.people__profile__noStoriesTitle
import tech.ghemotoc.ui.resources.people__profile__storyMeta
import tech.ghemotoc.ui.state.SkeletonBlock
import tech.ghemotoc.ui.stories.TitleRow
import tech.ghemotoc.ui.stories.completionName
import tech.ghemotoc.ui.stories.keptTogether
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
    var showsFollowers by rememberSaveable { mutableStateOf(false) }
    if (showsFollowers) FollowersWindow(onClose = { showsFollowers = false })
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        WhoIAm(page)
        Spacer(Modifier.height(GhemotocSpace.large))
        ButtonGroup {
            QuietButton(
                stringResource(Res.string.common__nav__editProfile),
                onClick = { navigator.open(AppRoute.SettingsPart(SettingsPage.EditProfile)) },
            )
        }
        Spacer(Modifier.height(GhemotocSpace.huge))
        SettingRow(stringResource(Res.string.people__followers__title), { showsFollowers = true })
        LastRow { SettingRow(stringResource(Res.string.certificates__my__title), { navigator.open(AppRoute.Certificates) }) }
        Spacer(Modifier.height(GhemotocSpace.wide))
        SectionTitle(stringResource(Res.string.appProfile__stories))
        if (page.stories.isEmpty()) NoStories()
        page.stories.forEach { story ->
            TitleRow(
                story.title,
                pluralStringResource(Res.plurals.people__profile__storyMeta, story.chapterCount, story.chapterCount),
                onOpen = { navigator.open(AppRoute.Story(story.slug)) },
                end = completionName(story.completionStatus)?.let { RowEnd(stringResource(it)) },
            )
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
    FactsText(
        metaLine(
            profile.handle?.let { "@$it" },
            pluralStringResource(Res.plurals.appProfile__storyCount, stories, stories).keptTogether(),
            followers?.keptTogether(),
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

/** Nothing published yet, and what puts something here. */
@Composable
private fun NoStories() {
    StartMessage(
        stringResource(Res.string.people__profile__noStoriesTitle),
        stringResource(Res.string.people__profile__noStoriesMine),
        Modifier.padding(top = GhemotocSpace.wide),
    )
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
