/*
 * What the rows of Story settings open (S1-E16-35; boards D07, X21 and D12 of 28 Dec 2026).
 * Who calls it: StorySettingsScreen.
 * What it calls next: StorySettingsModel. The fields are those of a new story.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlin.time.Clock
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.CoverKind
import tech.ghemotoc.data.CommentPause
import tech.ghemotoc.data.KnownTag
import tech.ghemotoc.data.StoryDetails
import tech.ghemotoc.data.isSameTag
import tech.ghemotoc.ui.classes.StoryClassShare
import tech.ghemotoc.ui.components.ChoiceRows
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.ownfiles.StoryDownloadWindow
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appOwnStory__ai
import tech.ghemotoc.ui.resources.appOwnStory__readOn
import tech.ghemotoc.ui.resources.appearance__off
import tech.ghemotoc.ui.resources.spaces__storyClass__intro
import tech.ghemotoc.ui.resources.spaces__storyClass__legend
import tech.ghemotoc.ui.resources.spaces__storyClass__sharedWithDeleted
import tech.ghemotoc.ui.resources.writing__commentPause__label
import tech.ghemotoc.ui.resources.writing__commentPause__lengths__24h
import tech.ghemotoc.ui.resources.writing__commentPause__lengths__3d
import tech.ghemotoc.ui.resources.writing__commentPause__lengths__7d
import tech.ghemotoc.ui.resources.writing__commentPause__offNote
import tech.ghemotoc.ui.resources.writing__comments__label
import tech.ghemotoc.ui.resources.writing__cover__heading
import tech.ghemotoc.ui.resources.writing__genres__label
import tech.ghemotoc.ui.resources.writing__labels__heading
import tech.ghemotoc.ui.resources.writing__labels__rating
import tech.ghemotoc.ui.resources.writing__moods__label
import tech.ghemotoc.ui.resources.writing__newStory__blurb
import tech.ghemotoc.ui.resources.writing__newStory__category
import tech.ghemotoc.ui.resources.writing__newStory__tags
import tech.ghemotoc.ui.resources.writing__newStory__title
import tech.ghemotoc.ui.resources.writing__settings__save
import tech.ghemotoc.ui.resources.writing__settings__saveFailed
import tech.ghemotoc.ui.resources.writing__settings__saving
import tech.ghemotoc.ui.resources.writing__status__label
import tech.ghemotoc.ui.resources.writing__visibility__label
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The open window, or nothing. */
@Composable
internal fun OpenSettingWindow(settings: StorySettings, model: StorySettingsModel) {
    val window by model.window.collectAsStateWithLifecycle()
    val open = window ?: return
    val story = settings.details
    when (open) {
        SettingWindow.Title -> TitleWindow(story, model)
        SettingWindow.Blurb -> BlurbWindow(story, model)
        SettingWindow.Cover -> CoverWindow(settings, model)
        SettingWindow.Tags -> TagsWindow(story, settings.knownTags, model)
        SettingWindow.Genres -> GenresWindow(story, settings.choices, model)
        SettingWindow.Moods -> MoodsWindow(story, settings.choices, model)
        SettingWindow.SetIn, SettingWindow.HiddenIn -> CountryWindow(open, story, model)
        SettingWindow.SchoolClass -> ClassWindow(settings.classShare, model)
        SettingWindow.Rating, SettingWindow.Labels, SettingWindow.Ai -> LabelWindow(open, settings, model)
        SettingWindow.Download -> StoryDownloadWindow(story.slug, model::close)
        SettingWindow.Delete -> DeleteStoryWindow(story.title, model)
        else -> ChoiceWindow(open, story, model)
    }
}

/** The Save button of a window, and what went wrong with the last press. */
@Composable
private fun saveFoot(model: StorySettingsModel, onSave: () -> Unit): WindowFoot {
    val saving by model.saving.collectAsStateWithLifecycle()
    val isBusy = saving == WindowSaving.Busy
    val problem = stringResource(Res.string.writing__settings__saveFailed).takeIf { saving == WindowSaving.Failed }
    return WindowFoot(problem) {
        val words = if (isBusy) Res.string.writing__settings__saving else Res.string.writing__settings__save
        MainButton(stringResource(words), onSave, isResting = isBusy)
    }
}

/** A window with a Save button. */
@Composable
private fun SaveWindow(title: String, model: StorySettingsModel, onSave: () -> Unit, content: @Composable () -> Unit) {
    val foot = saveFoot(model, onSave)
    WindowPage(title, model::close, buttons = foot.buttons, problem = foot.problem) { content() }
}

