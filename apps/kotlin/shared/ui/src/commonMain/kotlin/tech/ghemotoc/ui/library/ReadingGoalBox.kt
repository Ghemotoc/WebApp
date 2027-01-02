/*
 * The reading goal in Library › History (S1-E16-109; the website's ReadingGoalBox).
 * Who calls it: HistoryPart, while the team has the goal switched on.
 * What it calls next: ProgressBar; the numbers beside it say the same in words.
 */
package tech.ghemotoc.ui.library

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ContentCard
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ProgressBar
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.library__goal__change
import tech.ghemotoc.ui.resources.library__goal__label
import tech.ghemotoc.ui.resources.library__goal__noneBody
import tech.ghemotoc.ui.resources.library__goal__noneTitle
import tech.ghemotoc.ui.resources.library__goal__progress
import tech.ghemotoc.ui.resources.library__goal__set
import tech.ghemotoc.ui.stories.metaLine

/** The box. @param onChange opens the page that sets the goal. */
@Composable
internal fun ReadingGoalBox(readingGoal: ReadingGoalAnswer, onChange: () -> Unit) {
    val goal = readingGoal.goal
    ContentCard(endsInLink = true) {
        if (goal == null) {
            SectionTitle(stringResource(Res.string.library__goal__noneTitle))
            MetaText(stringResource(Res.string.library__goal__noneBody))
            LinkButton(stringResource(Res.string.library__goal__set), onChange)
        } else {
            SectionTitle(stringResource(Res.string.library__goal__label))
            ProgressBar(readingGoal.part)
            MetaText(goalLine(goal, readingGoal.finishedThisMonth))
            LinkButton(stringResource(Res.string.library__goal__change), onChange)
        }
    }
}

/** "3 of 5 stories this month", with the story form when the goal counts only one. */
@Composable
private fun goalLine(goal: ReadingGoalChoice, finished: Int): String {
    val wanted = goal.storiesPerMonth
    val progress = pluralStringResource(Res.plurals.library__goal__progress, wanted, finished, wanted)
    return metaLine(progress, goal.categorySlug?.let { stringResource(goalFormName(it)) })
}
