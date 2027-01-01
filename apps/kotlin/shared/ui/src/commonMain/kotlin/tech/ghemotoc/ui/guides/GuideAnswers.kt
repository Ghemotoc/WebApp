/*
 * What the database says about the writing guides (S1-E16-27; the website's src/schemas/guides.ts).
 * Who calls it: GuidesRepository reads these; the two guide screens draw them.
 * What it calls next: nothing.
 *
 * The words of a guide live only in the website's content (CLAUDE.md rule 4), so a new guide shows
 * in the app the day it goes live, with no new version of the app.
 */
package tech.ghemotoc.ui.guides

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject

/**
 * One numbered step.
 *
 * @property body in the safe Markdown subset.
 * @property blocks its scenes, cards and lists, read one by one (guideBlocks), so that one this app
 * doesn't know never hides the guide (S1-E16-45).
 */
@Serializable
data class GuideStep(val heading: String, val body: String, val blocks: JsonElement? = null)

/**
 * A classic that shows the lesson at work.
 *
 * @property link one of the website's addresses, or empty.
 * @property heading what to look for in it; a guide with blocks has it.
 * @property quote a line from the classic.
 */
@Serializable
data class GuideExample(
    val title: String,
    val author: String,
    val text: String,
    val link: String = "",
    val heading: JsonElement? = null,
    val quote: JsonElement? = null,
) {
    /** True in a guide with a challenge: there the classic stands after the exercise, as on the website. */
    val isBook: Boolean get() = heading.words() != null || quote.words() != null
}

/**
 * The exercise at the end. Only [text] is always there; the rest came with S1-E11-125 and is read
 * piece by piece, because a guide never disappears for an extra.
 *
 * @property text the situation.
 * @property limit how long the piece may be.
 * @property rules what it has to keep to.
 * @property timePoints what happens when.
 * @property question what to ask of it afterwards.
 * @property sample the team's own answer.
 * @property explanation why the sample works.
 */
@Serializable
data class GuideExercise(
    val text: String,
    val title: String = "",
    val limit: JsonElement? = null,
    val rules: JsonElement? = null,
    val timePoints: JsonElement? = null,
    val question: JsonElement? = null,
    val sample: JsonElement? = null,
    val explanation: JsonElement? = null,
)

/**
 * A guide as it is kept.
 *
 * @property area the address of its area.
 * @property order its place in the area, smallest first.
 * @property minutes about how long it takes to read.
 * @property intro the paragraphs before the steps, in the safe Markdown subset.
 * @property related the guides the team picked for "Next", by their address.
 */
@Serializable
data class GuideContent(
    val title: String,
    val area: String,
    val order: Int,
    val minutes: Int,
    val intro: String,
    val steps: List<GuideStep>,
    val example: GuideExample? = null,
    val tryIt: GuideExercise,
    val related: List<String> = emptyList(),
)

/** An area of the guides, such as "Characters". */
@Serializable
data class GuideAreaContent(val title: String, val order: Int)

/** A row of published_guides() or website_content(). @property content read on its own, so one that doesn't fit breaks no list. */
@Serializable
data class GuideRow(
    @SerialName("entry_key") val key: String,
    @SerialName("language_code") val languageCode: String,
    val content: JsonObject,
)

/** A live guide. @property languageCode the language it is in: English while a translation is missing. */
data class Guide(val key: String, val languageCode: String, val content: GuideContent) {
    /** Its page on the website. */
    val sitePath: String get() = "/guides/${content.area}/$key"
}

/** An area with its guides, in the order they are best read. */
data class GuideArea(val key: String, val title: String, val guides: List<Guide>)
