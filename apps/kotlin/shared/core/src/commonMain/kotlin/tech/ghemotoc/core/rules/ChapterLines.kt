/*
 * What a line of a song, an audio drama or a film script is (S1-E16-90; Kotlin port of the
 * website's src/lib/chapter-bracket-names.ts, layout-words.ts and chapter-script-blocks.ts).
 * contracts/rule-cases/chapter-lines.json holds the cases that both pass.
 * Who calls it: the reader's PoemLines.kt, PlaySounds.kt and ScriptLines.kt.
 * What it calls next: nothing.
 *
 * These words are part of the writer's text, in the language of the story, so they are known again
 * in every language of the site, whichever language the app is in.
 */
package tech.ghemotoc.core.rules

/** The longest name in brackets, so that a whole sentence in brackets is never a name. */
private const val LONGEST_BRACKET_NAME = 60

private val bracketLine = Regex("""^\s*\[([^\[\]\n]+)]\s*$""")

/** The heading level of a scene; a level above it is a transition. */
private const val SCENE_LEVEL = 3

/** What is heard in an audio drama beside the voices. */
enum class SoundKind(val code: String, internal val words: Set<String>) {
    SOUND(
        "sound",
        setOf(
            "sound", "sunet", "ljud", "lyd", "geräusch", "son", "sonido", "suono", "som",
            // Short forms that scripts use.
            "sfx", "fx", "sound effect", "sound effects",
        ),
    ),
    MUSIC("music", setOf("music", "muzică", "musik", "musikk", "musique", "música", "musica")),
}

/** The six kinds of line a film script has; [BRACKET] is how a speech is said, "(quietly)". */
enum class ScriptKind(val code: String) {
    SCENE("scene"),
    ACTION("action"),
    CHARACTER("character"),
    BRACKET("bracket"),
    DIALOGUE("dialogue"),
    TRANSITION("transition"),
}

/** "Chorus" for "[Chorus]", or null when [text] is anything else, has no letter or is too long. */
fun bracketNameOf(text: String): String? {
    val name = bracketLine.find(text)?.groupValues?.get(1)?.trim() ?: return null
    // An emoji or a rare letter takes two places in the text and counts as one.
    val length = name.count { !it.isLowSurrogate() }
    // "[…]" and "[1]" are signs in a text, not the name of a part.
    return name.takeIf { it.any(Char::isLetter) && length <= LONGEST_BRACKET_NAME }
}

/** Which kind of line [word] names, in any language of the site, or null for any other word. */
fun soundKindOf(word: String): SoundKind? {
    val wanted = word.trim().lowercase()
    return SoundKind.entries.find { wanted in it.words }
}

/**
 * The kind of a piece of a film script.
 *
 * @param headingLevel 0 for no heading.
 * @param isQuoted it stands in a quote, which is how speech is stored.
 * @param isAllBold every word is bold, which is how a name is stored.
 */
fun scriptKindOf(headingLevel: Int, isQuoted: Boolean, isAllBold: Boolean, words: String): ScriptKind = when {
    headingLevel >= SCENE_LEVEL -> ScriptKind.SCENE
    headingLevel > 0 -> ScriptKind.TRANSITION
    isQuoted -> if (words.trimStart().startsWith('(')) ScriptKind.BRACKET else ScriptKind.DIALOGUE
    isAllBold && words.isNotBlank() -> ScriptKind.CHARACTER
    else -> ScriptKind.ACTION
}
