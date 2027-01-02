/*
 * Story settings: every choice about a story in rows (S1-E16-35; board D07 of 28 Dec 2026).
 * Who calls it: RouteScreen for AppRoute.StorySettings.
 * What it calls next: StorySettingsModel, and SettingWindows.kt for what a row opens.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import kotlin.time.Clock
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.CommentPause
import tech.ghemotoc.data.StoryDetails
import tech.ghemotoc.data.StoryLabels
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.SettingsRows
import tech.ghemotoc.ui.components.SwitchRow
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appOwnStory__ai
import tech.ghemotoc.ui.resources.appOwnStory__hiddenIn
import tech.ghemotoc.ui.resources.appOwnStory__noCountries
import tech.ghemotoc.ui.resources.appOwnStory__noLabels
import tech.ghemotoc.ui.resources.appOwnStory__readOn
import tech.ghemotoc.ui.resources.appStory__story
import tech.ghemotoc.ui.resources.appearance__off
import tech.ghemotoc.ui.resources.manageChapters__download
import tech.ghemotoc.ui.resources.reading__storyPage__commentsLabel
import tech.ghemotoc.ui.resources.spaces__storyClass__legend
import tech.ghemotoc.ui.resources.storyLanguages__page__heading
import tech.ghemotoc.ui.resources.writing__commentPause__label
import tech.ghemotoc.ui.resources.writing__commentPause__until
import tech.ghemotoc.ui.resources.writing__comments__label
import tech.ghemotoc.ui.resources.writing__cover__heading
import tech.ghemotoc.ui.resources.writing__deleteStory__button
import tech.ghemotoc.ui.resources.writing__genres__label
import tech.ghemotoc.ui.resources.writing__labels__contentNote
import tech.ghemotoc.ui.resources.writing__labels__fanFiction
import tech.ghemotoc.ui.resources.writing__labels__heading
import tech.ghemotoc.ui.resources.writing__labels__parody
import tech.ghemotoc.ui.resources.writing__labels__rating
import tech.ghemotoc.ui.resources.writing__moods__label
import tech.ghemotoc.ui.resources.writing__newStory__blurb
import tech.ghemotoc.ui.resources.writing__newStory__category
import tech.ghemotoc.ui.resources.writing__newStory__tags
import tech.ghemotoc.ui.resources.writing__newStory__title
import tech.ghemotoc.ui.resources.writing__setIn__label
import tech.ghemotoc.ui.resources.writing__settings__saveFailed
import tech.ghemotoc.ui.resources.writing__status__label
import tech.ghemotoc.ui.resources.writing__storyCard__settings
import tech.ghemotoc.ui.resources.writing__visibility__label
import tech.ghemotoc.ui.resources.yourWriting__dashboard__totals__readers
import tech.ghemotoc.ui.settings.SavedSettings
import tech.ghemotoc.ui.settings.SettingsFrame
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.storylanguages.languageNameHere
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The page. @param storySlug one of the member's stories. */
@Composable
fun StorySettingsScreen(storySlug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val navigator = LocalAppNavigator.current
    val model = viewModel(key = "story-settings-$storySlug") { StorySettingsModel(backend, storySlug) }
    val isDeleted by model.isDeleted.collectAsStateWithLifecycle()
    LaunchedEffect(isDeleted) { if (isDeleted) navigator.back() }
    val title = stringResource(Res.string.writing__storyCard__settings)
    SettingsFrame(title, modifier) {
        SavedSettings(model.page, title, stringResource(Res.string.writing__settings__saveFailed)) { settings ->
            StoryRows(settings.details, settings.choices, model::open)
            ReaderRows(settings, model::open)
            CommentRowsOf(settings.details, model)
            LabelRowsOf(settings.details.labels, model::open)
            LastRows(settings.details, model::open)
            OpenSettingWindow(settings, model)
        }
    }
}

/** A row that opens a window. */
private fun SettingsRows.opening(name: StringResource, window: SettingWindow, open: (SettingWindow) -> Unit, value: @Composable () -> String?) =
    row { SettingRow(stringResource(name), { open(window) }, value = value()) }

