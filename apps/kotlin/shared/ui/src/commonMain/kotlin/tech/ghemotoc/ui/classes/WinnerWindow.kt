/*
 * "You're the winner", once, for the pupil who won the class's contest (S1-E16-25; board G07).
 * Who calls it: SpaceScreen, over the class's page.
 * What it calls next: ClassRoomLoader, so that it never comes back; the chapter that won.
 */
package tech.ghemotoc.ui.classes

import androidx.compose.runtime.Composable
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.LocalAppNavigator
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.classCompetitions__notice__done
import tech.ghemotoc.ui.resources.classCompetitions__notice__pickedStory
import tech.ghemotoc.ui.resources.classCompetitions__notice__pickedYou
import tech.ghemotoc.ui.resources.classCompetitions__notice__title
import tech.ghemotoc.ui.resources.classCompetitions__winner__readChapter

/** The window. @param onSeen it was closed, with the chapter or without. */
@Composable
internal fun WinnerWindow(notice: WinnerNotice, onSeen: () -> Unit) {
    val navigator = LocalAppNavigator.current
    val teacher = notice.teacherName.orEmpty()
    val story = notice.storyTitle
    val slug = notice.storySlug
    val code = notice.chapterCode
    WindowPage(
        stringResource(Res.string.classCompetitions__notice__title),
        onSeen,
        buttons = {
            if (slug != null && code != null) {
                MainButton(
                    stringResource(Res.string.classCompetitions__winner__readChapter),
                    {
                        onSeen()
                        navigator.open(AppRoute.Chapter(slug, code))
                    },
                )
            }
            QuietButton(stringResource(Res.string.classCompetitions__notice__done), onSeen)
        },
    ) {
        WindowText(
            if (story != null) {
                stringResource(Res.string.classCompetitions__notice__pickedStory, teacher, story, notice.name)
            } else {
                stringResource(Res.string.classCompetitions__notice__pickedYou, teacher, notice.name)
            },
        )
    }
}
