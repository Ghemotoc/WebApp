/*
 * "Followers over time" on Story stats, for every story at once (S1-E16-108; the website's
 * FollowersChart.tsx, CALM-7b): a line, or the same numbers as rows.
 * Who calls it: StatsSections, while every story is picked. Every writer sees it, as on the website.
 * What it calls next: StoryStatsViewModel for the points; followerHeights() for the line.
 */
package tech.ghemotoc.ui.storystats

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.LayoutDirection
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.FollowersPoint
import tech.ghemotoc.data.FollowersRange
import tech.ghemotoc.data.FollowersStep
import tech.ghemotoc.ui.components.PickChoice
import tech.ghemotoc.ui.components.PickRow
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.SettingsGroup
import tech.ghemotoc.ui.components.dayAndMonth
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__boxHeading
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__chart
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__plotName
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangeLabel
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangesInSentence__30
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangesInSentence__365
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangesInSentence__7
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangesInSentence__90
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangesShort__30
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangesShort__365
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangesShort__7
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__rangesShort__90
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__table
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__tableCaption__day
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__tableCaption__month
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__tableCaption__week
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__tipGained
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__tipGainedFew
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__tipTotal
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__tipTotalFew
import tech.ghemotoc.ui.resources.yourWriting__dashboard__followers__viewLabel
import tech.ghemotoc.ui.signin.monthNames
import tech.ghemotoc.ui.state.CouldNotLoad
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The group: how far back, line or rows, and the numbers. */
@Composable
internal fun FollowersGroup(model: StoryStatsViewModel, words: StatsWords) {
    val line by model.followers.collectAsStateWithLifecycle()
    val range by model.followersRange.collectAsStateWithLifecycle()
    var isTable by rememberSaveable { mutableStateOf(false) }
    Column {
        SettingsGroup(stringResource(Res.string.yourWriting__dashboard__followers__boxHeading)) {
            row {
                val ranges = FollowersRange.entries.map { PickChoice(it, stringResource(it.words)) }
                PickRow(stringResource(Res.string.yourWriting__dashboard__followers__rangeLabel), ranges, range, model::pickFollowersRange)
            }
            row {
                val chart = PickChoice(false, stringResource(Res.string.yourWriting__dashboard__followers__chart))
                val table = PickChoice(true, stringResource(Res.string.yourWriting__dashboard__followers__table))
                PickRow(stringResource(Res.string.yourWriting__dashboard__followers__viewLabel), listOf(chart, table), isTable) { isTable = it }
            }
        }
        when (val shown = line) {
            FollowersLine.Loading -> RowsSkeleton()
            is FollowersLine.Problem -> CouldNotLoad(shown.problem, failedTries = 0, model::tryAgain, wholePage = false)
            is FollowersLine.Ready -> if (isTable) PointRows(shown, words) else LineChart(shown, words)
        }
    }
}

/** "7 days", in the list. */
private val FollowersRange.words: StringResource
    get() = when (this) {
        FollowersRange.Week -> Res.string.yourWriting__dashboard__followers__rangesShort__7
        FollowersRange.Month -> Res.string.yourWriting__dashboard__followers__rangesShort__30
        FollowersRange.Quarter -> Res.string.yourWriting__dashboard__followers__rangesShort__90
        FollowersRange.Year -> Res.string.yourWriting__dashboard__followers__rangesShort__365
    }

/** "last 7 days", for the chart's spoken name. */
private val FollowersRange.wordsInSentence: StringResource
    get() = when (this) {
        FollowersRange.Week -> Res.string.yourWriting__dashboard__followers__rangesInSentence__7
        FollowersRange.Month -> Res.string.yourWriting__dashboard__followers__rangesInSentence__30
        FollowersRange.Quarter -> Res.string.yourWriting__dashboard__followers__rangesInSentence__90
        FollowersRange.Year -> Res.string.yourWriting__dashboard__followers__rangesInSentence__365
    }