/** What the story is. */
@Composable
private fun StoryRows(story: StoryDetails, choices: StoryChoiceLists, open: (SettingWindow) -> Unit) = SettingsGroup(
    stringResource(Res.string.appStory__story),
) {
    opening(Res.string.writing__newStory__title, SettingWindow.Title, open) { story.title }
    opening(Res.string.writing__newStory__blurb, SettingWindow.Blurb, open) { null }
    opening(Res.string.writing__cover__heading, SettingWindow.Cover, open) { stringResource(story.cover.style.word) }
    opening(Res.string.writing__newStory__category, SettingWindow.Category, open) { categoryWord(story.categorySlug) }
    // A book of poems has no genres.
    if (story.categorySlug != POETRY) {
        opening(Res.string.writing__genres__label, SettingWindow.Genres, open) {
            val language = interfaceLanguage()
            story.genres.mapNotNull { slug -> choices.genres.firstOrNull { it.slug == slug }?.nameIn(language) }.joinToString().ifEmpty { null }
        }
    }
    opening(Res.string.writing__moods__label, SettingWindow.Moods, open) {
        val language = interfaceLanguage()
        story.moods.mapNotNull { slug -> choices.moods.firstOrNull { it.slug == slug }?.nameIn(language) }.joinToString().ifEmpty { null }
    }
    opening(Res.string.writing__newStory__tags, SettingWindow.Tags, open) { story.tags.size.toString() }
    // A book of poems isn't set anywhere.
    if (story.categorySlug != POETRY) {
        opening(Res.string.writing__setIn__label, SettingWindow.SetIn, open) {
            countryNames(story.setIn).ifEmpty { stringResource(Res.string.appOwnStory__noCountries) }
        }
    }
    opening(Res.string.writing__status__label, SettingWindow.Status, open) { stringResource(statusWord(story.isCompleted)) }
}

/** Who finds it and where. */
@Composable
private fun ReaderRows(settings: StorySettings, open: (SettingWindow) -> Unit) {
    val story = settings.details
    val share = settings.classShare
    SettingsGroup(stringResource(Res.string.yourWriting__dashboard__totals__readers)) {
        opening(Res.string.writing__visibility__label, SettingWindow.Readers, open) { stringResource(story.visibility.word) }
        // A story that is in the app only can always come out again.
        if (settings.canBeAppOnly || story.isAppOnly) {
            opening(Res.string.appOwnStory__readOn, SettingWindow.ReadOn, open) { stringResource(readOnWord(story.isAppOnly)) }
        }
        opening(Res.string.appOwnStory__hiddenIn, SettingWindow.HiddenIn, open) {
            countryNames(story.hiddenIn).ifEmpty { stringResource(Res.string.appOwnStory__noCountries) }
        }
        // Only for members of a class that takes stories.
        if (share.isClassOnly || share.choices.isNotEmpty()) {
            opening(Res.string.spaces__storyClass__legend, SettingWindow.SchoolClass, open) {
                share.schoolClass?.name ?: stringResource(Res.string.appearance__off).takeUnless { share.isClassOnly }
            }
        }
    }
}

/** Who comments, and the pause. */
@Composable
private fun CommentRowsOf(story: StoryDetails, model: StorySettingsModel) {
    val until = story.pausedAt(Clock.System.now())
    SettingsGroup(stringResource(Res.string.reading__storyPage__commentsLabel)) {
        opening(Res.string.writing__comments__label, SettingWindow.Comments, model::open) { stringResource(story.comments.word) }
        row {
            SwitchRow(
                stringResource(Res.string.writing__commentPause__label),
                until?.let { stringResource(Res.string.writing__commentPause__until, longDate(it)) },
                isOn = until != null,
                // Turned on, it asks for how long; the switch follows the answer.
                onChange = { isOn -> if (isOn) model.open(SettingWindow.Pause) else model.pause(CommentPause.Off) },
            )
        }
    }
}

/** The rating, the labels and the AI answer. */
@Composable
private fun LabelRowsOf(labels: StoryLabels, open: (SettingWindow) -> Unit) =
    SettingsGroup(stringResource(Res.string.writing__labels__heading)) {
        opening(Res.string.writing__labels__rating, SettingWindow.Rating, open) { labels.rating?.let { stringResource(it.word) } }
        opening(Res.string.writing__labels__heading, SettingWindow.Labels, open) { labelNames(labels) }
        opening(Res.string.appOwnStory__ai, SettingWindow.Ai, open) { labels.ai?.let { aiWord(it) } }
    }

/** "Fan fiction, Parody", or "None". */
@Composable
private fun labelNames(labels: StoryLabels): String {
    val names = listOfNotNull(
        Res.string.writing__labels__fanFiction.takeIf { labels.isFanFiction },
        Res.string.writing__labels__parody.takeIf { labels.isParody },
        Res.string.writing__labels__contentNote.takeIf { labels.hasAbuse || labels.contentNote.isNotEmpty() },
    )
    return names.map { stringResource(it) }.joinToString().ifEmpty { stringResource(Res.string.appOwnStory__noLabels) }
}

/** The languages, the download and the deletion. */
@Composable
private fun LastRows(story: StoryDetails, open: (SettingWindow) -> Unit) = SettingsGroup {
    row {
        val navigator = LocalAppNavigator.current
        SettingRow(
            stringResource(Res.string.storyLanguages__page__heading),
            { navigator.open(AppRoute.StoryLanguages(story.slug)) },
            value = languageNameHere(story.languageCode),
        )
    }
    opening(Res.string.manageChapters__download, SettingWindow.Download, open) { null }
    row {
        SettingRow(
            stringResource(Res.string.writing__deleteStory__button),
            { open(SettingWindow.Delete) },
            hasArrow = false,
            color = GhemotocTokens.colors.warningText,
        )
    }
}
