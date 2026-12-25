/*
 * The windows for class points: a classmate gives them, the writer reads them, the teacher marks
 * the chapter (S1-E16-25; boards G05 and G06).
 * Who calls it: ChapterPoints.
 * What it calls next: what the caller passes; ReportSheet for a note.
 */
package tech.ghemotoc.ui.classes

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.input.KeyboardCapitalization
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.database.ReportableType
import tech.ghemotoc.ui.components.CenteredHint
import tech.ghemotoc.ui.components.Chip
import tech.ghemotoc.ui.components.ChipRow
import tech.ghemotoc.ui.components.FieldTyping
import tech.ghemotoc.ui.components.HintLine
import tech.ghemotoc.ui.components.IconButton
import tech.ghemotoc.ui.components.LastRow
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.MainButton
import tech.ghemotoc.ui.components.ProblemLine
import tech.ghemotoc.ui.components.QuietButton
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.RowLook
import tech.ghemotoc.ui.components.SectionTitle
import tech.ghemotoc.ui.components.TextField
import tech.ghemotoc.ui.components.WindowPage
import tech.ghemotoc.ui.components.WindowText
import tech.ghemotoc.ui.reporting.ReportSheet
import tech.ghemotoc.ui.reporting.ReportedItem
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appClasses__fromClassmates
import tech.ghemotoc.ui.resources.appClasses__fromTeacher
import tech.ghemotoc.ui.resources.appClasses__giveNote
import tech.ghemotoc.ui.resources.appClasses__leftThisWeek
import tech.ghemotoc.ui.resources.appClasses__noNames
import tech.ghemotoc.ui.resources.appClasses__noteCount
import tech.ghemotoc.ui.resources.appClasses__ofMost
import tech.ghemotoc.ui.resources.appClasses__onlyWriter
import tech.ghemotoc.ui.resources.appClasses__received
import tech.ghemotoc.ui.resources.appClasses__reportNote
import tech.ghemotoc.ui.resources.classPoints__chapter__give__give
import tech.ghemotoc.ui.resources.classPoints__chapter__give__locked
import tech.ghemotoc.ui.resources.classPoints__chapter__give__noteLabel
import tech.ghemotoc.ui.resources.classPoints__chapter__give__points
import tech.ghemotoc.ui.resources.classPoints__chapter__give__takeBack
import tech.ghemotoc.ui.resources.classPoints__chapter__give__title
import tech.ghemotoc.ui.resources.classPoints__chapter__quoted
import tech.ghemotoc.ui.resources.classPoints__chapter__received__noneYet
import tech.ghemotoc.ui.resources.classPoints__chapter__received__notesHeading
import tech.ghemotoc.ui.resources.classPoints__chapter__received__reportNote
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__less
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__lockedLine
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__more
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__noteFrom
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__noteLabel
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__remove
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__reportNote
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__save
import tech.ghemotoc.ui.resources.classPoints__chapter__teacher__title
import tech.ghemotoc.ui.resources.classPoints__failures__budget
import tech.ghemotoc.ui.theme.GhemotocIcons
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Give 1 to the most a chapter takes, with one line about what worked. */
@Composable
internal fun GivePointsWindow(giving: GivingAnswer, state: ChapterPointsState, onGive: (Int, String) -> Unit, onClose: () -> Unit) {
    val most = mostToGive(giving)
    // Two is a warm start on a scale of three; what was given before wins.
    var picked by rememberSaveable { mutableStateOf(if (giving.given > 0) giving.given else minOf(USUAL_POINTS, most)) }
    var note by rememberSaveable { mutableStateOf(giving.note.orEmpty()) }
    WindowPage(
        stringResource(Res.string.classPoints__chapter__give__title),
        onClose,
        buttons = {
            if (most > 0) {
                MainButton(
                    pluralStringResource(Res.plurals.classPoints__chapter__give__give, picked, picked),
                    { onGive(picked, note) },
                    isResting = state.isSaving,
                )
            }
            if (giving.given > 0) {
                QuietButton(
                    stringResource(Res.string.classPoints__chapter__give__takeBack),
                    { onGive(0, "") },
                    isResting = state.isSaving,
                )
            }
        },
    ) {
        WindowText(stringResource(Res.string.appClasses__giveNote, giving.cap))
        if (most == 0) {
            WindowText(stringResource(Res.string.classPoints__failures__budget))
            return@WindowPage
        }
        ChipRow(Modifier.fillMaxWidth(), from = Alignment.CenterHorizontally) {
            for (points in 1..most) {
                val spoken = pluralStringResource(Res.plurals.classPoints__chapter__give__points, points, points)
                Chip(points.toString(), isOn = points == picked, spokenName = spoken) { picked = points }
            }
        }
        NoteField(stringResource(Res.string.classPoints__chapter__give__noteLabel), note, giving.noteMax) { note = it }
        CenteredHint(stringResource(Res.string.appClasses__leftThisWeek, leftAfter(giving, picked), giving.budget))
        state.problem?.let { ProblemLine(stringResource(it.words)) }
    }
}

/** The points a classmate starts from. */
private const val USUAL_POINTS = 2

/** A note with how much of it is used; typing stops at the most. */
@Composable
private fun NoteField(label: String, note: String, longest: Int, onType: (String) -> Unit) {
    TextField(
        label,
        note,
        { onType(it.take(longest)) },
        typing = FieldTyping(KeyboardOptions(capitalization = KeyboardCapitalization.Sentences)),
        hint = stringResource(Res.string.appClasses__noteCount, note.length.toString(), longest.toString()),
        minLines = 2,
    )
}

