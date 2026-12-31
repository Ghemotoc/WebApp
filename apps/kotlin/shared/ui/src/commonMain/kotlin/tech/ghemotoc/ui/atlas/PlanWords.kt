/*
 * The words and lists of a chapter's plan (S1-E16-41).
 * Who calls it: ChapterPlanWindow and PlanScenes.
 * What it calls next: the app texts.
 */
package tech.ghemotoc.ui.atlas

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.PlanCharacter
import tech.ghemotoc.data.Teller
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.atlas__chapterPlan__kinds__chapter
import tech.ghemotoc.ui.resources.atlas__chapterPlan__kinds__epilogue
import tech.ghemotoc.ui.resources.atlas__chapterPlan__kinds__interlude
import tech.ghemotoc.ui.resources.atlas__chapterPlan__kinds__prologue
import tech.ghemotoc.ui.resources.atlas__chapterPlan__narratorOption
import tech.ghemotoc.ui.resources.atlas__chapterPlan__none
import tech.ghemotoc.ui.resources.atlas__chapterPlan__statuses__done
import tech.ghemotoc.ui.resources.atlas__chapterPlan__statuses__drafting
import tech.ghemotoc.ui.resources.atlas__chapterPlan__statuses__idea
import tech.ghemotoc.ui.resources.atlas__chapterPlan__statuses__outlined
import tech.ghemotoc.ui.resources.atlas__chapterPlan__statuses__revising

/** The most words a chapter can aim for (the database's limit). */
private const val LARGEST_TARGET = 1_000_000

/** What a chapter can be, in the website's order. */
private val planKinds = listOf(
    "chapter" to Res.string.atlas__chapterPlan__kinds__chapter,
    "prologue" to Res.string.atlas__chapterPlan__kinds__prologue,
    "interlude" to Res.string.atlas__chapterPlan__kinds__interlude,
    "epilogue" to Res.string.atlas__chapterPlan__kinds__epilogue,
)

/** How far the writer is, from the first idea to the end. */
private val planStatuses = listOf(
    "idea" to Res.string.atlas__chapterPlan__statuses__idea,
    "outlined" to Res.string.atlas__chapterPlan__statuses__outlined,
    "drafting" to Res.string.atlas__chapterPlan__statuses__drafting,
    "revising" to Res.string.atlas__chapterPlan__statuses__revising,
    "done" to Res.string.atlas__chapterPlan__statuses__done,
)

@Composable
internal fun kindChoices(): List<PickChoice<String>> = choicesOf(planKinds)

@Composable
internal fun statusChoices(): List<PickChoice<String>> = choicesOf(planStatuses)

@Composable
private fun choicesOf(named: List<Pair<String, StringResource>>): List<PickChoice<String>> =
    named.map { (value, name) -> PickChoice(value, stringResource(name)) }

/** Nobody yet, the narrator where there can be one, and the story's characters. */
@Composable
internal fun tellerChoices(characters: List<PlanCharacter>, hasNarrator: Boolean): List<PickChoice<Teller>> = buildList {
    add(PickChoice(Teller.Unknown, stringResource(Res.string.atlas__chapterPlan__none)))
    if (hasNarrator) add(PickChoice(Teller.Narrator, stringResource(Res.string.atlas__chapterPlan__narratorOption)))
    characters.forEach { add(PickChoice(Teller.Character(it.id), it.name)) }
}

/**
 * Reads a typed word target, such as "2 000", "2.000" or "2,000".
 *
 * @return null when it isn't a whole number the database takes.
 */
fun wordTargetFrom(typed: String): Int? {
    val digits = typed.filterNot { it.isWhitespace() || it == '.' || it == ',' }
    if (digits.isEmpty() || digits.any { it !in '0'..'9' }) return null
    return digits.toIntOrNull()?.takeIf { it in 1..LARGEST_TARGET }
}

/** Reads a typed sort value; a comma counts as the point many writers type. */
fun sortValueFrom(typed: String): Double? = typed.trim().replace(',', '.').toDoubleOrNull()?.takeIf { it.isFinite() }

/** 4.0 as "4", and 3.5 as it is. */
fun sortValueText(value: Double): String = value.toString().removeSuffix(".0")
