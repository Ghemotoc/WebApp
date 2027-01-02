/*
 * A new story in five steps: what it is, what it is about, its cover, who reads it and its labels
 * (S1-E16-35; boards D16, D02, D17, X21, D02b and D02c of 28 Dec 2026).
 * Who calls it: the plus and the empty page of Write, and a writing prompt.
 * What it calls next: NewStoryModel; when the story is made, the editor with its first chapter.
 *
 * Next can always be pressed; a step that isn't done says what it needs under the field itself.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.LONGEST_BLURB
import tech.ghemotoc.data.LONGEST_STORY_TITLE
import tech.ghemotoc.data.MadeStory
import tech.ghemotoc.data.needsAdultRating
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.FullWindowPage
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.platform.languageName
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appOwnStory__newPoems
import tech.ghemotoc.ui.resources.appOwnStory__privatePoems
import tech.ghemotoc.ui.resources.appOwnStory__readOn
import tech.ghemotoc.ui.resources.appOwnStory__savedBody
import tech.ghemotoc.ui.resources.appOwnStory__savedTitle
import tech.ghemotoc.ui.resources.appReader__placeInBook
import tech.ghemotoc.ui.resources.appWrite__empty__body
import tech.ghemotoc.ui.resources.writing__cover__untitled
import tech.ghemotoc.ui.resources.writing__errors__blurbMissing
import tech.ghemotoc.ui.resources.writing__genres__needsAdultRating
import tech.ghemotoc.ui.resources.writing__errors__pickCategory
import tech.ghemotoc.ui.resources.writing__errors__titleMissing
import tech.ghemotoc.ui.resources.writing__errors__titleTooLong
import tech.ghemotoc.ui.resources.writing__labels__heading
import tech.ghemotoc.ui.resources.writing__newStory__blurb
import tech.ghemotoc.ui.resources.writing__newStory__blurbHint
import tech.ghemotoc.ui.resources.writing__newStory__create
import tech.ghemotoc.ui.resources.writing__newStory__createFailed
import tech.ghemotoc.ui.resources.writing__newStory__createPoem
import tech.ghemotoc.ui.resources.writing__newStory__creating
import tech.ghemotoc.ui.resources.writing__newStory__crumb
import tech.ghemotoc.ui.resources.writing__newStory__language
import tech.ghemotoc.ui.resources.writing__newStory__next
import tech.ghemotoc.ui.resources.writing__newStory__notActive
import tech.ghemotoc.ui.resources.writing__newStory__poetry__blurb
import tech.ghemotoc.ui.resources.writing__newStory__poetry__title
import tech.ghemotoc.ui.resources.writing__newStory__steps__cover
import tech.ghemotoc.ui.resources.writing__newStory__steps__whoCanRead
import tech.ghemotoc.ui.resources.writing__newStory__title
import tech.ghemotoc.ui.resources.writing__newStory__whatAreYouWriting
import tech.ghemotoc.ui.resources.writing__setIn__label
import tech.ghemotoc.ui.resources.writing__storyCard__settings
import tech.ghemotoc.ui.state.collectTyped
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** The website's page for a new story, where a cover can be made in Canva. */
private const val NEW_STORY_PAGE = "/write/new"

/** Gets the keys the blurb's field takes: sentences start with a capital. */
internal val sentences = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)

/** Opens a new story from anywhere. @property open shows the window. */
internal class NewStoryStarter(val open: () -> Unit)

/**
 * The window, kept ready beside the button that opens it.
 *
 * @param promptId the writing prompt the story starts from, or null.
 * @param category the kind of writing it starts with, such as "poetry" for a prompt for poems, or null.
 * @param onOpen where the new story opens; Write on a tablet opens it beside its list.
 */
@Composable
internal fun rememberNewStory(
    promptId: String? = null,
    category: String? = null,
    onOpen: (AppRoute) -> Unit = LocalAppNavigator.current::open,
): NewStoryStarter {
    var isOpen by rememberSaveable { mutableStateOf(false) }
    if (isOpen) {
        NewStoryWindow(promptId, category, onClose = { isOpen = false }) { made ->
            isOpen = false
            onOpen(pageAfter(made))
        }
    }
    return remember { NewStoryStarter { isOpen = true } }
}

/** The first chapter, or the story without one when only the chapter couldn't be made. */
private fun pageAfter(made: MadeStory): AppRoute =
    made.chapterCode?.let { AppRoute.ChapterEditor(it) } ?: AppRoute.StoryChapters(made.slug)

