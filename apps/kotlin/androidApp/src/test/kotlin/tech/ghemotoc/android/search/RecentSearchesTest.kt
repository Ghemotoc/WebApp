/* The searches kept on the phone (APPS-HUB-5). */
package tech.ghemotoc.android.search

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import tech.ghemotoc.ui.platform.DeviceNotes
import tech.ghemotoc.ui.search.RecentSearches

/** Notes in memory. */
class FakeNotes(val kept: MutableMap<String, String?> = mutableMapOf()) : DeviceNotes {
    override fun read(name: String): String? = kept[name]

    override fun write(name: String, text: String?) {
        kept[name] = text
    }
}

class RecentSearchesTest {
    private val notes = FakeNotes()
    private val recent = RecentSearches(notes)

    @Test
    fun `the newest search comes first and only five stay`() {
        listOf("one", "two", "three", "four", "five", "six").forEach(recent::add)
        assertEquals(listOf("six", "five", "four", "three", "two"), recent.terms.value)
    }

    @Test
    fun `searching for the same words again moves them up, whatever the capitals`() {
        listOf("salt mine", "poppy", "Salt Mine").forEach(recent::add)
        assertEquals(listOf("Salt Mine", "poppy"), recent.terms.value)
    }

    @Test
    fun `the list is there when the app opens again`() {
        recent.add("Poveștile „mării”")
        assertEquals(listOf("Poveștile „mării”"), RecentSearches(notes).terms.value)
    }

    @Test
    fun `taking the last one away leaves nothing on the phone`() {
        recent.add("salt")
        recent.remove("salt")
        assertEquals(emptyList(), recent.terms.value)
        assertNull(notes.kept["recent-searches"])
    }

    @Test
    fun `a note that can't be read counts as none`() {
        listOf("not json", "{}", "[1,", "").forEach { broken ->
            val damaged = FakeNotes(mutableMapOf("recent-searches" to broken))
            assertEquals(emptyList(), RecentSearches(damaged).terms.value)
        }
    }
}