/** What the writer got, without a name anywhere. */
@Composable
internal fun ReceivedPointsWindow(points: ChapterPointsAnswer, title: String, onClose: () -> Unit) {
    var reported by remember { mutableStateOf<ReportedItem?>(null) }
    val teacher = points.teacher
    val notes = points.received?.noteList.orEmpty()
    WindowPage(stringResource(Res.string.appClasses__received), onClose) {
        WindowText(stringResource(Res.string.appClasses__onlyWriter, title))
        Column {
            FactRow(stringResource(Res.string.appClasses__fromClassmates), (points.received?.total ?: 0).toString())
            val mark = teacher?.let { stringResource(Res.string.appClasses__ofMost, it.points.toString(), points.teacherMax.toString()) }
            LastRow {
                FactRow(
                    stringResource(Res.string.appClasses__fromTeacher),
                    mark ?: stringResource(Res.string.classPoints__chapter__received__noneYet),
                )
            }
        }
        val teacherNote = teacher?.note
        if (teacherNote != null) {
            SectionTitle(stringResource(Res.string.classPoints__chapter__teacher__noteFrom))
            val item = ReportedItem(
                ReportableType.CLASS_TEACHER_NOTE,
                teacher.id,
                stringResource(Res.string.classPoints__chapter__teacher__reportNote),
            )
            ReceivedNote(teacherNote) { reported = item }
        }
        if (notes.isNotEmpty()) {
            SectionTitle(stringResource(Res.string.classPoints__chapter__received__notesHeading, notes.size))
            HintLine(stringResource(Res.string.appClasses__noNames))
            val label = stringResource(Res.string.classPoints__chapter__received__reportNote)
            notes.forEach { note ->
                ReceivedNote(note.note) { reported = ReportedItem(ReportableType.CLASS_POINT_NOTE, note.id, label) }
            }
        }
    }
    reported?.let { ReportSheet(it, onClose = { reported = null }) }
}

/** A name and a number, which open nothing. */
@Composable
private fun FactRow(name: String, value: String) {
    val look = RowLook(GhemotocText.body, GhemotocTokens.colors.heading, GhemotocText.meta)
    ListRow(name, line = null, look, onOpen = null, end = RowEnd(value))
}

/** One note, and its report (CLAUDE.md rule 6). */
@Composable
private fun ReceivedNote(words: String, onReport: () -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(
            stringResource(Res.string.classPoints__chapter__quoted, words),
            Modifier.weight(1f),
            style = GhemotocText.body,
            color = GhemotocTokens.colors.body,
        )
        IconButton(GhemotocIcons.Flag, stringResource(Res.string.appClasses__reportNote), onReport)
    }
}

/** The teacher's points and note, until the class or its contest is closed. */
@Composable
internal fun TeacherPointsWindow(
    points: ChapterPointsAnswer,
    state: ChapterPointsState,
    onSave: (Int?, String) -> Unit,
    onClose: () -> Unit,
) {
    val most = points.teacherMax ?: 0
    var picked by rememberSaveable { mutableStateOf(points.teacher?.points ?: 0) }
    var note by rememberSaveable { mutableStateOf(points.teacher?.note.orEmpty()) }
    WindowPage(
        stringResource(Res.string.classPoints__chapter__teacher__title),
        onClose,
        buttons = if (!points.canTeacherChange) null else ({
            MainButton(
                stringResource(Res.string.classPoints__chapter__teacher__save),
                { onSave(picked, note) },
                isResting = state.isSaving,
            )
            if (points.teacher != null) {
                QuietButton(
                    stringResource(Res.string.classPoints__chapter__teacher__remove),
                    { onSave(null, "") },
                    isResting = state.isSaving,
                )
            }
        }),
    ) {
        if (points.canTeacherChange) {
            PointsSteps(picked, most) { picked = it }
            if (points.areNotesOn == true) {
                NoteField(
                    stringResource(Res.string.classPoints__chapter__teacher__noteLabel),
                    note,
                    points.noteMax ?: 0,
                ) { note = it }
            }
        } else {
            WindowText(stringResource(Res.string.appClasses__ofMost, picked.toString(), most.toString()))
            val why = if (points.isTeacherLocked == true) {
                Res.string.classPoints__chapter__teacher__lockedLine
            } else {
                Res.string.classPoints__chapter__give__locked
            }
            WindowText(stringResource(why))
        }
        state.problem?.let { ProblemLine(stringResource(it.words)) }
    }
}

/** One point less, the points, one point more. */
@Composable
private fun PointsSteps(picked: Int, most: Int, onPick: (Int) -> Unit) {
    val words = stringResource(Res.string.appClasses__ofMost, picked.toString(), most.toString())
    Row(Modifier.fillMaxWidth(), Arrangement.Center, Alignment.CenterVertically) {
        IconButton(
            GhemotocIcons.Minus,
            stringResource(Res.string.classPoints__chapter__teacher__less),
            { onPick((picked - 1).coerceAtLeast(0)) },
        )
        Text(
            words,
            Modifier.padding(horizontal = GhemotocSpace.large).semantics { liveRegion = LiveRegionMode.Polite },
            style = GhemotocText.titleCard,
            color = GhemotocTokens.colors.heading,
        )
        IconButton(
            GhemotocIcons.Plus,
            stringResource(Res.string.classPoints__chapter__teacher__more),
            { onPick((picked + 1).coerceAtMost(most)) },
        )
    }
}
