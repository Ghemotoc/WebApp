/*
 * The tags of a story: the ones it has, a field for another, and tags to add with one tap
 * (S1-E16-35; board D02; the website's TagInput.tsx).
 * Who calls it: step 2 of a new story, and the Tags window of Story settings.
 * What it calls next: withTags() in :shared:data, which holds the rules.
 */
package tech.ghemotoc.ui.ownstory

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.ImeAction
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.KnownTag
import tech.ghemotoc.data.MOST_TAGS
import tech.ghemotoc.data.hasLongTag
import tech.ghemotoc.data.inPlainLetters
import tech.ghemotoc.data.isSameTag
import tech.ghemotoc.data.withTags
import tech.ghemotoc.ui.components.AddChip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.FieldLabel
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.FieldBox
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.RemoveChip
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appReader__placeInBook
import tech.ghemotoc.ui.resources.writing__errors__tagTooLong
import tech.ghemotoc.ui.resources.writing__newStory__addSuggestedTag
import tech.ghemotoc.ui.resources.writing__newStory__removeTag
import tech.ghemotoc.ui.resources.writing__newStory__suggestedTags
import tech.ghemotoc.ui.resources.writing__newStory__tagPlaceholder
import tech.ghemotoc.ui.resources.writing__newStory__tags
import tech.ghemotoc.ui.resources.writing__newStory__tagsFull
import tech.ghemotoc.ui.theme.GhemotocSpace

/** How many tags are suggested at once. */
private const val MOST_SUGGESTED = 8

/** From how many typed letters the suggestions follow the typing. */
private const val LETTERS_TO_FOLLOW = 2

/**
 * The tags being changed.
 *
 * @property tags the story's tags.
 * @property typed a tag that isn't added yet.
 */
data class TagDraft(val tags: List<String> = emptyList(), val typed: String = "") {
    /** With [typed] added too, for a writer who goes on without pressing Done. */
    val everyTag: List<String> get() = tags.withTags(typed)

    /** True when the typed tag has too many letters, so it can't be added. */
    val isTooLong: Boolean get() = hasLongTag(typed)

    /** After a key: a comma adds the tag before it. */
    fun typing(text: String): TagDraft =
        if (text.any { it == ',' || it == '\n' } && !hasLongTag(text)) TagDraft(tags.withTags(text)) else copy(typed = text)

    /** Adds what is typed, unless it is too long. */
    fun added(): TagDraft = if (isTooLong) this else TagDraft(everyTag)
}

/**
 * The tags to suggest: the ones that match what is typed, or else the ones staff recommend.
 *
 * @param language the app's language; a tag shows in it when it has a name there.
 */
fun suggestedTags(known: List<KnownTag>, draft: TagDraft, language: String): List<KnownTag> {
    if (draft.tags.size >= MOST_TAGS) return emptyList()
    val free = known.filter { tag -> draft.tags.none { isSameTag(it, tag.name) } }
    val typed = draft.typed.trim().inPlainLetters()
    val fitting = if (typed.length < LETTERS_TO_FOLLOW) {
        free.filter { it.isRecommended }
    } else {
        // The ones that begin with the letters come first.
        free.filter { typed in it.nameIn(language).inPlainLetters() }
            .sortedBy { !it.nameIn(language).inPlainLetters().startsWith(typed) }
    }
    return fitting.take(MOST_SUGGESTED)
}

/** The whole part. @param known the tags people already use. */
@Composable
internal fun TagsField(draft: TagDraft, known: List<KnownTag>, modifier: Modifier = Modifier, onChange: (TagDraft) -> Unit) {
    val name = stringResource(Res.string.writing__newStory__tags)
    val language = interfaceLanguage()
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.labelToField)) {
        FieldLabel(name)
        if (draft.tags.isNotEmpty()) {
            ChipRow {
                draft.tags.forEach { tag ->
                    val shown = known.firstOrNull { isSameTag(it.name, tag) }?.nameIn(language) ?: tag
                    RemoveChip(shown, stringResource(Res.string.writing__newStory__removeTag, shown)) {
                        onChange(draft.copy(tags = draft.tags - tag))
                    }
                }
            }
        }
        val isFull = draft.tags.size >= MOST_TAGS
        val problem = stringResource(Res.string.writing__errors__tagTooLong).takeIf { draft.isTooLong }
        if (!isFull) {
            FieldBox(
                draft.typed,
                onValueChange = { onChange(draft.typing(it)) },
                spokenName = name,
                modifier = modifier,
                typing = FieldTyping(KeyboardOptions(imeAction = ImeAction.Done), onKeyboardDone = { onChange(draft.added()) }),
                problem = problem,
                placeholder = stringResource(Res.string.writing__newStory__tagPlaceholder),
            )
        }
        when {
            problem != null -> ProblemLine(problem)
            isFull -> HintLine(stringResource(Res.string.writing__newStory__tagsFull, MOST_TAGS))
            else -> HintLine(stringResource(Res.string.appReader__placeInBook, draft.tags.size, MOST_TAGS))
        }
        Suggestions(suggestedTags(known, draft, language), language) { onChange(TagDraft(draft.tags + it.name)) }
    }
}

/** Tags to add with a tap. */
@Composable
private fun Suggestions(tags: List<KnownTag>, language: String, onAdd: (KnownTag) -> Unit) {
    if (tags.isEmpty()) return
    FieldLabel(stringResource(Res.string.writing__newStory__suggestedTags))
    ChipRow {
        tags.forEach { tag ->
            val name = tag.nameIn(language)
            AddChip(name, stringResource(Res.string.writing__newStory__addSuggestedTag, name)) { onAdd(tag) }
        }
    }
}
