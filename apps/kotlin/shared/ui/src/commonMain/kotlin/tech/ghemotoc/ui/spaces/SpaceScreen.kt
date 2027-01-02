/*
 * One space (S1-E16-24; boards F08 to F08f and F09).
 * Who calls it: RouteScreen, for the route Space.
 * What it calls next: its threads, NewThreadWindow, SpaceWindows, Log in.
 */
package tech.ghemotoc.ui.spaces

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.lifecycle.compose.LifecycleResumeEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.ui.classes.ClassPage
import tech.ghemotoc.ui.classes.ClassRowsInput
import tech.ghemotoc.ui.classes.ClassViewModel
import tech.ghemotoc.ui.classes.WinnerWindow
import tech.ghemotoc.ui.classes.classRows
import tech.ghemotoc.ui.components.BarMenu
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.ListPage
import tech.ghemotoc.ui.components.ListPageState
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.MenuLine
import tech.ghemotoc.ui.components.PageList
import tech.ghemotoc.ui.components.PageSection
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.ScreenTopBar
import tech.ghemotoc.ui.components.StartMessage
import tech.ghemotoc.ui.components.StartPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.components.centered
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.forums.ThreadListActions
import tech.ghemotoc.ui.forums.ThreadOrder
import tech.ghemotoc.ui.forums.threadRows
import tech.ghemotoc.ui.library.RowsSkeleton
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__leaveClass
import tech.ghemotoc.ui.resources.appClasses__reportContest
import tech.ghemotoc.ui.resources.appForums__age__16_plus
import tech.ghemotoc.ui.resources.appForums__age__under_16
import tech.ghemotoc.ui.resources.appForums__blockedSpace
import tech.ghemotoc.ui.resources.appForums__reportSpace
import tech.ghemotoc.ui.resources.appForums__rulesAndPeople
import tech.ghemotoc.ui.resources.certificates__my__title
import tech.ghemotoc.ui.resources.classCompetitions__card__report
import tech.ghemotoc.ui.resources.forums__header__newThread
import tech.ghemotoc.ui.resources.spaces__classPage__pupils
import tech.ghemotoc.ui.resources.spaces__joinClass__metaClassSpace
import tech.ghemotoc.ui.resources.spaces__join__cancelRequest
import tech.ghemotoc.ui.resources.spaces__join__join
import tech.ghemotoc.ui.resources.spaces__join__leave
import tech.ghemotoc.ui.resources.spaces__join__logIn
import tech.ghemotoc.ui.resources.spaces__join__noteApprove
import tech.ghemotoc.ui.resources.spaces__join__noteOtherGroup
import tech.ghemotoc.ui.resources.spaces__join__requestSent
import tech.ghemotoc.ui.resources.spaces__members__title
import tech.ghemotoc.ui.resources.spaces__space__members
import tech.ghemotoc.ui.resources.spaces__space__notFound
import tech.ghemotoc.ui.resources.spaces__space__notFoundNote
import tech.ghemotoc.ui.resources.spaces__threads__readLocked
import tech.ghemotoc.ui.resources.spaces__threads__waitsForAccount
import tech.ghemotoc.ui.resources.spaces__title
import tech.ghemotoc.ui.state.rememberFailedTries
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.story.interfaceLanguage
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The windows a space can open. */
internal enum class SpaceWindow { NewThread, RulesAndPeople, Members, Leave, Report, ReportContest }

