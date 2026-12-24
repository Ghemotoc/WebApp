/*
 * The rows a class has above its threads: the contest, the points, the shared stories and the last
 * winner (S1-E16-25; board G03).
 * Who calls it: SpaceScreen, for a space that is a class.
 * What it calls next: ClassRoomLoader to enter a contest; the chapters, the shared stories and, for
 * the teacher, the website's table of points.
 *
 * The threads come last, because their list goes on for as long as the reader scrolls.
 */
package tech.ghemotoc.ui.classes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import kotlin.time.Clock
import kotlin.time.Instant
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.clockTime
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.LinkButton
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.LocalHasLineUnder
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.SettingRow
import tech.ghemotoc.ui.components.longDate
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.covers.coverWriterName
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.navigation.openSitePage
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__closesToday
import tech.ghemotoc.ui.resources.appClasses__left
import tech.ghemotoc.ui.resources.appClasses__openPoints
import tech.ghemotoc.ui.resources.appClasses__partMissing
import tech.ghemotoc.ui.resources.appClasses__shared
import tech.ghemotoc.ui.resources.appForums__onWebsite
import tech.ghemotoc.ui.resources.classCompetitions__card__join
import tech.ghemotoc.ui.resources.classCompetitions__card__joined
import tech.ghemotoc.ui.resources.classCompetitions__card__leave
import tech.ghemotoc.ui.resources.classCompetitions__card__noWinners
import tech.ghemotoc.ui.resources.classCompetitions__card__phase__judging
import tech.ghemotoc.ui.resources.classCompetitions__card__phase__open
import tech.ghemotoc.ui.resources.classCompetitions__card__phase__upcoming
import tech.ghemotoc.ui.resources.classCompetitions__card__picks
import tech.ghemotoc.ui.resources.classCompetitions__criteria__points
import tech.ghemotoc.ui.resources.classCompetitions__results__finalist
import tech.ghemotoc.ui.resources.classCompetitions__results__participant
import tech.ghemotoc.ui.resources.classCompetitions__results__readersChoice
import tech.ghemotoc.ui.resources.classCompetitions__results__winner
import tech.ghemotoc.ui.resources.classCompetitions__winner__myResult
import tech.ghemotoc.ui.resources.classCompetitions__winner__noWinner
import tech.ghemotoc.ui.resources.classPoints__card__move
import tech.ghemotoc.ui.resources.classPoints__card__moveLabel
import tech.ghemotoc.ui.resources.classPoints__card__points
import tech.ghemotoc.ui.resources.classPoints__table__title
import tech.ghemotoc.ui.resources.common__errorPage__tryAgain
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace

/** What the class's rows need. @property teacherName the owner's name, who picks the winner. */
internal class ClassRowsInput(
    val slug: String,
    val page: ClassPage,
    val acting: ContestActing,
    val room: ClassRoomLoader,
    val teacherName: String,
)

/** The rows. */
internal fun LazyListScope.classRows(input: ClassRowsInput) {
    val page = input.page
    page.contests?.running?.let { contest ->
        item(key = "contest") { PageSection(top = GhemotocSpace.section) { ContestSection(contest, input) } }
    }
    page.points?.let { points ->
        item(key = "points") { PageSection(top = GhemotocSpace.section) { PointsSection(points, input.slug) } }
    }
    val stories = page.storyCount
    val last = page.contests?.published?.firstOrNull()
    if (stories != null || last != null) {
        item(key = "class-more") { PageSection(top = GhemotocSpace.section) { MoreRows(stories, last, input.slug) } }
    }
    if (page.isPartMissing) item(key = "class-missing") {
        PageSection(top = GhemotocSpace.section) {
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                CenteredHint(stringResource(Res.string.appClasses__partMissing))
                LinkButton(stringResource(Res.string.common__errorPage__tryAgain), input.room.page::tryAgain, isCentered = true)
            }
        }
    }
}

/** The contest: until when, how the winner is picked, and the way in or out. */
@Composable
private fun ContestSection(contest: RunningContest, input: ClassRowsInput) {
    val winnersAllowed = input.page.contests?.winnersAllowed != false
    Column {
        SectionTitle(contest.name)
        HintLine(contestTimeWords(contest))
        HintLine(
            if (winnersAllowed) {
                stringResource(Res.string.classCompetitions__card__picks, input.teacherName)
            } else {
                stringResource(Res.string.classCompetitions__card__noWinners)
            },
        )
        contest.criteria.forEachIndexed { index, criterion ->
            CompositionLocalProvider(LocalHasLineUnder provides (index != contest.criteria.lastIndex)) { CriterionRow(criterion) }
        }
        ContestDoor(contest, input.acting, input.room)
    }
}

/** What is scored, what it takes and for how many points. */
@Composable
private fun CriterionRow(criterion: ContestCriterion) {
    val points = pluralStringResource(Res.plurals.classCompetitions__criteria__points, criterion.maxPoints, criterion.maxPoints)
    ListRow(criterion.label, criterion.description, titleLook(), onOpen = null, end = RowEnd(points))
}