/** The title. */
@Composable
private fun TitleWindow(story: StoryDetails, model: StorySettingsModel) {
    var title by rememberSaveable { mutableStateOf(story.title) }
    var wasPressed by rememberSaveable { mutableStateOf(false) }
    val name = stringResource(Res.string.writing__newStory__title)
    val missing = titleGaps(title)
    val save = {
        wasPressed = true
        val typed = title.trim()
        if (missing.isEmpty()) model.saveStory({ it.copy(title = typed) }) { setTitle(story.slug, typed) }
    }
    SaveWindow(name, model, save) {
        TitleField(name, title, titleProblem(if (wasPressed) missing else emptySet())) { title = it }
    }
}

/** The blurb. */
@Composable
private fun BlurbWindow(story: StoryDetails, model: StorySettingsModel) {
    var blurb by rememberSaveable { mutableStateOf(story.blurb) }
    var wasPressed by rememberSaveable { mutableStateOf(false) }
    val name = stringResource(Res.string.writing__newStory__blurb)
    val missing = blurbGaps(blurb)
    val save = {
        wasPressed = true
        val typed = blurb.trim()
        if (missing.isEmpty()) model.saveStory({ it.copy(blurb = typed) }) { setBlurb(story.slug, typed) }
    }
    SaveWindow(name, model, save) {
        BlurbField(name, blurb, blurbProblem(if (wasPressed) missing else emptySet())) { blurb = it }
    }
}

/** The cover. */
@Composable
private fun CoverWindow(settings: StorySettings, model: StorySettingsModel) {
    val story = settings.details
    var draft by model.draft("cover") { CoverDraft(story.cover) }
    val subject = CoverSubject(story.storyId, story.slug, story.title, settings.writer)
    SaveWindow(stringResource(Res.string.writing__cover__heading), model, { model.saveCover(draft, story.storyId) }) {
        CoverFields(draft, subject, hasPicture = story.cover.kind == CoverKind.UPLOAD, websiteSettings(story.slug)) { draft = it }
    }
}

/** The tags. */
@Composable
private fun TagsWindow(story: StoryDetails, known: List<KnownTag>, model: StorySettingsModel) {
    var draft by model.draft("tags") { TagDraft(story.tags.map { it.name }) }
    val save = {
        val tags = draft.everyTag
        // One that is too long already says so under its field.
        if (!draft.isTooLong) model.saveStory({ it.withTags(tags, known) }) { setTags(story.slug, tags) }
    }
    SaveWindow(stringResource(Res.string.writing__newStory__tags), model, save) { TagsField(draft, known) { draft = it } }
}

/** The genres; the database refuses an 18+ one on a story that isn't Adult. */
@Composable
private fun GenresWindow(story: StoryDetails, choices: StoryChoiceLists, model: StorySettingsModel) {
    var chosen by model.draft("genres") { story.genres }
    val save = { model.saveStory({ it.copy(genres = chosen) }) { setGenres(story.slug, chosen) } }
    SaveWindow(stringResource(Res.string.writing__genres__label), model, save) {
        GenresField(chosen, choices, story.labels.rating) { chosen = it }
    }
}

/** The moods. */
@Composable
private fun MoodsWindow(story: StoryDetails, choices: StoryChoiceLists, model: StorySettingsModel) {
    var chosen by model.draft("moods") { story.moods }
    val save = { model.saveStory({ it.copy(moods = chosen) }) { setMoods(story.slug, chosen) } }
    SaveWindow(stringResource(Res.string.writing__moods__label), model, save) { MoodsField(chosen, choices) { chosen = it } }
}

/** The story with these tags, under the names the app knows. */
fun StoryDetails.withTags(names: List<String>, known: List<KnownTag>): StoryDetails =
    copy(tags = names.map { name -> (tags + known).firstOrNull { isSameTag(it.name, name) } ?: KnownTag(name) })

/** The countries it is set in, or hidden in. */
@Composable
private fun CountryWindow(window: SettingWindow, story: StoryDetails, model: StorySettingsModel) {
    val isSetIn = window == SettingWindow.SetIn
    var picked by rememberSaveable { mutableStateOf(if (isSetIn) story.setIn else story.hiddenIn) }
    if (isSetIn) {
        val foot = saveFoot(model) { model.saveStory({ it.copy(setIn = picked) }) { setSetIn(story.slug, picked) } }
        SetInWindow(picked, { picked = it }, foot, model::close)
    } else {
        val foot = saveFoot(model) { model.saveStory({ it.copy(hiddenIn = picked) }) { setHiddenIn(story.slug, picked) } }
        HiddenInWindow(picked, { picked = it }, foot, model::close)
    }
}

