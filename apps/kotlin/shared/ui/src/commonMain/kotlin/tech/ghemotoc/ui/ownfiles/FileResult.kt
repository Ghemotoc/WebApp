/*
 * What comes of making a file, and the step a file's window is at (S1-E16-41).
 * Who calls it: the makers in this folder and FileWindow.kt.
 * What it calls next: nothing; every function here is plain and tested in FileResultTest.
 */
package tech.ghemotoc.ui.ownfiles

import androidx.compose.runtime.saveable.Saver
import okio.Path.Companion.toPath
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.bookfile.BookFile

/** Why there is no file. */
enum class FileFault {
    /** The phone is offline. */
    NO_CONNECTION,

    /** This phone's fonts miss a letter of the text; Word brings its own. */
    NO_PDF,

    /** This account can't download it at the moment. */
    NOT_OPEN,

    /** Anything else. */
    NOT_MADE,
}

/** The finished file, or why there is none. */
sealed interface FileResult {
    data class Made(val file: BookFile) : FileResult

    data class NotMade(val fault: FileFault) : FileResult
}

/** What a fault of the database means for the file. */
fun faultOf(problem: DataProblem): FileFault =
    if (problem == DataProblem.Offline) FileFault.NO_CONNECTION else FileFault.NOT_MADE

/** Where the window has got to. */
sealed interface FilePhase {
    data object Choosing : FilePhase

    /** The file is being made; leaving this phase stops the work. */
    data object Making : FilePhase

    /** The file waits to be opened or saved. */
    data class Ready(val file: BookFile) : FilePhase

    /** The member saved it under this name. */
    data class Saved(val fileName: String) : FilePhase

    data class Failed(val fault: FileFault) : FilePhase
}

/** The phase after the maker's answer. */
fun phaseAfter(result: FileResult): FilePhase = when (result) {
    is FileResult.Made -> FilePhase.Ready(result.file)
    is FileResult.NotMade -> FilePhase.Failed(result.fault)
}

/**
 * Keeps the phase while the phone turns: work that was running starts again, and a finished file
 * stays ready. Plain texts, because the iPhone keeps nothing else.
 */
val FilePhaseSaver: Saver<FilePhase, Any> = Saver(
    save = { phase ->
        when (phase) {
            is FilePhase.Ready -> with(phase.file) { arrayListOf(READY, name, path.toString(), kind.ending) }
            is FilePhase.Saved -> arrayListOf(SAVED, phase.fileName)
            FilePhase.Making -> arrayListOf(MAKING)
            else -> arrayListOf(CHOOSING)
        }
    },
    restore = { saved ->
        val parts = (saved as List<*>).map { it as String }
        when (parts.first()) {
            READY -> FilePhase.Ready(BookFile(parts[1], parts[2].toPath(), OwnFormat.entries.first { it.ending == parts[3] }))
            SAVED -> FilePhase.Saved(parts[1])
            MAKING -> FilePhase.Making
            else -> FilePhase.Choosing
        }
    },
)

private const val READY = "ready"
private const val SAVED = "saved"
private const val MAKING = "making"
private const val CHOOSING = "choosing"

/** The characters no phone or computer takes in a file's name. */
private val forbidden = Regex("""[\\/:*?"<>|\s]+""")

/** [text] as a file can be called. */
fun fileNameFrom(text: String): String = text.replace(forbidden, " ").trim()

/** A story's address as a file's name: "the-lift", or "story" when nothing of it is left. */
fun fileNameOfSlug(slug: String): String = slug.replace(Regex("[^A-Za-z0-9-]"), "-").ifEmpty { "story" }
