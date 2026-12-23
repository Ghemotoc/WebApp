/*
 * What a chapter is called inside a sentence (APPS-HUB-1; the website's src/lib/chapter-kinds.ts).
 * Who calls it: Home's Continue reading card, and later the reader and the story page.
 * What it calls next: the generated texts common.chapterKinds.inSentence.
 *
 * Only a plain chapter has a number; a prologue, an epilogue and the other kinds go by name
 * (CHAPTER-KINDS).
 */
package tech.ghemotoc.ui.stories

import org.jetbrains.compose.resources.StringResource
import tech.ghemotoc.ui.resources.Res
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
