/*
 * How many of a story's first readers reached each chapter, a bar for each (S1-E16-38; board D22).
 * Who calls it: StatsSections, for a writer with the premium numbers.
 * What it calls next: nothing; a long book scrolls sideways.
 */
package tech.ghemotoc.ui.storystats

import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryStats
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.storyStats__chapters__empty
import tech.ghemotoc.ui.resources.storyStats__readThrough__endLabel
import tech.ghemotoc.ui.resources.storyStats__readThrough__heading
import tech.ghemotoc.ui.resources.storyStats__readThrough__note
import tech.ghemotoc.ui.resources.storyStats__readThrough__oneStory
import tech.ghemotoc.ui.theme.GhemotocFixed
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** A bar as high as the chart stands for every reader of chapter 1. */
private const val WHOLE = 100

/** The group. @param readThrough null while every story is chosen: the bars belong to one story. */
@Composable
internal fun ReadThroughGroup(readThrough: StoryStats.ReadThrough?, words: StatsWords) = Column {
    SectionTitle(stringResource(Res.string.storyStats__readThrough__heading), Modifier.padding(bottom = GhemotocSpace.tiny))
    if (readThrough == null) {
        HintLine(stringResource(Res.string.storyStats__readThrough__oneStory))
    } else if (readThrough.chapters.isEmpty()) {
        HintLine(stringResource(Res.string.storyStats__chapters__empty))
    } else {
        HintLine(stringResource(Res.string.storyStats__readThrough__note))
        Bars(readThrough.chapters, words)
    }
}

/** The bars across the page's width; more than fit scroll sideways. */
@Composable
private fun Bars(chapters: List<StoryStats.ReadThrough.ChaptersItem>, words: StatsWords) = BoxWithConstraints(Modifier.fillMaxWidth()) {
    Row(
        Modifier.horizontalScroll(rememberScrollState()).widthIn(min = maxWidth).padding(top = GhemotocSpace.small),
        horizontalArrangement = Arrangement.SpaceEvenly,
        verticalAlignment = Alignment.Bottom,
    ) {
        chapters.forEach { ChapterBar(it, words) }
    }
}

/** One chapter; screen readers hear "78% reached chapter 2". */
@Composable
private fun ChapterBar(chapter: StoryStats.ReadThrough.ChaptersItem, words: StatsWords) {
    val share = words.percent(chapter.percent)
    val spoken = stringResource(Res.string.storyStats__readThrough__endLabel, share, chapter.position)
    val shape = RoundedCornerShape(topStart = GhemotocFixed.cornerChartBar, topEnd = GhemotocFixed.cornerChartBar)
    Column(
        // The room at each side keeps two chapters' names apart in the largest text.
        Modifier.widthIn(min = GhemotocSize.readThroughChapter).padding(horizontal = GhemotocSpace.tiny).clearAndSetSemantics { contentDescription = spoken },
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small),
    ) {
        Text(share, style = GhemotocText.label, color = GhemotocTokens.colors.heading, maxLines = 1)
        // Too few readers to tell has no bar: a thin one would say nobody came.
        chapter.percent?.let { percent ->
            val height = maxOf(GhemotocSize.readThroughChart * percent.coerceAtMost(WHOLE) / WHOLE, GhemotocFixed.chartShortestBar)
            Box(Modifier.size(GhemotocSize.readThroughBar, height).background(MaterialTheme.colorScheme.primary, shape))
        }
        Text(chapterName(chapter.position), style = GhemotocText.meta, color = GhemotocTokens.colors.meta, maxLines = 1)
    }
}
