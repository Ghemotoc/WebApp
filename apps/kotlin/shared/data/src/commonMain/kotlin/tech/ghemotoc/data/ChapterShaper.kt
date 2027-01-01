/*
 * What a writer chooses about the open chapter besides its words: its layout, its kind, a poem's
 * line numbers and alignment, and a play's cast (S1-E16-43; the website's chapters.ts and
 * playCast.ts in src/features/writing/api/).
 * Who calls it: the editor; WritingDesk.shaper() makes it.
 * What it calls next: the database functions the website calls, which check that the chapter is the
 * writer's own, and ChapterSaver, so the page shows what the account holds now.
 */
package tech.ghemotoc.data

import kotlinx.serialization.KSerializer
import tech.ghemotoc.core.api.CastMember
import tech.ghemotoc.core.database.SetChapterKindRpc
import tech.ghemotoc.core.database.SetChapterLayoutRpc
import tech.ghemotoc.core.database.SetChapterLineNumbersRpc
import tech.ghemotoc.core.database.SetChapterPoemAlignmentRpc
import tech.ghemotoc.core.database.SetStoryCastRpc

/** The database made the change. */
private const val OK = "ok"

/** What a poem's alignment is called in the database. */
const val POEM_LEFT = "left"
const val POEM_CENTRED = "centre"

/** Changes the chapter that [saver] writes. Each function returns whether the change was made. */
class ChapterShaper internal constructor(
    private val saver: ChapterSaver,
    private val writing: WritingRepository,
    private val calls: DatabaseCalls,
) {
    private val place: ChapterPlace? get() = (saver.sheet.value as? ChapterSheet.Open)?.place

    /**
     * Gives the chapter another layout. Its words are saved first, because both layouts read the
     * same text and a save on its way belongs to the old one. The fields a recipe or a how-to had
     * before come back; without any, its page starts from the text.
     */
    suspend fun setLayout(layout: String): Boolean {
        val code = place?.code ?: return false
        if (saver.saveAndWait() == null) return false
        // Read before anything changes, so a lost connection leaves the chapter as it was.
        val fields = if (isFieldLayout(layout)) fieldsFor(code, layout) ?: return false else StoredFields(null)
        val isDone = change(SetChapterLayoutRpc.NAME, SetChapterLayoutRpc.Args(code, layout), SetChapterLayoutRpc.Args.serializer())
        if (isDone) saver.startLayout(layout, fields)
        return isDone
    }

    /** Whether the chapter can become a recipe or a how-to: the kind of story decides. */
    suspend fun offersRecipes(): Boolean = writing.offersRecipes(place?.categorySlug)

    private suspend fun fieldsFor(code: String, layout: String): StoredFields? =
        (writing.fieldsFor(code, layout) as? DataResult.Success)?.value

    /** Makes the chapter a prologue, an epilogue or another kind. */
    suspend fun setKind(kind: String): Boolean {
        val code = place?.code ?: return false
        if (!change(SetChapterKindRpc.NAME, SetChapterKindRpc.Args(code, kind), SetChapterKindRpc.Args.serializer())) return false
        // Its number counts the chapters of its kind, so that is read again; the kind alone will do without it.
        val number = (writing.chapter(code) as? DataResult.Success)?.value?.place?.number
        saver.changePlace { it.copy(kind = kind, number = number ?: it.number) }
        return true
    }

    /** Shows or hides line numbers for readers of a poem. */
    suspend fun setLineNumbers(isOn: Boolean): Boolean {
        val code = place?.code ?: return false
        val args = SetChapterLineNumbersRpc.Args(code, isOn)
        val isDone = change(SetChapterLineNumbersRpc.NAME, args, SetChapterLineNumbersRpc.Args.serializer())
        if (isDone) saver.changePlace { it.copy(hasLineNumbers = isOn) }
        return isDone
    }

    /** Puts a poem's lines at the left ([POEM_LEFT]) or in the middle ([POEM_CENTRED]). */
    suspend fun setPoemAlignment(alignment: String): Boolean {
        val code = place?.code ?: return false
        val args = SetChapterPoemAlignmentRpc.Args(alignment, code)
        val isDone = change(SetChapterPoemAlignmentRpc.NAME, args, SetChapterPoemAlignmentRpc.Args.serializer())
        if (isDone) saver.changePlace { it.copy(poemAlignment = alignment) }
        return isDone
    }

    /** Changes the characters of the whole play. */
    suspend fun setCast(cast: List<CastMember>): Boolean {
        val slug = place?.storySlug ?: return false
        val args = SetStoryCastRpc.Args(DataJson.encodeToJsonElement(CastMembers, cast), slug)
        val isDone = change(SetStoryCastRpc.NAME, args, SetStoryCastRpc.Args.serializer())
        if (isDone) saver.changePlace { it.copy(cast = cast) }
        return isDone
    }

    /** One call to a function that answers "ok" or why not. */
    private suspend fun <A> change(name: String, args: A, serializer: KSerializer<A>): Boolean {
        val answer = calls.call(name, args, serializer, SetChapterLayoutRpc.result)
        return answer is DataResult.Success && answer.value == OK
    }
}