/** The page. @param slug the space's address. @param modifier size and padding from the frame. */
@Composable
fun SpaceScreen(slug: String, modifier: Modifier = Modifier) {
    val backend = LocalGhemotocBackend.current
    val language = interfaceLanguage()
    val loader = viewModel(key = "space-$slug-$language") { SpaceViewModel(backend, language, slug) }.space
    val state by loader.page.state.collectAsStateWithLifecycle()
    val acting by loader.acting.collectAsStateWithLifecycle()
    var window by rememberSaveable { mutableStateOf<SpaceWindow?>(null) }
    // The member left, so the question is answered.
    LaunchedEffect(acting.left) { if (window == SpaceWindow.Leave && acting.left > 0) window = null }

    val page = (state as? ScreenState.Ready)?.value
    val classInput = page?.space?.takeIf { it.isClass && it.viewer.canRead }?.let { classRowsOf(it) }
    val contest = classInput?.page?.contests?.running
    ListPage(modifier, bar = { ScreenTopBar(null) { if (page != null) SpaceButtons(page.space, contest != null) { window = it } } }) {
        if (state == ScreenState.Problem(DataProblem.NotFound)) {
            StartPage {
                StartMessage(
                    stringResource(Res.string.spaces__space__notFound),
                    stringResource(Res.string.spaces__space__notFoundNote),
                    isWholePage = true,
                )
            }
        } else {
            val name = stringResource(Res.string.spaces__title)
            ListPageState(state, name, loader.page::tryAgain, { RowsSkeleton() }) { shown ->
                SpaceList(shown, acting, loader, classInput, onNewThread = { window = SpaceWindow.NewThread })
            }
        }
    }
    val close = {
        loader.forgetProblem()
        window = null
    }
    if (window == SpaceWindow.ReportContest && contest != null) {
        val label = stringResource(Res.string.classCompetitions__card__report, contest.name)
        ReportSheet(ReportedItem(ReportableType.CLASS_COMPETITION, contest.id, label), close)
    } else if (page != null) {
        SpaceWindows(window, page, acting, loader, close)
    }
    classInput?.page?.winner?.let { WinnerWindow(it) { classInput.room.winnerSeen(it) } }
}

/** What a class has beside its threads; its parts load on their own, after the space. */
@Composable
private fun classRowsOf(space: SpaceAnswer): ClassRowsInput {
    val backend = LocalGhemotocBackend.current
    val room = viewModel(key = "class-${space.slug}") { ClassViewModel(backend, space.slug) }.room
    val state by room.page.state.collectAsStateWithLifecycle()
    val acting by room.acting.collectAsStateWithLifecycle()
    // Points are given in a chapter opened from here, so the page asks again when it comes back.
    LifecycleResumeEffect(room) {
        room.page.refreshQuietly()
        onPauseOrDispose { }
    }
    val page = (state as? ScreenState.Ready)?.value ?: ClassPage()
    return ClassRowsInput(space.slug, page, acting, room, space.owner?.shownName.orEmpty())
}

/** The plus for who may post, and Rules and people, Leave space and Report space. */
@Composable
private fun SpaceButtons(space: SpaceAnswer, hasContest: Boolean, open: (SpaceWindow) -> Unit) {
    val navigator = LocalAppNavigator.current
    if (space.viewer.canPost) {
        IconButton(GhemotocIcons.Plus, stringResource(Res.string.forums__header__newThread), { open(SpaceWindow.NewThread) })
    }
    BarMenu { close ->
        if (space.isClass && !space.viewer.isOwner) {
            MenuLine(stringResource(Res.string.certificates__my__title), close) { navigator.open(AppRoute.Certificates) }
        }
        MenuLine(stringResource(Res.string.appForums__rulesAndPeople), close) { open(SpaceWindow.RulesAndPeople) }
        if (space.viewer.seesMembers) {
            MenuLine(stringResource(Res.string.spaces__members__title), close) { open(SpaceWindow.Members) }
        }
        // An owner hands the space over first, on the website.
        if (space.viewer.isIn && !space.viewer.isOwner) {
            val leave = if (space.isClass) Res.string.appClasses__leaveClass else Res.string.spaces__join__leave
            MenuLine(stringResource(leave), close) { open(SpaceWindow.Leave) }
        }
        if (!space.viewer.isOwner) {
            MenuLine(stringResource(Res.string.appForums__reportSpace), close) { open(SpaceWindow.Report) }
            if (hasContest) MenuLine(stringResource(Res.string.appClasses__reportContest), close) { open(SpaceWindow.ReportContest) }
        }
    }
}

