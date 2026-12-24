/*
 * The pictures of the age check and of asking a parent (S1-E16-21; boards H09 to H11 and X05).
 * Who calls it: ScreenPicturesTest. Each picture is the same new member with another answer to one
 * question, so the answers stand here and not in a file for each.
 */
package tech.ghemotoc.android.pictures

import tech.ghemotoc.ui.navigation.AppRoute

private const val AGE_QUESTION = "my_age_check {}"
private const val PARENT_QUESTION = "my_parental_consent {}"
private const val LARGEST = 2f

/** An age check that is asked for, with [more] about where it stands. */
private fun ageCheck(more: String = "", result: String = "pending", canStart: Boolean = true, needsCheck: Boolean = true) =
    mapOf(AGE_QUESTION to """{"outcome":"ok","result":"$result","can_start":$canStart,"needs_check":$needsCheck$more}""")

/** A request to a parent, with [more] about where it stands. */
private fun parent(more: String = "") =
    mapOf(PARENT_QUESTION to """{"outcome":"ok","needs_consent":true,"deadline":"2027-01-06T11:26:41Z"$more}""")

private const val EMAIL_SENT = ""","status":"waiting","parent_email":"parent@example.com","language":"en""""

/** Every picture, with the answers behind it. */
internal fun stepsBeforeWriting(): List<Pair<Map<String, String>, List<Shot>>> = ageCheckShots() + parentShots()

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
private fun Shot.inOtherLooks(): List<Shot> = listOf(
    this,
    copy(name = "$name-night", device = Device.PhoneNight),
    copy(name = "$name-small", device = Device.SmallPhone),
    copy(name = "$name-tablet", device = Device.Tablet),
    copy(name = "$name-ro-large", language = "ro", textSize = LARGEST),
)

private const val START = "Continue with Didit"
