/*
 * The small rules behind a new story and Story settings: what is still missing, tags, places,
 * covers, ratings of a poem and the days of a deleted story (S1-E16-35).
 * Who calls it: the Android unit tests. The windows themselves are tested in OwnStoryWalk.
 */
package tech.ghemotoc.android.ownstory

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlin.time.Instant
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.CoverKind
import tech.ghemotoc.core.database.CoverStyle
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.data.DeletedStory
import tech.ghemotoc.data.KnownTag
import tech.ghemotoc.data.StoryCoverLook
import tech.ghemotoc.ui.ownstory.MissingBasic
import tech.ghemotoc.ui.ownstory.Place
import tech.ghemotoc.ui.ownstory.TagDraft
import tech.ghemotoc.ui.ownstory.blurbGaps
import tech.ghemotoc.ui.ownstory.goneOn
import tech.ghemotoc.ui.ownstory.inStyle
import tech.ghemotoc.ui.ownstory.isTitleTyped
import tech.ghemotoc.ui.ownstory.placesNamed
import tech.ghemotoc.ui.ownstory.suggestedTags
import tech.ghemotoc.ui.ownstory.titleGaps
import tech.ghemotoc.ui.write.poemRatings

class OwnStoryRulesTest {
    @Test
    fun `a story needs a title and a blurb`() {
        assertEquals(setOf(MissingBasic.Title), titleGaps("  "))
        assertEquals(setOf(MissingBasic.TitleTooLong), titleGaps("a".repeat(500)))
        assertEquals(emptySet(), titleGaps("Harbor lights"))
        assertEquals(setOf(MissingBasic.Blurb), blurbGaps(" "))
        assertEquals(emptySet(), blurbGaps("A town."))
    }

    @Test
    fun `a comma adds the tag before it, and a tag that is too long stays in the field`() {
        assertEquals(TagDraft(listOf("sea")), TagDraft().typing("sea,"))
        assertEquals(TagDraft(typed = "se"), TagDraft().typing("se"))
        val tooLong = TagDraft(typed = "a".repeat(41))
        assertTrue(tooLong.isTooLong)
        assertEquals(tooLong, tooLong.added())
    }

    @Test
    fun `a tag that is typed and not added yet still counts`() {
        assertEquals(listOf("sea", "ghosts"), TagDraft(listOf("sea"), typed = "ghosts").everyTag)
    }

    @Test
    fun `the suggestions follow the typed letters and leave out the story's own tags`() {
        val known = listOf(KnownTag("slow burn", isRecommended = true), KnownTag("sea"), KnownTag("deep sea"))
        fun names(draft: TagDraft) = suggestedTags(known, draft, "en").map { it.name }
        assertEquals(listOf("slow burn"), names(TagDraft()))
        assertEquals(listOf("sea", "deep sea"), names(TagDraft(typed = "se")))
        assertEquals(listOf("deep sea"), names(TagDraft(listOf("Sea"), typed = "se")))
        assertEquals(emptyList(), names(TagDraft((1..10).map { "tag $it" })))
    }

    @Test
    fun `a country is found without its accents, and names that begin with the letters come first`() {
        val places = listOf(Place("AT", "Österreich"), Place("RO", "Rumänien"), Place("FR", "Frankreich"), Place("RE", "Réunion"))
        assertEquals(listOf("AT"), placesNamed(places, "oster").map { it.code })
        assertEquals(listOf("RE", "AT", "FR"), placesNamed(places, "re").map { it.code })
        assertEquals(emptyList(), placesNamed(places, " "))
    }

    @Test
    fun `an automatic cover with a big title becomes a drawn one, and a label stays automatic`() {
        val automatic = StoryCoverLook()
        assertEquals(CoverKind.AUTOMATIC, automatic.inStyle(CoverStyle.LABEL, "id").kind)
        val drawn = automatic.inStyle(CoverStyle.BIG_TITLE, "id")
        assertEquals(CoverKind.DRAWN, drawn.kind)
        assertNotNull(drawn.design)
        assertEquals(CoverKind.UPLOAD, automatic.inStyle(CoverStyle.PICTURE, "id").kind)
    }

    @Test
    fun `a poem can only be rated higher than its book, and only an adult can rate it adult`() {
        assertEquals(listOf(null, StoryRating.V16_PLUS, StoryRating.V18_PLUS), poemRatings(StoryRating.ALL_AGES, AgeBand.V18_PLUS))
        assertEquals(listOf(null, StoryRating.V16_PLUS), poemRatings(StoryRating.V13_PLUS, AgeBand.V16_TO_17))
        assertEquals(listOf<StoryRating?>(null), poemRatings(StoryRating.V18_PLUS, AgeBand.V18_PLUS))
    }

    @Test
    fun `the title has to be typed as it is, and the phone's curly quotes count as plain ones`() {
        assertTrue(isTitleTyped(" Ana’s lamp ", "Ana's lamp"))
        assertFalse(isTitleTyped("ana's lamp", "Ana's lamp"))
        assertFalse(isTitleTyped("", "Ana's lamp"))
    }

    @Test
    fun `a deleted story is gone for good after 30 days`() {
        val deleted = DeletedStory("harbor", "Harbor lights", "2026-12-28T10:00:00Z")
        assertEquals(Instant.parse("2027-01-27T10:00:00Z"), deleted.goneOn())
        assertNull(deleted.copy(deletedAt = "soon").goneOn())
    }
}
