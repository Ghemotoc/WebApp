/*
 * A guide's words as parts the reader draws (S1-E16-27).
 * Who calls it: GuidePage.
 * What it calls next: GuideBlockWords for a step's blocks; the reader's own Markdown (chapterParts), so a mark means the same in a guide
 * and in a chapter. GuideTextTest covers it.
 */
package tech.ghemotoc.ui.guides

import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.ui.reader.ChapterPart
import tech.ghemotoc.ui.reader.TextRun
import tech.ghemotoc.ui.reader.chapterParts

/** Stands for the app's name in the website's content, so that a new name needs no new content. */
private const val NAME_TOKEN = "{{productName}}"

/** The level of a step's heading, the larger of the reader's two. */
private const val STEP_LEVEL = 2

/** The website's words with the app's name filled in. */
fun filled(words: String): String = words.replace(NAME_TOKEN, GhemotocBrand.productName)

/**
 * The text before the exercise.
 *
 * @property parts the intro, then each step's heading and words.
 * @property exampleAfter the part the classic example stands under: the last of the first step.
 */
class GuideText(val parts: List<ChapterPart>, val exampleAfter: Int)

/** The text of [guide]. @param slip the word before a crossed-out line. */
fun guideText(guide: GuideContent, slip: String): GuideText {
    val intro = guideParts(guide.intro)
    val steps = guide.steps.map { step ->
        val heading = ChapterPart.Heading(STEP_LEVEL, listOf(TextRun.Words(filled(step.heading))))
        listOf(heading) + withBlocks(guideParts(step.body), step.readableBlocks, slip)
    }
    return GuideText(intro + steps.flatten(), exampleAfter = intro.size + steps.firstOrNull().orEmpty().size - 1)
}

/** The parts of a piece of Markdown, none for no words. The website's own links have no site in front; here they need it. */
internal fun guideParts(markdown: String?): List<ChapterPart> =
    if (markdown.isNullOrBlank()) emptyList() else chapterParts(filled(markdown).replace("](/", "](${GhemotocBrand.siteUrl}/"))
