/*
 * The changed texts of one language, ready to show (S1-E16-115).
 * Who calls it: AppText.kt for a text, FollowTeamTexts.kt to make a set from the database's answer.
 * What it calls next: nothing.
 *
 * A changed text is shown as plain words. One whose blanks don't match the app's own text is left out,
 * so the built-in text shows.
 */
package tech.ghemotoc.ui.teamtexts

/** A blank as the built-in texts have it: %1$s. */
private val numberedBlank = Regex("""%(\d+)\$[ds]""")

/** A blank as the website has it: {{name}} or {{count, number}}. */
private val namedBlank = Regex("""\{\{\s*([A-Za-z0-9_]+)[^}]*\}\}""")

/** Stands between a plural's name and its form in [ChangedTexts.texts]. */
private const val FORM_MARK = "#"

/** The endings the website gives the forms of a plural. */
private val pluralForms = setOf("zero", "one", "two", "few", "many", "other")

/**
 * @property language the interface language they are written in.
 * @property texts by the text's name in the app, a plural with its form after it: "inbox__unread#one".
 */
class ChangedTexts(val language: String = "", private val texts: Map<String, String> = emptyMap()) {
    /** The changed text named [name]; without [values] its blanks stay, like those of a built-in text. */
    fun text(name: String, vararg values: Any): String? = texts[name]?.filledBy(values)

    /** The changed form of the plural [name] for [count]. */
    fun plural(name: String, count: Int, vararg values: Any): String? {
        if (texts.isEmpty()) return null
        return texts[name + FORM_MARK + pluralForm(language, count)]?.filledBy(values)
    }
}

/** This text with its blanks filled, or null when [values] lacks one of them. */
private fun String.filledBy(values: Array<out Any>): String? {
    if (values.isEmpty()) return this
    val numbers = numberedBlank.findAll(this).map { it.groupValues[1].toInt() }
    if (numbers.any { it !in 1..values.size }) return null
    return numberedBlank.replace(this) { values[it.groupValues[1].toInt() - 1].toString() }
}

/**
 * The form of a plural [count] takes in [language], by the Unicode plural rules for whole numbers that
 * Compose follows for the built-in texts. The ten languages of the app are here; another reads like English.
 */
fun pluralForm(language: String, count: Int): String {
    val isMillions = count != 0 && count % 1_000_000 == 0
    return when (language) {
        "ro" -> when {
            count == 1 -> "one"
            count == 0 || count % 100 in 1..19 -> "few"
            else -> "other"
        }
        "fr", "pt" -> if (count in 0..1) "one" else if (isMillions) "many" else "other"
        "es", "it" -> if (count == 1) "one" else if (isMillions) "many" else "other"
        else -> if (count == 1) "one" else "other"
    }
}

/** What the app knows about its own texts. @property blanks the names of a text's blanks in the order the app fills them. */
class OwnTexts(val names: Set<String>, val plurals: Set<String>, val blanks: Map<String, List<String>>)

/**
 * Turns the database's answer into texts by their name in the app.
 *
 * @param rows the changed texts by the website's key, "inbox:unread_one".
 * @param own the app's texts. A row for another text is left out, so nothing from a staff page stays.
 */
fun appTextsFrom(rows: Map<String, String>, own: OwnTexts): Map<String, String> = buildMap {
    for ((key, text) in rows) {
        val name = resourceName(key) ?: continue
        val form = name.substringAfterLast('_')
        val plural = name.removeSuffix("_$form")
        if (name in own.names) {
            numbered(text, own.blanks[name].orEmpty(), needsEach = true)?.let { put(name, it) }
        } else if (form in pluralForms && plural in own.plurals) {
            // "One chapter" may leave out the number that the other form has.
            numbered(text, own.blanks[plural].orEmpty(), needsEach = false)?.let { put(plural + FORM_MARK + form, it) }
        }
    }
}

/** "common__nav__help" for "common:nav.help", as scripts/contracts/app-texts.ts names it; null without a file name. */
private fun resourceName(key: String): String? {
    val file = key.substringBefore(':', "").ifEmpty { return null }
    return (listOf(file) + key.substringAfter(':').split('.')).joinToString("__") { part -> part.replace(Regex("[^A-Za-z0-9]"), "_") }
}

/** [text] with its named blanks numbered by [names], or null when its blanks aren't the app's. */
private fun numbered(text: String, names: List<String>, needsEach: Boolean): String? {
    if (text.isBlank() || numberedBlank.containsMatchIn(text)) return null
    val used = namedBlank.findAll(text).map { it.groupValues[1] }.toSet()
    if (!names.containsAll(used) || (needsEach && used.size != names.size)) return null
    return namedBlank.replace(text) { "%${names.indexOf(it.groupValues[1]) + 1}\$s" }.takeUnless { "{{" in it }
}