/** The window. @param onMade the story is there and the window closes. */
@Composable
private fun NewStoryWindow(promptId: String?, category: String?, onClose: () -> Unit, onMade: (MadeStory) -> Unit) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val model = viewModel(key = "new-story") { NewStoryModel(backend, language) }
    val making by model.making.collectAsStateWithLifecycle()
    val step by model.step.collectAsStateWithLifecycle()
    LaunchedEffect(model) {
        model.load()
        if (category != null) model.startWith(category)
    }
    val made = (making as? Making.Made)?.story
    if (made != null) {
        val finish = {
            model.startOver()
            onMade(made)
        }
        if (made.hasEverything) LaunchedEffect(made) { finish() } else SavedWithoutASetting(made, finish) { model.startOver(); onClose() }
        return
    }
    FullWindowPage(
        titleOf(step, model.form.collectAsStateWithLifecycle().value.isPoetry),
        onClose,
        onBack = model::goBack.takeIf { step != NewStoryStep.entries.first() },
        step = stringResource(Res.string.appReader__placeInBook, step.ordinal + 1, NewStoryStep.entries.size),
        buttons = { GoOnButton(model, step, making) { model.goOn(promptId) } },
        buttonNote = privateNote(model.form.collectAsStateWithLifecycle().value.isPoetry).takeIf { step == NewStoryStep.Labels },
    ) { StepFields(model, step, making) }
}

/** The bar's title. */
@Composable
private fun titleOf(step: NewStoryStep, isPoetry: Boolean): String = stringResource(
    when (step) {
        NewStoryStep.Kind -> Res.string.writing__newStory__crumb
        NewStoryStep.About -> if (isPoetry) Res.string.appOwnStory__newPoems else Res.string.writing__newStory__crumb
        NewStoryStep.Cover -> Res.string.writing__newStory__steps__cover
        NewStoryStep.Readers -> Res.string.writing__newStory__steps__whoCanRead
        NewStoryStep.Labels -> Res.string.writing__labels__heading
    },
)

/** "Other members can't see it until the first chapter is published." */
@Composable
private fun privateNote(isPoetry: Boolean): String =
    stringResource(if (isPoetry) Res.string.appOwnStory__privatePoems else Res.string.appWrite__empty__body)

/** Next, and on the last step the button that makes the story. */
@Composable
private fun GoOnButton(model: NewStoryModel, step: NewStoryStep, making: Making, onPress: () -> Unit) {
    val form by model.form.collectTyped()
    val words = when {
        step != NewStoryStep.entries.last() -> Res.string.writing__newStory__next
        making == Making.Busy -> Res.string.writing__newStory__creating
        form.isPoetry -> Res.string.writing__newStory__createPoem
        else -> Res.string.writing__newStory__create
    }
    MainButton(stringResource(words), onPress, isResting = making == Making.Busy)
}

/** The fields of a step. */
@Composable
private fun StepFields(model: NewStoryModel, step: NewStoryStep, making: Making) {
    val form by model.form.collectTyped()
    val facts by model.facts.collectAsStateWithLifecycle()
    val showsMissing by model.showsMissing.collectAsStateWithLifecycle()
    val missing = if (showsMissing) form.missingIn(step) else emptySet()
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.section)) {
        when (step) {
            NewStoryStep.Kind -> KindFields(form, facts, missing, model::change)
            NewStoryStep.About -> AboutFields(form, facts, missing, model::change)
            NewStoryStep.Cover -> {
                val title = form.title.trim().ifEmpty { stringResource(Res.string.writing__cover__untitled) }
                val subject = CoverSubject(form.storyId, slug = "", title, facts.writer)
                CoverFields(form.cover, subject, hasPicture = false, NEW_STORY_PAGE) { cover -> model.change { it.copy(cover = cover) } }
            }
            NewStoryStep.Readers -> ReaderFields(form, facts, model::change)
            NewStoryStep.Labels -> {
                val labels = form.labels
                LabelFields(labels, facts.age, if (showsMissing) labels.missing() else emptySet()) { changed ->
                    model.change { it.copy(labels = changed) }
                }
                // The rating is picked here, after the genres, so the word about an 18+ genre shows here too.
                if (!form.isPoetry && needsAdultRating(facts.choices.genres, form.genres, labels.rating)) {
                    HintLine(stringResource(Res.string.writing__genres__needsAdultRating))
                }
            }
        }
        if (making is Making.Failed) {
            val words = if (making.problem == DataProblem.NotAllowed) Res.string.writing__newStory__notActive else Res.string.writing__newStory__createFailed
            ProblemLine(stringResource(words))
        }
    }
}

/** Step 1: the category and the language. */
@Composable
private fun KindFields(form: NewStoryForm, facts: NewStoryFacts, missing: Set<MissingBasic>, change: ((NewStoryForm) -> NewStoryForm) -> Unit) {
    var showsLanguages by rememberSaveable { mutableStateOf(false) }
    Column {
        SettingsGroup(stringResource(Res.string.writing__newStory__whatAreYouWriting)) {
            row { CategoryRows(form.category) { picked -> change { it.copy(category = picked) } } }
        }
        if (MissingBasic.Category in missing) ProblemLine(stringResource(Res.string.writing__errors__pickCategory))
    }
    SettingsGroup {
        row {
            SettingRow(
                stringResource(Res.string.writing__newStory__language),
                { showsLanguages = true },
                value = languageName(form.language, interfaceLanguage()),
            )
        }
    }
    if (showsLanguages) {
        LanguageWindow(facts.languages, form.language, onClose = { showsLanguages = false }) { code -> change { it.copy(language = code) } }
    }
}

