/*
 * What a writer answers in the five steps of a new story, and making the story (S1-E16-35; the
 * website's src/features/writing/ new-story form).
 * Who calls it: NewStoryWindow.
 * What it calls next: OwnStoryRepository.create(), and what the steps need to know: the writer's age
 * group, the known tags and the languages.
 */
package tech.ghemotoc.ui.ownstory

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import kotlin.uuid.ExperimentalUuidApi
import kotlin.uuid.Uuid
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.ghemotoc.core.AppLanguages
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.StoryVisibility
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.KnownTag
import tech.ghemotoc.data.LONGEST_STORY_TITLE
import tech.ghemotoc.data.MadeStory
import tech.ghemotoc.data.NewStory
import tech.ghemotoc.data.StoryLabels
import tech.ghemotoc.ui.covers.coverWriterName

/** The steps in their order. */
internal enum class NewStoryStep { Kind, About, Cover, Readers, Labels }

/** What a step still needs. The labels say what is missing themselves. */
enum class MissingBasic { Category, Title, TitleTooLong, Blurb, TagTooLong }

/** What is wrong with a title, or nothing. */
fun titleGaps(title: String): Set<MissingBasic> = setOfNotNull(
    MissingBasic.Title.takeIf { title.isBlank() },
    MissingBasic.TitleTooLong.takeIf { title.trim().length > LONGEST_STORY_TITLE },
)

/** What is wrong with a blurb, or nothing. */
fun blurbGaps(blurb: String): Set<MissingBasic> = setOfNotNull(MissingBasic.Blurb.takeIf { blurb.isBlank() })

/** The answers so far. @property storyId made here, because it also picks the cover. */
internal data class NewStoryForm(
    val storyId: String,
    val language: String,
    val category: String? = null,
    val title: String = "",
    val blurb: String = "",
    val setIn: List<String> = emptyList(),
    val tags: TagDraft = TagDraft(),
    val cover: CoverDraft = CoverDraft(),
    val visibility: StoryVisibility = StoryVisibility.PUBLIC,
    val isAppOnly: Boolean = false,
    val labels: StoryLabels = StoryLabels(),
    val genres: List<String> = emptyList(),
    val moods: List<String> = emptyList(),
) {
    val isPoetry: Boolean get() = category == POETRY

    /** What keeps the writer from leaving [step], the labels aside. */
    fun missingIn(step: NewStoryStep): Set<MissingBasic> = when (step) {
        NewStoryStep.Kind -> setOfNotNull(MissingBasic.Category.takeIf { category == null })
        NewStoryStep.About ->
            titleGaps(title) + blurbGaps(blurb) + setOfNotNull(MissingBasic.TagTooLong.takeIf { tags.isTooLong })
        NewStoryStep.Cover, NewStoryStep.Readers, NewStoryStep.Labels -> emptySet()
    }

    /** True when [step] has every answer it needs. */
    fun isDone(step: NewStoryStep): Boolean =
        missingIn(step).isEmpty() && (step != NewStoryStep.Labels || labels.missing().isEmpty())

    /** As it is sent. @param promptId the writing prompt it starts from, or null. */
    fun toNewStory(promptId: String?) = NewStory(
        storyId = storyId,
        categorySlug = category.orEmpty(),
        languageCode = language,
        title = title.trim(),
        blurb = blurb.trim(),
        tags = tags.everyTag,
        // A book of poems isn't set anywhere, also when a country was picked before Poetry was.
        setIn = if (isPoetry) emptyList() else setIn,
        look = cover.look,
        picture = cover.picked?.file.takeIf { cover.look.style.isPicture },
        visibility = visibility,
        isAppOnly = isAppOnly,
        labels = labels,
        promptId = promptId,
        // A book of poems has no genres.
        genres = if (isPoetry) emptyList() else genres,
        moods = moods,
    )
}

/** What the steps need to know besides the answers. The first values are the safe ones while it loads. */
internal data class NewStoryFacts(
    val age: AgeBand = AgeBand.UNKNOWN,
    val canBeAppOnly: Boolean = false,
    val knownTags: List<KnownTag> = emptyList(),
    val languages: List<String> = AppLanguages.codes,
    val writer: String = "",
    val choices: StoryChoiceLists = StoryChoiceLists(),
)

/** Where making the story stands. */
internal sealed interface Making {
    data object NotYet : Making

    data object Busy : Making

    /** Nothing was made. @property problem why. */
    data class Failed(val problem: DataProblem) : Making

    data class Made(val story: MadeStory) : Making
}