/** Shares the story with one class, or with everyone. */
@Composable
private fun ClassWindow(share: StoryClassShare, model: StorySettingsModel) {
    // The class it is in stays in the list, also when it takes no more stories.
    val classes = (listOfNotNull(share.schoolClass) + share.choices).distinctBy { it.slug }
    var picked by model.draft("class") { share.schoolClass }
    SaveWindow(stringResource(Res.string.spaces__storyClass__legend), model, { model.shareWith(picked) }) {
        val hasLostClass = share.isClassOnly && share.schoolClass == null
        HintLine(stringResource(if (hasLostClass) Res.string.spaces__storyClass__sharedWithDeleted else Res.string.spaces__storyClass__intro))
        val off = stringResource(Res.string.appearance__off)
        // The place in the list stands for the choice, because "Off" is a choice too.
        ChoiceRows((0..classes.size).toList(), classes.indexOf(picked) + 1, nameOf = { if (it == 0) off else classes[it - 1].name }) {
            picked = classes.getOrNull(it - 1)
        }
    }
}

/** The part of the labels that belongs to a window. */
private val SettingWindow.labelPart: LabelPart
    get() = when (this) {
        SettingWindow.Rating -> LabelPart.Rating
        SettingWindow.Ai -> LabelPart.Ai
        else -> LabelPart.Labels
    }

/** The rating, the labels or the AI answer; the other parts join in when they need an answer too. */
@Composable
private fun LabelWindow(window: SettingWindow, settings: StorySettings, model: StorySettingsModel) {
    val story = settings.details
    var labels by model.draft("labels") { story.labels }
    var parts by model.draft("parts") { setOf(window.labelPart) }
    var wasPressed by model.draft("was-pressed") { false }
    val missing = labels.missing()
    val save = {
        wasPressed = true
        parts = parts + missing.map { it.part }
        if (missing.isEmpty()) model.saveStory({ it.copy(labels = labels) }) { setLabels(story.slug, labels) }
    }
    val title = when (window) {
        SettingWindow.Rating -> Res.string.writing__labels__rating
        SettingWindow.Ai -> Res.string.appOwnStory__ai
        else -> Res.string.writing__labels__heading
    }
    SaveWindow(stringResource(title), model, save) {
        LabelFields(labels, settings.age, if (wasPressed) missing else emptySet(), parts) { labels = it }
    }
}

/** A window whose tap is the answer: it saves and closes. */
@Composable
private fun ChoiceWindow(window: SettingWindow, story: StoryDetails, model: StorySettingsModel) {
    val title = when (window) {
        SettingWindow.Category -> Res.string.writing__newStory__category
        SettingWindow.Status -> Res.string.writing__status__label
        SettingWindow.Readers -> Res.string.writing__visibility__label
        SettingWindow.ReadOn -> Res.string.appOwnStory__readOn
        SettingWindow.Pause -> Res.string.writing__commentPause__label
        else -> Res.string.writing__comments__label
    }
    WindowPage(stringResource(title), model::close) { Column { Choices(window, story, model) } }
}

@Composable
private fun Choices(window: SettingWindow, story: StoryDetails, model: StorySettingsModel) {
    val slug = story.slug
    when (window) {
        SettingWindow.Category -> CategoryRows(story.categorySlug) { picked ->
            model.pick({ it.copy(categorySlug = picked) }) { setCategory(slug, picked) }
            model.close()
        }
        SettingWindow.Status -> StatusRows(story.isCompleted) { picked ->
            model.pick({ it.copy(isCompleted = picked) }) { setCompleted(slug, picked) }
            model.close()
        }
        SettingWindow.Readers -> VisibilityRows(story.visibility) { picked ->
            model.pick({ it.copy(visibility = picked) }) { setVisibility(slug, picked) }
            model.close()
        }
        SettingWindow.ReadOn -> ReadOnRows(story.isAppOnly) { picked ->
            model.pick({ it.copy(isAppOnly = picked) }) { setAppOnly(slug, picked) }
            model.close()
        }
        SettingWindow.Pause -> PauseRows(story, model)
        else -> CommentRows(story.comments) { picked ->
            model.pick({ it.copy(comments = picked) }) { setComments(slug, picked) }
            model.close()
        }
    }
}

/** For how long new comments pause. */
@Composable
private fun PauseRows(story: StoryDetails, model: StorySettingsModel) {
    val lengths = listOf(CommentPause.Day, CommentPause.ThreeDays, CommentPause.Week)
    val isPaused = remember(story) { story.pausedAt(Clock.System.now()) != null }
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.medium)) {
        HintLine(stringResource(Res.string.writing__commentPause__offNote))
        ChoiceRows(
            lengths,
            // The database keeps when the pause ends, not how long it was.
            picked = null,
            nameOf = {
                stringResource(
                    when (it) {
                        CommentPause.Day -> Res.string.writing__commentPause__lengths__24h
                        CommentPause.ThreeDays -> Res.string.writing__commentPause__lengths__3d
                        else -> Res.string.writing__commentPause__lengths__7d
                    },
                )
            },
        ) {
            if (!isPaused) model.pause(it)
            model.close()
        }
    }
}

/** The website's Story settings. */
private fun websiteSettings(slug: String): String = "/write/s/$slug/settings"