/** Step 2: the title, the blurb, where it takes place and the tags. */
@Composable
private fun AboutFields(form: NewStoryForm, facts: NewStoryFacts, missing: Set<MissingBasic>, change: ((NewStoryForm) -> NewStoryForm) -> Unit) {
    val titleFocus = remember { FocusRequester() }
    val blurbFocus = remember { FocusRequester() }
    // The first field that needs something gets the cursor, so the writer sees it and can type.
    LaunchedEffect(missing) {
        when {
            MissingBasic.Title in missing || MissingBasic.TitleTooLong in missing -> titleFocus.requestFocus()
            MissingBasic.Blurb in missing -> blurbFocus.requestFocus()
        }
    }
    val titleLabel = if (form.isPoetry) Res.string.writing__newStory__poetry__title else Res.string.writing__newStory__title
    TitleField(stringResource(titleLabel), form.title, titleProblem(missing), Modifier.focusRequester(titleFocus)) { typed ->
        change { it.copy(title = typed) }
    }
    val blurbLabel = if (form.isPoetry) Res.string.writing__newStory__poetry__blurb else Res.string.writing__newStory__blurb
    BlurbField(stringResource(blurbLabel), form.blurb, blurbProblem(missing), Modifier.focusRequester(blurbFocus)) { typed ->
        change { it.copy(blurb = typed) }
    }
    if (!form.isPoetry) GenresField(form.genres, facts.choices, form.labels.rating) { genres -> change { it.copy(genres = genres) } }
    MoodsField(form.moods, facts.choices) { moods -> change { it.copy(moods = moods) } }
    if (!form.isPoetry) SetInRow(form.setIn) { picked -> change { it.copy(setIn = picked) } }
    TagsField(form.tags, facts.knownTags) { tags -> change { it.copy(tags = tags) } }
}

/** What the title needs, or null. */
@Composable
internal fun titleProblem(missing: Set<MissingBasic>): String? = when {
    MissingBasic.Title in missing -> stringResource(Res.string.writing__errors__titleMissing)
    MissingBasic.TitleTooLong in missing -> stringResource(Res.string.writing__errors__titleTooLong)
    else -> null
}

/** What the blurb needs, or null. */
@Composable
internal fun blurbProblem(missing: Set<MissingBasic>): String? =
    if (MissingBasic.Blurb in missing) stringResource(Res.string.writing__errors__blurbMissing) else null

/** The title; it stops taking letters at the database's limit. */
@Composable
internal fun TitleField(label: String, title: String, problem: String?, modifier: Modifier = Modifier, onType: (String) -> Unit) = TextField(
    label,
    title,
    // A pasted title with a new line in it stays one line.
    onValueChange = { onType(it.replace('\n', ' ').take(LONGEST_STORY_TITLE)) },
    fieldModifier = modifier,
    typing = FieldTyping(sentences.copy(imeAction = ImeAction.Next)),
    problem = problem,
)

/** The blurb and how many letters it has. */
@Composable
internal fun BlurbField(label: String, blurb: String, problem: String?, modifier: Modifier = Modifier, onType: (String) -> Unit) = TextField(
    label,
    blurb,
    onValueChange = { onType(it.take(LONGEST_BLURB)) },
    fieldModifier = modifier,
    typing = FieldTyping(sentences),
    problem = problem,
    hint = stringResource(Res.string.writing__newStory__blurbHint, blurb.length, LONGEST_BLURB),
    minLines = 3,
)

/** The countries of the story, with their window. */
@Composable
private fun SetInRow(picked: List<String>, onChange: (List<String>) -> Unit) {
    var isOpen by rememberSaveable { mutableStateOf(false) }
    SettingsGroup {
        row {
            SettingRow(
                stringResource(Res.string.writing__setIn__label),
                { isOpen = true },
                value = countryNames(picked).ifEmpty { null },
            )
        }
    }
    if (isOpen) SetInWindow(picked, onChange, doneFoot { isOpen = false }) { isOpen = false }
}

/** Step 4: who finds it, and where it is read. */
@Composable
private fun ReaderFields(form: NewStoryForm, facts: NewStoryFacts, change: ((NewStoryForm) -> NewStoryForm) -> Unit) {
    VisibilityRows(form.visibility) { picked -> change { it.copy(visibility = picked) } }
    if (!facts.canBeAppOnly) return
    SettingsGroup(stringResource(Res.string.appOwnStory__readOn)) {
        row { ReadOnRows(form.isAppOnly) { picked -> change { it.copy(isAppOnly = picked) } } }
    }
}

/** The story is there and one of its settings isn't. @param onWrite goes on to the first chapter. */
@Composable
private fun SavedWithoutASetting(made: MadeStory, onWrite: () -> Unit, onLeave: () -> Unit) {
    val navigator = LocalAppNavigator.current
    WindowPage(
        stringResource(Res.string.appOwnStory__savedTitle),
        onClose = onWrite,
        buttons = {
            MainButton(
                stringResource(Res.string.writing__storyCard__settings),
                {
                    onLeave()
                    navigator.open(AppRoute.StorySettings(made.slug))
                },
            )
        },
    ) { WindowText(stringResource(Res.string.appOwnStory__savedBody)) }
}
