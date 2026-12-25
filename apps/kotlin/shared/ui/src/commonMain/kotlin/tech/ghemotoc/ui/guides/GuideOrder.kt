/*
 * The order of the guides, and which come next after one (S1-E16-27; Kotlin port of the website's
 * src/features/guides/lib/arrangeGuides.ts).
 * Who calls it: GuidesRepository for the list and GuidePage for "Next".
 * What it calls next: nothing. GuideOrderTest covers it.
 */
package tech.ghemotoc.ui.guides

import tech.ghemotoc.data.map

/** The entry that holds the words of the website's own Guides page; it is no area. */
private const val HOME_ENTRY = "home"

/** The most guides under "Next". */
private const val MOST_NEXT = 2

/**
 * Puts the guides in their areas.
 *
 * @param areas the live areas by their address.
 * @param guides the live guides; one whose area isn't live is left out, as on the website.
 * @return the areas that have a guide, in the order the team gave them.
 */
fun guideAreas(areas: Map<String, GuideAreaContent>, guides: List<Guide>): List<GuideArea> =
    areas.filterKeys { it != HOME_ENTRY }.entries
        .sortedWith(compareBy({ it.value.order }, { it.key }))
        .map { (key, area) ->
            val inArea = guides.filter { it.content.area == key }
            GuideArea(key, area.title, inArea.sortedWith(compareBy({ it.content.order }, { it.key })))
        }
        .filter { it.guides.isNotEmpty() }

/**
 * What to read after [guide]: the ones the team picked, or else the next in its area, going round
 * to the area's first.
 */
fun nextGuides(guide: Guide, areas: List<GuideArea>): List<Guide> {
    val others = areas.flatMap { it.guides }.filter { it.key != guide.key }
    val picked = guide.content.related.mapNotNull { key -> others.find { it.key == key } }
    if (picked.isNotEmpty()) return picked.take(MOST_NEXT)
    val sameArea = areas.find { it.key == guide.content.area }?.guides.orEmpty()
    val place = sameArea.indexOfFirst { it.key == guide.key }
    return (sameArea.drop(place + 1) + sameArea.take(place.coerceAtLeast(0))).take(MOST_NEXT)
}
