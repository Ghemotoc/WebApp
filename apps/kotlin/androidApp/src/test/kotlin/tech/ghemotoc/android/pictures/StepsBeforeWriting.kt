/*
 * The pictures of new terms, a missing date of birth (S1-E16-37; boards H04 and H17), the age check
 * and asking a parent (S1-E16-21; boards H09 to H11 and X05).
 * Who calls it: ScreenPicturesTest. Each picture is the same new member with another answer to one
 * question, so the answers stand here and not in a file for each.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.navigation.AppRoute

private const val AGE_QUESTION = "my_age_check {}"
private const val PARENT_QUESTION = "my_parental_consent {}"
internal const val TERMS_QUESTION = "my_legal_documents_to_accept {}"
private const val FINISH_QUESTION = "my_finish_account {}"
private const val LARGEST = 2f

/** An age check that is asked for, with [more] about where it stands. */
private fun ageCheck(more: String = "", result: String = "pending", canStart: Boolean = true, needsCheck: Boolean = true) =
    mapOf(AGE_QUESTION to """{"outcome":"ok","result":"$result","can_start":$canStart,"needs_check":$needsCheck$more}""")

/** A request to a parent, with [more] about where it stands. */
private fun parent(more: String = "") =
    mapOf(PARENT_QUESTION to """{"outcome":"ok","needs_consent":true,"deadline":"2027-01-06T11:26:41Z"$more}""")

private const val EMAIL_SENT = ""","status":"waiting","parent_email":"parent@example.com","language":"en""""

/** Every picture, with the answers behind it. */
internal fun stepsBeforeWriting(): List<Pair<Map<String, String>, List<Shot>>> = termsShots() + finishShots() + choicesShots() + ageCheckShots() + parentShots()

/** New terms in both documents people meet most. */
internal const val NEW_TERMS = """[
    {"document_slug":"terms","version_label":"1.8","change_summary":"The rules for downloads of classics are new."},
    {"document_slug":"privacy","version_label":"1.8","change_summary":"The notice says how long a report is kept."}]"""

/** An account with what [missing] says. */
private fun finish(missing: String) = mapOf(FINISH_QUESTION to """{$missing,"email":"noor@example.com"}""")

/** What a new member of [ageBand] chose so far. */
private fun choices(ageBand: String) = mapOf(
    "my_onboarding {}" to """{"outcome":"ok","is_due":true,"has_handle":true,"age_band":"$ageBand","country_code":"RO"}""",
    "save_my_preferences {\"read_categories\":[],\"topic_tag_ids\":[],\"write_categories\":[]}" to "null",
)

/** The first choices after joining: two steps, and staying safe under 18. */
private fun choicesShots(): List<Pair<Map<String, String>, List<Shot>>> {
    val language = Shot("first-choices", route = AppRoute.FirstChoices)
    val likes = language.copy(name = "first-choices-likes", taps = listOf("Next"))
    val safety = language.copy(name = "first-choices-safety", taps = listOf("Next", "Next"))
    return listOf(
        choices("18_plus") to language.inOtherLooks() + likes.inOtherLooks().map { it.inItsLanguage("Next" to "Mai departe") } + Shot("home-first-choices"),
        choices("16_to_17") to safety.inOtherLooks().map { it.inItsLanguage("Next" to "Mai departe") },
        choices("13_to_15") to listOf(safety.copy(name = "first-choices-safety-under-16")),
    )
}

/** The same picture; in Romanian it presses the button by its Romanian name. */
private fun Shot.inItsLanguage(name: Pair<String, String>): Shot =
    if (language == "ro") copy(taps = taps.map { if (it == name.first) name.second else it }) else this

/** The box on Home. */
private fun termsShots(): List<Pair<Map<String, String>, List<Shot>>> =
    listOf(mapOf(TERMS_QUESTION to NEW_TERMS) to Shot("home-new-terms").inOtherLooks())

/** The date of birth, the email, and Home's box for both. */
private fun finishShots(): List<Pair<Map<String, String>, List<Shot>>> {
    val page = Shot("finish-account", route = AppRoute.FinishAccount)
    val onlyDate = """"needs_birth_date":true,"needs_email":false"""
    return listOf(
        finish(onlyDate) to page.inOtherLooks() + Shot("home-finish-account") + page.copy(name = "finish-account-missing", taps = listOf("Save")),
        finish(""""needs_birth_date":true,"needs_email":true""") to
            listOf(page.copy(name = "finish-account-two"), page.copy(name = "finish-account-two-ro-large", language = "ro", textSize = LARGEST)),
        finish(""""needs_birth_date":false,"needs_email":true""") to listOf(page.copy(name = "finish-account-email")),
    )
}

/** The age check, from the first page to its results. */
private fun ageCheckShots(): List<Pair<Map<String, String>, List<Shot>>> {
    val page = Shot("age-check", route = AppRoute.AgeCheck)
    val checking = ageCheck(""","is_checking":true""")
    val proof = ageCheck(""","proof":{"can_send":true,"is_deleted_without":true}""", result = "failed", canStart = false)
    return listOf(
        ageCheck() to page.inOtherLooks() + Shot("home-age-check") + page.copy(name = "age-check-refused", taps = listOf(START)),
        checking to listOf(page.copy(name = "age-checking"), page.copy(name = "age-still-checking", isAfterAWait = true)),
        ageCheck(result = "18_or_over", canStart = false, needsCheck = false) to listOf(page.copy(name = "age-confirmed")),
        ageCheck(""","can_ask_manual":true""", result = "failed") to listOf(page.copy(name = "age-failed")),
        proof to listOf(page.copy(name = "age-proof-needed"), page.copy(name = "age-proof-needed-ro-large", language = "ro", textSize = LARGEST)),
    )
}

/** Asking a parent, the email that went out, and Home's card for both. */
private fun parentShots(): List<Pair<Map<String, String>, List<Shot>>> {
    val page = Shot("ask-parent", route = AppRoute.AskParent)
    val home = Shot("home-ask-parent")
    return listOf(
        parent() to page.inOtherLooks() + page.copy(name = "ask-parent-sv", language = "sv") + home + page.copy(name = "ask-parent-problem", taps = listOf("Send the email")),
        parent(EMAIL_SENT) to listOf(
            page.copy(name = "ask-parent-sent"),
            home.copy(name = "home-parent-asked"),
            home.copy(name = "home-parent-asked-night", device = Device.PhoneNight),
            home.copy(name = "home-parent-asked-ro-large", language = "ro", textSize = LARGEST),
        ),
    )
}

/** This page on the phone, at night, on the smallest phone, on a tablet, and in Romanian with the largest text. */
internal fun Shot.inOtherLooks(): List<Shot> = listOf(
    this,
    copy(name = "$name-night", device = Device.PhoneNight),
    copy(name = "$name-small", device = Device.SmallPhone),
    copy(name = "$name-tablet", device = Device.Tablet),
    copy(name = "$name-ro-large", language = "ro", textSize = LARGEST),
)

private const val START = "Continue with Didit"