/** Join the competition, or "Joined." and the way out. A teacher has neither. */
@Composable
private fun ContestDoor(contest: RunningContest, acting: ContestActing, room: ClassRoomLoader) {
    Column(Modifier.padding(top = GhemotocSpace.medium), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        if (contest.isEntrant == true) CenteredHint(stringResource(Res.string.classCompetitions__card__joined))
        when {
            contest.canJoin -> ButtonGroup {
                MainButton(
                    stringResource(Res.string.classCompetitions__card__join),
                    { room.enter(contest) },
                    isResting = acting.isSaving,
                )
            }
            contest.canLeave -> ButtonGroup {
                QuietButton(
                    stringResource(Res.string.classCompetitions__card__leave),
                    { room.stepOut(contest) },
                    isResting = acting.isSaving,
                )
            }
        }
        acting.problem?.let { ProblemLine(stringResource(it.words)) }
    }
}

/** "Closes 14 January 2027", with the time instead of the day on the last day. */
@Composable
private fun contestTimeWords(contest: RunningContest): String {
    val starts = contest.startsAt?.let { Instant.parseOrNull(it) }
    val ends = contest.endsAt?.let { Instant.parseOrNull(it) }
    return when (contestTime(contest, ::isToday)) {
        ContestTime.Judging -> stringResource(Res.string.classCompetitions__card__phase__judging)
        ContestTime.Opens -> starts?.let { stringResource(Res.string.classCompetitions__card__phase__upcoming, longDate(it)) }
        ContestTime.ClosesToday -> ends?.let { stringResource(Res.string.appClasses__closesToday, clockTime(it)) }
        ContestTime.Closes -> ends?.let { stringResource(Res.string.classCompetitions__card__phase__open, longDate(it)) }
    }.orEmpty()
}

/** Whether [moment] is today on this phone. */
internal fun isToday(moment: String): Boolean =
    Instant.parseOrNull(moment)?.let { dayOf(it) == dayOf(Clock.System.now()) } == true

/** A pupil sees what they have left and gave; the teacher's table is on the website. */
@Composable
private fun PointsSection(points: PointsSummary, slug: String) {
    val openSite = openSitePage()
    Column {
        SectionTitle(stringResource(Res.string.classPoints__table__title))
        if (points.isTeacher) {
            LastRow {
                SettingRow(
                    stringResource(Res.string.appClasses__openPoints),
                    { openSite("/spaces/$slug/points") },
                    value = stringResource(Res.string.appForums__onWebsite),
                )
            }
            return@Column
        }
        HintLine(stringResource(Res.string.appClasses__left, points.left ?: 0, points.budget))
        val given = points.given.orEmpty()
        given.forEachIndexed { index, gift ->
            CompositionLocalProvider(LocalHasLineUnder provides (index != given.lastIndex)) { GivenRow(gift) }
        }
    }
}

/** A chapter that got points; it opens the chapter, where they can be moved. */
@Composable
private fun GivenRow(gift: GivenPoints) {
    val navigator = LocalAppNavigator.current
    val points = pluralStringResource(Res.plurals.classPoints__card__points, gift.points, gift.points)
    ListRow(
        gift.storyTitle,
        metaLine(coverWriterName(gift.writerHandle, gift.writerName ?: gift.writerHandle), points),
        titleLook(),
        { navigator.open(AppRoute.Chapter(gift.storySlug, gift.chapterCode)) },
        end = RowEnd(
            stringResource(Res.string.classPoints__card__move),
            stringResource(Res.string.classPoints__card__moveLabel, gift.storyTitle),
        ),
    )
}

/** Shared stories with their number, and the last contest's winner. */
@Composable
private fun MoreRows(storyCount: Int?, last: PublishedContest?, slug: String) {
    val navigator = LocalAppNavigator.current
    Column {
        if (storyCount != null) {
            CompositionLocalProvider(LocalHasLineUnder provides (last != null)) {
                SettingRow(
                    stringResource(Res.string.appClasses__shared),
                    { navigator.open(AppRoute.ClassStories(slug)) },
                    value = groupedNumber(storyCount, interfaceLanguage()),
                )
            }
        }
        if (last != null) LastRow { WinnerRow(last) }
    }
}

/** "Spring stories" with who won it; it opens the chapter that won. */
@Composable
private fun WinnerRow(contest: PublishedContest) {
    val navigator = LocalAppNavigator.current
    val chapter = contest.chapter
    val winner = contest.winner
    val line = when {
        winner == null -> stringResource(Res.string.classCompetitions__winner__noWinner)
        else -> metaLine(stringResource(Res.string.classCompetitions__results__winner), winner, chapter?.storyTitle)
    }
    val mine = contest.myResult?.let { stringResource(Res.string.classCompetitions__winner__myResult, stringResource(resultWord(it))) }
    ListRow(
        contest.name,
        listOfNotNull(line, mine).joinToString("\n"),
        titleLook(),
        chapter?.let { { navigator.open(AppRoute.Chapter(it.storySlug, it.chapterCode)) } },
    )
}

/** "Finalist" and the others. */
internal fun resultWord(result: ClassResult): StringResource = when (result) {
    ClassResult.Participant -> Res.string.classCompetitions__results__participant
    ClassResult.Finalist -> Res.string.classCompetitions__results__finalist
    ClassResult.Winner -> Res.string.classCompetitions__results__winner
    ClassResult.ReadersChoice -> Res.string.classCompetitions__results__readersChoice
}