/** "Followers at the end of each week", under the rows. */
private val FollowersStep.caption: StringResource
    get() = when (this) {
        FollowersStep.Day -> Res.string.yourWriting__dashboard__followers__tableCaption__day
        FollowersStep.Week -> Res.string.yourWriting__dashboard__followers__tableCaption__week
        FollowersStep.Month -> Res.string.yourWriting__dashboard__followers__tableCaption__month
    }

/** The followers today over the line, the first and the last date under it. */
@Composable
private fun LineChart(line: FollowersLine.Ready, words: StatsWords) {
    val first = line.points.firstOrNull() ?: return
    val last = line.points.last()
    Column(Modifier.padding(top = GhemotocSpace.medium), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        Text(words.followers(last.total), style = GhemotocText.label, color = GhemotocTokens.colors.heading)
        val range = stringResource(line.range.wordsInSentence)
        val name = stringResource(Res.string.yourWriting__dashboard__followers__plotName, range)
        val colour = MaterialTheme.colorScheme.primary
        val heights = followerHeights(line.points.map { it.total })
        // The rows hold the same numbers, so a screen reader needs only the chart's name.
        Canvas(Modifier.fillMaxWidth().height(GhemotocSize.readThroughChart).semantics { contentDescription = name }) {
            val stroke = GhemotocFixed.chartLine.toPx()
            val dot = GhemotocFixed.chartDot.toPx()
            val places = placesOf(heights, dot)
            val path = Path().apply {
                places.forEachIndexed { index, place -> if (index == 0) moveTo(place.x, place.y) else lineTo(place.x, place.y) }
            }
            drawPath(path, colour, style = Stroke(stroke, cap = StrokeCap.Round, join = StrokeJoin.Round))
            drawCircle(colour, dot, places.last())
        }
        // The foot of the chart is zero followers.
        HorizontalDivider(color = GhemotocTokens.colors.border)
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            listOf(first, last).distinct().forEach { point ->
                Text(pointDate(point, line.range.step), style = GhemotocText.meta, color = GhemotocTokens.colors.meta)
            }
        }
    }
}

/** Where each point stands, oldest first; time runs the way the language is read. [room] keeps the dot inside. */
private fun DrawScope.placesOf(heights: List<Double>, room: Float): List<Offset> {
    val wide = size.width - 2 * room
    val high = size.height - 2 * room
    return heights.mapIndexed { index, height ->
        // One point alone stands at the end, where today is.
        val along = if (heights.size == 1) wide else wide * index / (heights.size - 1)
        val x = room + if (layoutDirection == LayoutDirection.Rtl) wide - along else along
        Offset(x, room + high * (1 - height.toFloat()))
    }
}

/** The same numbers as rows, the newest first. */
@Composable
private fun PointRows(line: FollowersLine.Ready, words: StatsWords) = SettingsGroup(
    title = null,
    hint = stringResource(line.range.step.caption, stringResource(line.range.wordsInSentence)),
) {
    line.points.asReversed().forEach { point ->
        row { SettingRow(pointDate(point, line.range.step), onOpen = null, value = metaLine(words.followers(point.total), words.gained(point.gained))) }
    }
}

/** "301 followers", or "fewer than 5 followers". */
@Composable
private fun StatsWords.followers(total: Int?): String =
    if (total == null) {
        stringResource(Res.string.yourWriting__dashboard__followers__tipTotalFew)
    } else {
        pluralStringResource(Res.plurals.yourWriting__dashboard__followers__tipTotal, total, count(total))
    }

/** "+21", "fewer than 5 new", or nothing when nobody new came. */
@Composable
private fun StatsWords.gained(number: Int?): String? = when (number) {
    null -> stringResource(Res.string.yourWriting__dashboard__followers__tipGainedFew)
    0 -> null
    else -> stringResource(Res.string.yourWriting__dashboard__followers__tipGained, count(number))
}

/** "3 November", or "November 2026" for a whole month. */
@Composable
private fun pointDate(point: FollowersPoint, step: FollowersStep): String {
    val day = point.day
    if (step != FollowersStep.Month) return dayAndMonth(day)
    return listOf(stringResource(monthNames[day.month - 1]), day.year.toString()).joinToString(" ")
}
