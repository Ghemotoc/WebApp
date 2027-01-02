/*
 * How a relationship reads: "Ana is the sister of Dan" (S1-E16-28; the website's own sentences).
 * Who calls it: CharacterPage, the window that adds a relationship and the readers' pages.
 * What it calls next: wordingFor() in AtlasRules, and the app texts.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.AtlasCharacter
import tech.ghemotoc.data.AtlasRelationship
import tech.ghemotoc.data.CUSTOM_KIND
import tech.ghemotoc.data.cousinSteps
import tech.ghemotoc.data.wordingFor
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__connections__add__customOption
import tech.ghemotoc.ui.resources.atlas__connections__cousin__degree1
import tech.ghemotoc.ui.resources.atlas__connections__cousin__degree2
import tech.ghemotoc.ui.resources.atlas__connections__cousin__degree3
import tech.ghemotoc.ui.resources.atlas__connections__cousin__removed1
import tech.ghemotoc.ui.resources.atlas__connections__cousin__removed2
import tech.ghemotoc.ui.resources.atlas__connections__cousin__removed3
import tech.ghemotoc.ui.resources.atlas__connections__kinds__ally_of
import tech.ghemotoc.ui.resources.atlas__connections__kinds__cousin_of
import tech.ghemotoc.ui.resources.atlas__connections__kinds__enemy_of
import tech.ghemotoc.ui.resources.atlas__connections__kinds__friend_of
import tech.ghemotoc.ui.resources.atlas__connections__kinds__killed
import tech.ghemotoc.ui.resources.atlas__connections__kinds__loves
import tech.ghemotoc.ui.resources.atlas__connections__kinds__made
import tech.ghemotoc.ui.resources.atlas__connections__kinds__mentors
import tech.ghemotoc.ui.resources.atlas__connections__kinds__parent_of
import tech.ghemotoc.ui.resources.atlas__connections__kinds__partner_of
import tech.ghemotoc.ui.resources.atlas__connections__kinds__resents
import tech.ghemotoc.ui.resources.atlas__connections__kinds__sibling_of
import tech.ghemotoc.ui.resources.atlas__connections__kinds__works_for
import tech.ghemotoc.ui.resources.atlas__connections__sentences__ally_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__child_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__child_of_he
import tech.ghemotoc.ui.resources.atlas__connections__sentences__child_of_she
import tech.ghemotoc.ui.resources.atlas__connections__sentences__cousin_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__custom
import tech.ghemotoc.ui.resources.atlas__connections__sentences__enemy_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__friend_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__killed
import tech.ghemotoc.ui.resources.atlas__connections__sentences__loves
import tech.ghemotoc.ui.resources.atlas__connections__sentences__made
import tech.ghemotoc.ui.resources.atlas__connections__sentences__mentors
import tech.ghemotoc.ui.resources.atlas__connections__sentences__parent_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__parent_of_he
import tech.ghemotoc.ui.resources.atlas__connections__sentences__parent_of_she
import tech.ghemotoc.ui.resources.atlas__connections__sentences__partner_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__resents
import tech.ghemotoc.ui.resources.atlas__connections__sentences__sibling_of
import tech.ghemotoc.ui.resources.atlas__connections__sentences__sibling_of_he
import tech.ghemotoc.ui.resources.atlas__connections__sentences__sibling_of_she
import tech.ghemotoc.ui.resources.atlas__connections__sentences__works_for

/** The sentence that also says which cousin. */
internal const val COUSIN_SENTENCE = "cousin_of"

/** The people of a story by their ID. */
internal class CastNames(characters: List<AtlasCharacter>) {
    private val byId = characters.associateBy { it.id }

    /** The name, or "" for someone who isn't in this list. */
    fun nameOf(characterId: String): String = byId[characterId]?.name.orEmpty()

    fun genderOf(characterId: String): String? = byId[characterId]?.gender

    fun find(characterId: String): AtlasCharacter? = byId[characterId]
}

