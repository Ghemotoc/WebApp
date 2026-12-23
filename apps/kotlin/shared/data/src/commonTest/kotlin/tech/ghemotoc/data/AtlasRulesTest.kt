/*
 * Tests the rules behind the Atlas pages (S1-E16-28), with the website's own cases
 * (relationshipClash.test.ts, familyWords.test.ts, timeline.test.ts, boardColumns.test.ts).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

class AtlasRulesTest {
    private fun link(from: String, to: String, kind: String) = AtlasRelationship(from + to, from, to, kind)

    private val parent = link("ana", "vali", "parent_of")

    @Test
    fun twoDifferentFamilyTiesBetweenTheSamePeopleClash() {
        assertEquals(parent, clashWith(NewRelationship("vali", "ana", "sibling_of"), listOf(parent)))
        assertEquals(parent, clashWith(NewRelationship("vali", "ana", "parent_of"), listOf(parent)))
    }

    @Test
    fun theSameTieAndTiesOutsideTheFamilyDoNotClash() {
        assertNull(clashWith(NewRelationship("ana", "vali", "parent_of"), listOf(parent)))
        assertNull(clashWith(NewRelationship("ana", "vali", "resents"), listOf(parent)))
        assertNull(clashWith(NewRelationship("ana", "marin", "sibling_of"), listOf(parent)))
    }

    @Test
    fun aFriendshipIsAlreadyThereWhicheverWayItIsRead() {
        val friends = listOf(link("ana", "vali", "friend_of"), link("ana", "vali", "loves"), link("ana", "vali", "custom"))
        assertTrue(isAlreadyThere(NewRelationship("vali", "ana", "friend_of"), friends))
        assertFalse(isAlreadyThere(NewRelationship("vali", "ana", "loves"), friends))
        assertFalse(isAlreadyThere(NewRelationship("ana", "vali", "custom"), friends))
    }

    @Test
    fun familyWordsFollowTheOneWhosePageItIs() {
        val genders = mapOf("ana" to "she", "vali" to "he")
        assertEquals(RelationshipWording("parent_of_she", false), wordingFor(parent, "ana", genders::get))
        assertEquals(RelationshipWording("child_of_he", true), wordingFor(parent, "vali", genders::get))
        assertEquals(RelationshipWording("sibling_of", true), wordingFor(link("ana", "x", "sibling_of"), "x", genders::get))
        assertEquals(RelationshipWording("mentors", false), wordingFor(link("ana", "vali", "mentors"), "vali", genders::get))
    }

    @Test
    fun aCousinWithoutStepsIsAFirstCousin() {
        assertEquals(1 to 0, cousinSteps(link("a", "b", "cousin_of")))
        assertEquals(3 to 3, cousinSteps(link("a", "b", "cousin_of").copy(cousinDegree = 7, cousinRemoved = 9)))
    }

    private val storyline = Storyline(
        chapters = listOf(
            AtlasChapter("c0", position = 1, kind = "prologue"),
            AtlasChapter("c1", position = 2, actId = "a1", worldSort = 5.0),
            AtlasChapter("c2", position = 3, actId = "a2"),
        ),
        acts = listOf(StoryAct("a2", "Below", 2), StoryAct("a1", "Above", 1)),
        events = listOf(StoryEvent("e2", "Later", sortValue = 5.0), StoryEvent("e1", "Earlier", sortValue = 1.5)),
    )

    @Test
    fun aPrologueHasNoNumberAndMovesNone() {
        assertEquals(mapOf("c1" to 1, "c2" to 2), chapterNumbers(storyline.chapters))
    }

    @Test
    fun chaptersStandUnderTheirActAndTheRestLast() {
        val shown = chaptersByAct(storyline).map { it.act?.name to it.chapters.map(AtlasChapter::code) }
        assertEquals(listOf("Above" to listOf("c1"), "Below" to listOf("c2"), null to listOf("c0")), shown)
    }

    @Test
    fun theTimelineMixesEventsAndDatedChaptersEarliestFirst() {
        val names = timelineOf(storyline).map { if (it is TimelineItem.Event) it.event.id else (it as TimelineItem.Chapter).chapter.code }
        assertEquals(listOf("e1", "e2", "c1"), names)
    }

    @Test
    fun moreEntriesBeginWithTheSameSection() {
        val sections = listOf(
            SharedSection("s1", entries = listOf(WorldEntry("one", title = "One"))),
            SharedSection("s2", entries = listOf(WorldEntry("two", title = "Two"), WorldEntry("three", title = "Three"))),
        )
        assertEquals(listOf("three", "one"), moreEntries(sections, "two").map { it.id })
    }
}
