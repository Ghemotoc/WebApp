/*
 * The button for class points at the end of a chapter shared with a class (S1-E16-25; boards G05
 * and G06). It isn't there for anyone outside the class.
 * Who calls it: ChapterEnd, for a signed-in reader.
 * What it calls next: ChapterPointsLoader, and the window for a classmate, the writer or the teacher.
 */
package tech.ghemotoc.ui.classes

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.ButtonGroup
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.data.LocalGhemotocBackend
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__received
import tech.ghemotoc.ui.resources.classPoints__chapter__give__points
import tech.ghemotoc.ui.resources.classPoints__chapter__give__title
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__shown
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__title
import tech.ghemotoc.ui.resources.classPoints__table__title
import tech.ghemotoc.ui.stories.metaLine

/** The button and its window. @param title the chapter's name, for the writer's window. */
@Composable
internal fun ChapterPoints(chapterId: String, title: String) {
    val backend = LocalGhemotocBackend.current
    val loader = viewModel(key = "points-$chapterId") { ChapterPointsViewModel(backend, chapterId) }.points
    val state by loader.state.collectAsStateWithLifecycle()
    var isOpen by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(state.saved) { if (state.saved > 0) isOpen = false }
    val points = state.points?.takeIf { it.hasButton() } ?: return
    ButtonGroup { QuietButton(buttonWords(points), { isOpen = true }) }
    if (!isOpen) return
    val close = {
        loader.forgetProblem()
        isOpen = false
    }
    val giving = points.giving
    when {
        points.role == PointsRole.Classmate && giving != null -> GivePointsWindow(giving, state, loader::give, close)
        points.role == PointsRole.Writer -> ReceivedPointsWindow(points, title, close)
        points.role == PointsRole.Teacher -> TeacherPointsWindow(points, state, loader::setTeacher, close)
    }
}

/** "Give class points" until some are given, then "2 class points"; the writer's and the teacher's own names. */
@Composable
private fun buttonWords(points: ChapterPointsAnswer): String {
    val given = points.giving?.given ?: 0
    return when (points.role) {
        PointsRole.Classmate ->
            if (given == 0) {
                stringResource(Res.string.classPoints__chapter__give__title)
            } else {
                metaLine(
                    stringResource(Res.string.classPoints__table__title),
                    pluralStringResource(Res.plurals.classPoints__chapter__give__points, given, given),
                )
            }
        PointsRole.Writer -> stringResource(Res.string.appClasses__received)
        PointsRole.Teacher -> {
            val mark = points.teacher?.points
            if (mark == null) {
                stringResource(Res.string.classPoints__chapter__teacher__title)
            } else {
                stringResource(Res.string.classPoints__chapter__teacher__shown, mark)
            }
        }
    }
}