/** The sentence as it reads on [tellerId]'s page. */
@Composable
internal fun relationshipSentence(link: AtlasRelationship, tellerId: String, cast: CastNames): String {
    // Seen from the second character, own words with a way back are told that way round.
    if (link.kind == CUSTOM_KIND && link.reverseLabel.isNotEmpty() && link.to == tellerId) {
        return stringResource(
            Res.string.atlas__connections__sentences__custom,
            cast.nameOf(link.to),
            link.reverseLabel,
            cast.nameOf(link.from),
        )
    }
    val wording = wordingFor(link, tellerId, cast::genderOf)
    val first = cast.nameOf(if (wording.isFlipped) link.to else link.from)
    val second = cast.nameOf(if (wording.isFlipped) link.from else link.to)
    return when (wording.sentence) {
        CUSTOM_KIND -> stringResource(Res.string.atlas__connections__sentences__custom, first, link.customLabel, second)
        COUSIN_SENTENCE -> stringResource(Res.string.atlas__connections__sentences__cousin_of, first, cousinWords(link), second)
        else -> stringResource(sentenceOf(wording.sentence), first, second)
    }
}

/** "second cousin once removed". */
@Composable
private fun cousinWords(link: AtlasRelationship): String = cousinNames(link).map { stringResource(it).trim() }.joinToString(" ")

/** "second cousin" and, when they are generations apart, "once removed". */
internal fun cousinNames(link: AtlasRelationship): List<StringResource> {
    val (degree, removed) = cousinSteps(link)
    val cousin = when (degree) {
        1 -> Res.string.atlas__connections__cousin__degree1
        2 -> Res.string.atlas__connections__cousin__degree2
        else -> Res.string.atlas__connections__cousin__degree3
    }
    val apart = when (removed) {
        0 -> null
        1 -> Res.string.atlas__connections__cousin__removed1
        2 -> Res.string.atlas__connections__cousin__removed2
        else -> Res.string.atlas__connections__cousin__removed3
    }
    return listOfNotNull(cousin, apart)
}

/** The family's sentences, then the others'. */
internal fun sentenceOf(kind: String): StringResource = when (kind) {
    "parent_of" -> Res.string.atlas__connections__sentences__parent_of
    "parent_of_she" -> Res.string.atlas__connections__sentences__parent_of_she
    "parent_of_he" -> Res.string.atlas__connections__sentences__parent_of_he
    "child_of" -> Res.string.atlas__connections__sentences__child_of
    "child_of_she" -> Res.string.atlas__connections__sentences__child_of_she
    "child_of_he" -> Res.string.atlas__connections__sentences__child_of_he
    "sibling_of" -> Res.string.atlas__connections__sentences__sibling_of
    "sibling_of_she" -> Res.string.atlas__connections__sentences__sibling_of_she
    "sibling_of_he" -> Res.string.atlas__connections__sentences__sibling_of_he
    "partner_of" -> Res.string.atlas__connections__sentences__partner_of
    else -> otherSentenceOf(kind)
}

private fun otherSentenceOf(kind: String): StringResource = when (kind) {
    "loves" -> Res.string.atlas__connections__sentences__loves
    "made" -> Res.string.atlas__connections__sentences__made
    "friend_of" -> Res.string.atlas__connections__sentences__friend_of
    "ally_of" -> Res.string.atlas__connections__sentences__ally_of
    "mentors" -> Res.string.atlas__connections__sentences__mentors
    "works_for" -> Res.string.atlas__connections__sentences__works_for
    "enemy_of" -> Res.string.atlas__connections__sentences__enemy_of
    "resents" -> Res.string.atlas__connections__sentences__resents
    else -> Res.string.atlas__connections__sentences__killed
}

/** "Parent of", for the list of kinds. */
internal fun relationshipKindName(kind: String): StringResource = when (kind) {
    "parent_of" -> Res.string.atlas__connections__kinds__parent_of
    "sibling_of" -> Res.string.atlas__connections__kinds__sibling_of
    "partner_of" -> Res.string.atlas__connections__kinds__partner_of
    "cousin_of" -> Res.string.atlas__connections__kinds__cousin_of
    "loves" -> Res.string.atlas__connections__kinds__loves
    "made" -> Res.string.atlas__connections__kinds__made
    "friend_of" -> Res.string.atlas__connections__kinds__friend_of
    "ally_of" -> Res.string.atlas__connections__kinds__ally_of
    "mentors" -> Res.string.atlas__connections__kinds__mentors
    "works_for" -> Res.string.atlas__connections__kinds__works_for
    "enemy_of" -> Res.string.atlas__connections__kinds__enemy_of
    "resents" -> Res.string.atlas__connections__kinds__resents
    CUSTOM_KIND -> Res.string.atlas__connections__add__customOption
    else -> Res.string.atlas__connections__kinds__killed
}
