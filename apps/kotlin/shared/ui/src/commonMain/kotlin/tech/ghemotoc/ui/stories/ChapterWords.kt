/*
 * What a chapter is called, on its own and inside a sentence (APPS-HUB-1; the website's src/lib/chapter-kinds.ts).
 * Who calls it: Home's Continue reading card, the Library, the reader and the story page.
 * What it calls next: the generated texts common.chapterKinds.
 *
 * Only a plain chapter has a number; a prologue, an epilogue and the other kinds go by name
 * (CHAPTER-KINDS).
 */
package tech.ghemotoc.ui.stories

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appLibrary__poemNumber
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__acknowledgements
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__afterword
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__appendix
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__authors_note
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__chapter
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__epilogue
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__foreword
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__glossary
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__interlude
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__introduction
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__notes
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__part
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__preface
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__prologue
import tech.ghemotoc.ui.resources.common__chapterKinds__inSentence__references
import tech.ghemotoc.ui.resources.common__chapterKinds__names__acknowledgements
import tech.ghemotoc.ui.resources.common__chapterKinds__names__afterword
import tech.ghemotoc.ui.resources.common__chapterKinds__names__appendix
import tech.ghemotoc.ui.resources.common__chapterKinds__names__authors_note
import tech.ghemotoc.ui.resources.common__chapterKinds__names__chapter
import tech.ghemotoc.ui.resources.common__chapterKinds__names__epilogue
import tech.ghemotoc.ui.resources.common__chapterKinds__names__foreword
import tech.ghemotoc.ui.resources.common__chapterKinds__names__glossary
import tech.ghemotoc.ui.resources.common__chapterKinds__names__interlude
import tech.ghemotoc.ui.resources.common__chapterKinds__names__introduction
import tech.ghemotoc.ui.resources.common__chapterKinds__names__notes
import tech.ghemotoc.ui.resources.common__chapterKinds__names__part
import tech.ghemotoc.ui.resources.common__chapterKinds__names__preface
import tech.ghemotoc.ui.resources.common__chapterKinds__names__prologue
import tech.ghemotoc.ui.resources.common__chapterKinds__names__references
import tech.ghemotoc.ui.resources.library__lists__page__chapterNumberOnly

/** The kind of a plain, numbered chapter. */
const val NUMBERED_CHAPTER = "chapter"

/** Each kind's name inside a sentence ("the prologue"). */
private val namesInSentence: Map<String, StringResource> = mapOf(
    NUMBERED_CHAPTER to Res.string.common__chapterKinds__inSentence__chapter,
    "prologue" to Res.string.common__chapterKinds__inSentence__prologue,
    "epilogue" to Res.string.common__chapterKinds__inSentence__epilogue,
    "foreword" to Res.string.common__chapterKinds__inSentence__foreword,
    "preface" to Res.string.common__chapterKinds__inSentence__preface,
    "introduction" to Res.string.common__chapterKinds__inSentence__introduction,
    "afterword" to Res.string.common__chapterKinds__inSentence__afterword,
    "authors_note" to Res.string.common__chapterKinds__inSentence__authors_note,
    "appendix" to Res.string.common__chapterKinds__inSentence__appendix,
    "notes" to Res.string.common__chapterKinds__inSentence__notes,
    "glossary" to Res.string.common__chapterKinds__inSentence__glossary,
    "acknowledgements" to Res.string.common__chapterKinds__inSentence__acknowledgements,
    "references" to Res.string.common__chapterKinds__inSentence__references,
    "part" to Res.string.common__chapterKinds__inSentence__part,
    "interlude" to Res.string.common__chapterKinds__inSentence__interlude,
)

/** The name of [kind] inside a sentence; "the chapter" for a kind this version doesn't know. */
fun chapterNameInSentence(kind: String): StringResource =
    namesInSentence[kind] ?: Res.string.common__chapterKinds__inSentence__chapter

/** Each named kind's own name ("Prologue"). */
private val names: Map<String, StringResource> = mapOf(
    NUMBERED_CHAPTER to Res.string.common__chapterKinds__names__chapter,
    "prologue" to Res.string.common__chapterKinds__names__prologue,
    "epilogue" to Res.string.common__chapterKinds__names__epilogue,
    "foreword" to Res.string.common__chapterKinds__names__foreword,
    "preface" to Res.string.common__chapterKinds__names__preface,
    "introduction" to Res.string.common__chapterKinds__names__introduction,
    "afterword" to Res.string.common__chapterKinds__names__afterword,
    "authors_note" to Res.string.common__chapterKinds__names__authors_note,
    "appendix" to Res.string.common__chapterKinds__names__appendix,
    "notes" to Res.string.common__chapterKinds__names__notes,
    "glossary" to Res.string.common__chapterKinds__names__glossary,
    "acknowledgements" to Res.string.common__chapterKinds__names__acknowledgements,
    "references" to Res.string.common__chapterKinds__names__references,
    "part" to Res.string.common__chapterKinds__names__part,
    "interlude" to Res.string.common__chapterKinds__names__interlude,
)

/** Every kind a chapter can be, in the order the website lists them. */
internal val chapterKinds: List<String> = names.keys.toList()

/** The name of [kind] on its own; "Chapter" for a kind this version doesn't know. */
fun chapterKindName(kind: String): StringResource = names[kind] ?: Res.string.common__chapterKinds__names__chapter

/** "Chapter 14", "Poem 3" or "Prologue". */
@Composable
internal fun chapterWords(story: StoryCardAnswer, kind: String, number: Int?): String = when {
    number == null -> stringResource(chapterKindName(kind))
    story.isPoetry -> stringResource(Res.string.appLibrary__poemNumber, number)
    else -> stringResource(Res.string.library__lists__page__chapterNumberOnly, number)
}
