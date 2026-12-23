/*
 * PersonalDetails.kt: spots contact details in a text before it goes out (APPS-ME-1; the port of
 * the website's src/features/privacy/lib/personalDetails.ts, bundle MUST-1).
 *
 * Who calls it: Edit profile before it saves a bio; later comments, posts and messages.
 * What it calls next: nothing. The text never leaves the phone and nothing found is kept.
 *
 * Change personalDetails.ts first, then here, and add a case to
 * contracts/rule-cases/personal-details.json, which both run.
 */
package tech.ghemotoc.core.rules

/** A kind of contact detail. */
enum class PersonalDetailKind(val value: String) {
    Email("email"),
    Phone("phone"),
    Address("address"),
    School("school"),
}

private val email = Regex("""[\p{L}0-9._%+-]+@[\p{L}0-9-]+(?:\.[\p{L}0-9-]+)*\.\p{L}{2,}""")

/** A run of digits with the marks people put between them; [isPhoneShaped] decides. */
private val phoneCandidate = Regex("""[+(]?\d[\d\s.\-()]{6,}\d""")

/** 555-123-4567. */
private val groupedPhone = Regex("""\d{3}[\s.-]\d{3}[\s.-]\d{4}""")

private val phoneStart = Regex("^[+(0]")

/** The digits a phone number has, country code included. */
private val phoneDigits = 9..15

/** Street names with a number: Romanian, English, then the Nordic languages. */
private val addresses = listOf(
    Regex(
        """(?:^|[^\p{L}])(?:strada|str\.|bd\.|bulevardul|calea|aleea|[șş]oseaua|soseaua|pia[țţ]a|piata)""" +
            """\s+[\p{L}][\p{L}.' -]{1,40}?\s*(?:nr\.?|num[ăa]rul)?\s*\d+""",
        RegexOption.IGNORE_CASE,
    ),
    Regex(
        """\b\d{1,5}\s+(?:[A-Z][\p{L}'-]+\s+){0,2}""" +
            """(?:[Ss]treet|St|[Rr]oad|Rd|[Aa]venue|Ave|[Ll]ane|Ln|[Dd]rive|Dr|[Ww]ay|[Cc]lose|""" +
            """[Cc]ourt|[Cc]rescent|[Bb]oulevard|Blvd|[Pp]lace|[Tt]errace)\b""",
    ),
    Regex("""\p{L}+(?:gatan|gata|v[äa]gen|vej|veien|veg|gate)\s+\d+""", RegexOption.IGNORE_CASE),
)

/**
 * Names of schools: Romanian, English, then the Nordic languages. The website's Romanian pattern
 * asks for a capital but ignores case, so any letter fits; here that is written out.
 */
private val schools = listOf(
    Regex(
        """(?:^|[^\p{L}])(?:[șş]coala|scoala|liceul|colegiul)\s+""" +
            """(?:gimnazial[ăa]\s+|na[țţ]ional\s+|tehnic\s+|teoretic\s+)?(?:nr\.?\s*\d+|["„“]?\p{L})""",
        RegexOption.IGNORE_CASE,
    ),
    Regex(
        """\p{Lu}[\p{L}'-]+(?:\s+\p{Lu}[\p{L}'-]+)*\s+""" +
            """(?:High School|Primary School|Secondary School|Grammar School|Middle School|""" +
            """Elementary School|Academy|College)\b""",
    ),
    Regex("""\p{L}+(?:skolan|skola|skole|skolen|gymnasiet)\b""", RegexOption.IGNORE_CASE),
)

/** True when a run of digits is as long as a phone number and starts or groups like one. */
private fun isPhoneShaped(candidate: String): Boolean {
    if (candidate.count { it in '0'..'9' } !in phoneDigits) return false
    val trimmed = candidate.trim()
    return phoneStart.containsMatchIn(trimmed) || groupedPhone.containsMatchIn(trimmed)
}

/**
 * The kinds of contact detail in [text], each once; empty when it can go out as it is.
 * Each kind is looked for on its own, so one match never hides another.
 */
fun findPersonalDetails(text: String): List<PersonalDetailKind> = buildList {
    if (email.containsMatchIn(text)) add(PersonalDetailKind.Email)
    if (phoneCandidate.findAll(text).any { isPhoneShaped(it.value) }) add(PersonalDetailKind.Phone)
    if (addresses.any { it.containsMatchIn(text) }) add(PersonalDetailKind.Address)
    if (schools.any { it.containsMatchIn(text) }) add(PersonalDetailKind.School)
}
