/*
 * The rules behind the Atlas pages (S1-E16-28): which relationships clash, how one is worded, and
 * the order of chapters and events. The website has the same in relationshipClash.ts,
 * familyWords.ts, boardColumns.ts, timeline.ts and worldEntries.ts of src/features/atlas/lib/.
 * Who calls it: the Atlas and Story world screens.
 * What it calls next: nothing.
 */
package tech.ghemotoc.data

private const val PARENT = "parent_of"
private const val SIBLING = "sibling_of"
private const val PARTNER = "partner_of"
private const val COUSIN = "cousin_of"

/** The kind the writer names in their own words. */
const val CUSTOM_KIND = "custom"

/** The kinds a member can pick, in the website's order. */
val relationshipKinds: List<String> = listOf(
    PARENT, SIBLING, PARTNER, COUSIN, "loves", "made", "friend_of", "ally_of", "mentors", "works_for", "enemy_of", "resents", "killed",
)

/** The family kinds that can't both be true of the same two people. */
private val familyKinds = setOf(PARENT, SIBLING, PARTNER, COUSIN)

/** The kinds that say the same thing whichever way they are read. */
private val evenKinds = setOf(SIBLING, PARTNER, COUSIN, "friend_of", "ally_of", "enemy_of")

/** The category of everything that is in no other (relationshipCategories.ts on the website). */
private const val OTHER_CATEGORY = "other"

/** Which category a kind belongs to; the writer's own words are in "other". */
private val categoryOfKind = mapOf(
    PARENT to "family", SIBLING to "family", PARTNER to "family", COUSIN to "family",
    "loves" to "love", "made" to "lineage",
    "friend_of" to "allies", "ally_of" to "allies", "mentors" to "allies", "works_for" to "allies",
    "enemy_of" to "conflict", "resents" to "conflict", "killed" to "conflict",
)

/** The eight colors a category can have, in the website's order. */
val relationshipSwatches: List<String> = listOf("blue", "pink", "yellow", "aqua", "orange", "violet", "green", "red")

/** Each category's color until the writer picks another. */
private val usualSwatches =
    mapOf("family" to "blue", "love" to "pink", "lineage" to "yellow", "allies" to "aqua", "conflict" to "orange", OTHER_CATEGORY to "violet")

/** The category of a relationship of this [kind]. */
fun categoryOf(kind: String): String = categoryOfKind[kind] ?: OTHER_CATEGORY

/** The color of [category]: the writer's pick, or its usual one when they picked none this app knows. */
fun swatchOf(category: String, picked: Map<String, String>): String =
    picked[category]?.takeIf { it in relationshipSwatches } ?: usualSwatches.getValue(category)

/** The furthest cousin and the most generations apart there are words for. */
private const val FURTHEST_COUSIN = 3

/** How many entries stand under an entry. */
private const val MORE_ENTRIES = 8

/** The relationship [new] says the opposite of, or null. A parent can't also be a sibling or a child. */
fun clashWith(new: NewRelationship, existing: List<AtlasRelationship>): AtlasRelationship? {
    if (new.kind !in familyKinds) return null
    return existing.firstOrNull { old ->
        val isSameWay = old.from == new.from && old.to == new.to
        val isOtherWay = old.from == new.to && old.to == new.from
        val isOtherKind = old.kind in familyKinds && old.kind != new.kind
        val isBothParents = isOtherWay && old.kind == PARENT && new.kind == PARENT
        ((isSameWay || isOtherWay) && isOtherKind) || isBothParents
    }
}

/** True when [new] is already there, in either direction for a kind that reads the same both ways. */
fun isAlreadyThere(new: NewRelationship, existing: List<AtlasRelationship>): Boolean =
    new.kind != CUSTOM_KIND && existing.any { old ->
        val isSameWay = old.from == new.from && old.to == new.to
        val isOtherWay = old.from == new.to && old.to == new.from
        old.kind == new.kind && (isSameWay || (isOtherWay && new.kind in evenKinds))
    }

/**
 * How a relationship reads from one side.
 *
 * @property sentence which sentence says it: its kind, "child_of" for a child, and for family the
 * gender after it, as in "parent_of_she".
 * @property isFlipped true when the sentence begins with the character the relationship points to.
 */
data class RelationshipWording(val sentence: String, val isFlipped: Boolean)

/** How [link] reads on the page of the character [tellerId]. @property genderOf a character's gender. */
fun wordingFor(link: AtlasRelationship, tellerId: String, genderOf: (String) -> String?): RelationshipWording {
    val isSecond = link.to == tellerId
    val ending = when (genderOf(tellerId)) {
        "she" -> "_she"
        "he" -> "_he"
        else -> ""
    }
    return when (link.kind) {
        PARENT -> RelationshipWording((if (isSecond) "child_of" else PARENT) + ending, isSecond)
        SIBLING -> RelationshipWording(SIBLING + ending, isSecond)
        else -> RelationshipWording(link.kind, isFlipped = false)
    }
}

/** Which cousin and how many generations apart, inside what there are words for; no generations is 0. */
fun cousinSteps(link: AtlasRelationship): Pair<Int, Int> =
    (link.cousinDegree ?: 1).coerceIn(1, FURTHEST_COUSIN) to (link.cousinRemoved ?: 0).coerceIn(0, FURTHEST_COUSIN)

/** The number of each numbered chapter by its code; a prologue has none and moves none. */
fun chapterNumbers(chapters: List<AtlasChapter>): Map<String, Int> =
    chapters.sortedBy { it.position }.filter { it.kind == AtlasChapter.NUMBERED }.mapIndexed { index, it -> it.code to index + 1 }.toMap()

/** The chapters of one act. @property act null for those in no act. */
data class ActChapters(val act: StoryAct?, val chapters: List<AtlasChapter>)

/** The story act by act; the chapters in no act come last, and only when there are some. */
fun chaptersByAct(storyline: Storyline): List<ActChapters> {
    val chapters = storyline.chapters.sortedBy { it.position }
    val acts = storyline.acts.sortedBy { it.position }
    val actIds = acts.map { it.id }.toSet()
    val inNone = chapters.filter { it.actId !in actIds }
    return acts.map { act -> ActChapters(act, chapters.filter { it.actId == act.id }) } +
        listOfNotNull(ActChapters(null, inNone).takeIf { inNone.isNotEmpty() })
}

/** One line of the timeline: an event, or a chapter with a place in time. */
sealed interface TimelineItem {
    val sortValue: Double

    data class Event(val event: StoryEvent) : TimelineItem {
        override val sortValue: Double get() = event.sortValue
    }

    data class Chapter(val chapter: AtlasChapter, override val sortValue: Double) : TimelineItem
}

/** Events and dated chapters, earliest first; at the same moment the event stands first. */
fun timelineOf(storyline: Storyline): List<TimelineItem> {
    val events = storyline.events.map { TimelineItem.Event(it) }
    val chapters = storyline.chapters.sortedBy { it.position }.mapNotNull { chapter ->
        chapter.worldSort?.let { TimelineItem.Chapter(chapter, it) }
    }
    return (events + chapters).sortedBy { it.sortValue }
}

/** Other entries to read after the one with [entryId]: those of its section first. */
fun moreEntries(sections: List<SharedSection>, entryId: String): List<WorldEntry> {
    val own = sections.filter { section -> section.entries.any { it.id == entryId } }
    return (own + (sections - own.toSet())).flatMap { it.entries }.filter { it.id != entryId }.take(MORE_ENTRIES)
}
