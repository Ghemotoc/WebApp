/*
 * A chapter's text on this phone until the account has it (S1-E16-13; the website's draftStore.ts).
 * Who calls it: ChapterSaver writes and reads one; WritingDesk and the Write tab list them.
 * What it calls next: DeviceStore.
 *
 * Two members can share a phone, so each text carries the account it was written in, and only that
 * account ever sees it or sends it.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.builtins.ListSerializer
import kotlinx.serialization.builtins.serializer

/** Where the list of kept chapters is, and what each text's key starts with. */
private const val LIST_KEY = "writing.kept_drafts"
private const val DRAFT_KEY = "writing.draft."

/**
 * One kept text.
 *
 * @property account who wrote it (SessionRepository.accountKey); it never leaves the phone.
 * @property baseVersion the version of the saved draft it was written on.
 */
@Serializable
data class KeptDraft(val account: String, val place: ChapterPlace, val words: ChapterWords, val baseVersion: Int)

/** The kept texts. */
class KeptDrafts(private val device: DeviceStore) {
    private val codes = ListSerializer(String.serializer())

    /** Which chapters have a text here. In memory, because two chapters can be saved at once. */
    private val keptCodes: MutableStateFlow<Set<String>> by lazy { MutableStateFlow(readCodes()) }

    /** The text of chapter [code] that [account] wrote, or null. */
    fun read(account: String, code: String): KeptDraft? {
        val text = device.read(DRAFT_KEY + code) ?: return null
        val draft = readOrNull { DataJson.decodeFromString(KeptDraft.serializer(), text) }
        return draft?.takeIf { it.account == account }
    }

    /** Every text [account] has here. */
    fun of(account: String): List<KeptDraft> = keptCodes.value.mapNotNull { read(account, it) }

    /** Keeps [draft], in place of an older one of the same chapter. */
    fun keep(draft: KeptDraft) {
        val code = draft.place.code
        // The text first: a list that names a missing text does no harm, a lost text does.
        device.write(DRAFT_KEY + code, DataJson.encodeToString(KeptDraft.serializer(), draft))
        if (code !in keptCodes.value) changeCodes { it + code }
    }

    /** Forgets the text of chapter [code]: the account has it. */
    fun forget(code: String) {
        if (code !in keptCodes.value) return
        device.remove(DRAFT_KEY + code)
        changeCodes { it - code }
    }

    private fun readCodes(): Set<String> =
        device.read(LIST_KEY)?.let { text -> readOrNull { DataJson.decodeFromString(codes, text) } }.orEmpty().toSet()

    /** Changes the list here and on the device. */
    private fun changeCodes(change: (Set<String>) -> Set<String>) {
        keptCodes.update(change)
        // Another chapter may change the list while this one writes it: the last word must be the newest.
        do {
            val written = keptCodes.value
            device.write(LIST_KEY, DataJson.encodeToString(codes, written.toList()))
        } while (written != keptCodes.value)
    }

    /** What [read] gives, or null for a text another version of the app wrote. */
    private fun <T> readOrNull(read: () -> T): T? =
        try {
            read()
        } catch (_: SerializationException) {
            null
        }
}