/** What the space is, the way in and the threads. */
@Composable
private fun SpaceList(
    page: SpacePage,
    acting: SpaceActing,
    loader: SpaceLoader,
    classInput: ClassRowsInput?,
    onNewThread: () -> Unit,
) {
    val navigator = LocalAppNavigator.current
    val threads = loader.list.threads
    val state by threads.state.collectAsStateWithLifecycle()
    val order by threads.request.collectAsStateWithLifecycle()
    val failedTries = rememberFailedTries(state)
    val viewer = page.space.viewer
    val actions = ThreadListActions(
        open = {
            loader.list.opened(it.number)
            navigator.open(AppRoute.Thread(it.number))
        },
        startThread = onNewThread.takeIf { viewer.canPost },
        order = threads::show,
        tryAgain = threads::tryAgain,
        more = threads::loadMore,
    )
    PageList {
        item(key = "about") { PageSection { SpaceHead(page, acting, loader) } }
        if (classInput != null) classRows(classInput)
        if (viewer.canRead) {
            threadRows(state, order ?: ThreadOrder.Latest, failedTries, actions, classInput?.page?.dueDays.orEmpty())
        } else {
            val why = if (viewer.waitsForAccount) Res.string.spaces__threads__waitsForAccount else Res.string.spaces__threads__readLocked
            item(key = "closed") { PageSection(top = GhemotocSpace.section) { CenteredHint(stringResource(why)) } }
        }
    }
}

/** The name, who it is for, how many are in it, what it is about and the way in. */
@Composable
private fun SpaceHead(page: SpacePage, acting: SpaceActing, loader: SpaceLoader) {
    val space = page.space
    Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        Text(
            space.name,
            Modifier.fillMaxWidth().semantics { heading() },
            style = GhemotocText.titleMessage.centered(),
            color = GhemotocTokens.colors.heading,
        )
        CenteredHint(spaceFacts(space))
        space.description?.takeIf { it.isNotBlank() }?.let { WindowText(it) }
        WayIn(page, acting, loader)
    }
}

/** "16 and over · 214 members", or "Class space · 24 pupils". */
@Composable
internal fun spaceFacts(space: SpaceAnswer): String {
    if (space.isClass) {
        val pupils = pluralStringResource(Res.plurals.spaces__classPage__pupils, space.pupilCount, space.pupilCount)
        return metaLine(stringResource(Res.string.spaces__joinClass__metaClassSpace), pupils)
    }
    val age = when (space.ageGroup) {
        SpaceAgeGroup.From16 -> stringResource(Res.string.appForums__age__16_plus)
        SpaceAgeGroup.Under16 -> stringResource(Res.string.appForums__age__under_16)
        null -> null
    }
    val members = groupedNumber(space.memberCount, interfaceLanguage())
    return metaLine(age, pluralStringResource(Res.plurals.spaces__space__members, space.memberCount, members))
}

/** Join space, the waiting request, or why this reader only reads. */
@Composable
private fun WayIn(page: SpacePage, acting: SpaceActing, loader: SpaceLoader) {
    val navigator = LocalAppNavigator.current
    val space = page.space
    Column(Modifier.padding(top = GhemotocSpace.small), verticalArrangement = Arrangement.spacedBy(GhemotocSpace.small)) {
        when (spaceEntry(space, page.isMember)) {
            SpaceEntry.None -> Unit
            SpaceEntry.Join -> {
                ButtonGroup { MainButton(stringResource(Res.string.spaces__join__join), loader::join, isResting = acting.isSaving) }
                if (space.asksOwner) CenteredHint(stringResource(Res.string.spaces__join__noteApprove))
            }
            SpaceEntry.Waiting -> {
                Text(
                    stringResource(Res.string.spaces__join__requestSent),
                    Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
                    style = GhemotocText.titleCard.centered(),
                    color = GhemotocTokens.colors.heading,
                )
                ButtonGroup {
                    QuietButton(stringResource(Res.string.spaces__join__cancelRequest), loader::takeBack, isResting = acting.isSaving)
                }
            }
            SpaceEntry.OtherAgeGroup -> CenteredHint(stringResource(Res.string.spaces__join__noteOtherGroup))
            SpaceEntry.Blocked -> CenteredHint(stringResource(Res.string.appForums__blockedSpace))
            SpaceEntry.LogIn -> ButtonGroup {
                QuietButton(stringResource(Res.string.spaces__join__logIn), { navigator.open(AppRoute.LogIn) })
            }
        }
        acting.problem?.let { ProblemLine(spaceProblemWords(it)) }
    }
}
