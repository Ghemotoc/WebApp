/*
 * Finds the photos of a recipe or a how-to guide with their descriptions (S1-E16-15; the website's
 * LayoutPictureView.tsx, S1-E3-14).
 * Who calls it: the reader, before it draws the photo of the dish and the photos of the steps.
 * What it calls next: nothing. The reader hands each photo's `answer` to PictureRepository.view(),
 * as it does for a picture in the text.
 *
 * The fields say only where a photo goes and what it shows. Its state and its file come from the
 * chapter's own pictures, so a photo that a moderator removed is removed here too (CLAUDE.md
 * rules 6 and 19).
 */
package tech.ghemotoc.data

import tech.ghemotoc.core.api.ChapterAnswer
import tech.ghemotoc.core.api.PictureStateAnswer

/**
 * One photo in the fields.
 *
 * @property pictureId the picture's ID, for its report.
 * @property description the writer's alt text.
 * @property answer the picture as the database described it; null when the chapter left it out,
 *   which counts as still in its check.
 */
data class LayoutPhoto(val pictureId: String, val description: String, val answer: PictureStateAnswer?)

/**
 * The photos of a chapter laid out by its fields.
 *
 * @property result the finished dish or thing, drawn first; null when the writer added none.
 * @property steps one entry for each step, in the same order; null for a step without a photo.
 */
data class LayoutPhotos(val result: LayoutPhoto? = null, val steps: List<LayoutPhoto?> = emptyList())

/**
 * The photos in [fields], which [readLayoutFields] read from this chapter.
 *
 * @return the photos; empty for a chapter that is drawn from its text, where they already stand.
 */
fun ChapterAnswer.layoutPhotos(fields: ChapterLayoutFields): LayoutPhotos = when (fields) {
    is ChapterLayoutFields.Recipe -> LayoutPhotos(
        result = fields.fields.picture?.let { photo(it.id, it.alt) },
        steps = fields.fields.steps.map { step -> step.picture?.let { photo(it.id, it.alt) } },
    )
    is ChapterLayoutFields.HowTo -> LayoutPhotos(
        result = fields.fields.picture?.let { photo(it.id, it.alt) },
        steps = fields.fields.steps.map { step -> step.picture?.let { photo(it.id, it.alt) } },
    )
    ChapterLayoutFields.None, ChapterLayoutFields.NeedsNewerApp -> LayoutPhotos()
}

/** The photo with this ID, joined with what the chapter says about it. */
private fun ChapterAnswer.photo(pictureId: String, description: String) =
    LayoutPhoto(pictureId, description, pictures[pictureId])