/** Keeps the answers while the window is closed, until the story is made. */
internal class NewStoryModel(private val backend: GhemotocBackend, private val language: String) : ViewModel() {
    private val answers = MutableStateFlow(emptyForm())
    private val currentStep = MutableStateFlow(NewStoryStep.Kind)
    private val wasPressed = MutableStateFlow(false)
    private val known = MutableStateFlow(NewStoryFacts())
    private val stage = MutableStateFlow<Making>(Making.NotYet)

    val form: StateFlow<NewStoryForm> = answers.asStateFlow()
    val step: StateFlow<NewStoryStep> = currentStep.asStateFlow()

    /** True once Next was pressed on a step that isn't done: the fields then say what they need. */
    val showsMissing: StateFlow<Boolean> = wasPressed.asStateFlow()
    val facts: StateFlow<NewStoryFacts> = known.asStateFlow()
    val making: StateFlow<Making> = stage.asStateFlow()

    /** Reads the facts; each shows as it arrives, and one that doesn't keeps its safe value. */
    fun load() {
        viewModelScope.launch { backend.ownStories.ageBand().let { age -> known.update { it.copy(age = age) } } }
        viewModelScope.launch { backend.ownStories.canBeAppOnly().let { can -> known.update { it.copy(canBeAppOnly = can) } } }
        viewModelScope.launch { ifRead(backend.tags.known()) { tags -> known.update { it.copy(knownTags = tags) } } }
        viewModelScope.launch { ifRead(backend.genres.all()) { all -> known.update { it.copy(choices = it.choices.copy(genres = all)) } } }
        viewModelScope.launch {
            backend.ownStories.genreUse().let { use -> known.update { it.copy(choices = it.choices.copy(genreUse = use)) } }
        }
        viewModelScope.launch {
            val answer = backend.moods.all()
            known.update {
                val moods = (answer as? DataResult.Success)?.value.orEmpty()
                it.copy(choices = it.choices.copy(moods = moods, areMoodsLost = answer is DataResult.Failure))
            }
        }
        viewModelScope.launch { ifRead(backend.ownStories.languageCodes()) { codes -> known.update { it.copy(languages = codes) } } }
        viewModelScope.launch {
            ifRead(backend.myProfile.own()) { me ->
                known.update { it.copy(writer = coverWriterName(me.handle.orEmpty(), me.shownName)) }
            }
        }
    }

    private inline fun <T> ifRead(answer: DataResult<T>, use: (T) -> Unit) {
        if (answer is DataResult.Success) use(answer.value)
    }

    /** Picks the kind of writing a prompt is for, unless the writer has picked one. */
    fun startWith(category: String) = answers.update { if (it.category == null) it.copy(category = category) else it }

    /** Changes an answer. */
    fun change(edit: (NewStoryForm) -> NewStoryForm) {
        if (stage.value == Making.Busy) return
        answers.update(edit)
        stage.value = Making.NotYet
    }

    /** Next, or making the story on the last step. @param promptId the writing prompt it starts from, or null. */
    fun goOn(promptId: String?) {
        val now = currentStep.value
        if (stage.value == Making.Busy) return
        if (!answers.value.isDone(now)) {
            wasPressed.value = true
            return
        }
        wasPressed.value = false
        // A tag that was typed and not added yet shows as a chip when the writer comes back.
        answers.update { it.copy(tags = it.tags.added()) }
        if (now == NewStoryStep.entries.last()) make(promptId) else currentStep.value = NewStoryStep.entries[now.ordinal + 1]
    }

    /** One step back. */
    fun goBack() {
        if (stage.value == Making.Busy) return
        wasPressed.value = false
        stage.value = Making.NotYet
        currentStep.update { NewStoryStep.entries[maxOf(0, it.ordinal - 1)] }
    }

    private fun make(promptId: String?) {
        stage.value = Making.Busy
        viewModelScope.launch {
            stage.value = when (val answer = backend.ownStories.create(answers.value.toNewStory(promptId))) {
                is DataResult.Success -> Making.Made(answer.value)
                is DataResult.Failure -> Making.Failed(answer.problem)
            }
        }
    }

    /** The story is open: the next one starts empty. */
    fun startOver() {
        answers.value = emptyForm()
        currentStep.value = NewStoryStep.Kind
        wasPressed.value = false
        stage.value = Making.NotYet
    }

    @OptIn(ExperimentalUuidApi::class)
    private fun emptyForm() = NewStoryForm(storyId = Uuid.random().toString(), language = language)
}
