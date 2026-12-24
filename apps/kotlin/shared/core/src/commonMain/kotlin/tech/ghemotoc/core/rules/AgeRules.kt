/*
 * The age rules by country, as the apps apply them before anything is sent (APPS-2d port of
 * src/lib/age-rules.ts; bundle MARKETS-1, stories S1-E2-20 to S1-E2-22).
 *
 * Who calls it: the sign-up and country screens in :shared:ui, with the rows read from
 * public.country_age_rules. The database is the authority: age_rule_for() and age_rule_outcome()
 * apply the same rules again whatever an app sends.
 * Rules (Robert, 6 Nov 2026; research H1 refresh): a region with its own law (Quebec, Florida)
 * wins over its country; a country without a row gets the strictest default, "ZZ" (13 to join,
 * a parent's consent under 16). The age is exact, from the full date of birth (DOB-1, BirthDate.kt).
 * contracts/rule-cases/age-rules.json holds the cases the website and this file both pass.
 */
package tech.ghemotoc.core.rules

/** The code of the default rule, used for any country without its own row. */
const val DEFAULT_RULE_COUNTRY: String = "ZZ"

/**
 * The region code of "province or state not known" (REGION-1): Canada and the US have a rule under
 * it with their strictest ages; elsewhere there is none, so the country's own rule applies.
 */
const val UNKNOWN_REGION: String = "ZZ"

/**
 * One country's (or region's) ages: the fields the rules read from public.country_age_rules.
 *
 * @property regionCode "" for the whole country; a region code (QC, FL) for a region with its
 *   own law.
 * @property minimumAge the youngest age that may join at all.
 * @property parentalConsentBelow below this age a parent's or guardian's consent is needed.
 * @property signupBlockedBelow below this age sign-up is blocked even with a parent's consent
 *   (Australia 16), or null.
 */
data class AgeRule(
    val id: String,
    val countryCode: String,
    val regionCode: String,
    val minimumAge: Int,
    val parentalConsentBelow: Int,
    val signupBlockedBelow: Int?,
)

/** What a rule says about someone, as age_rule_outcome() in the database. */
enum class AgeRuleOutcome(val value: String) {
    OK("ok"),
    CONSENT_NEEDED("consent_needed"),
    UNDER_MINIMUM("under_minimum"),
    BLOCKED("blocked"),
    UNKNOWN("unknown"),
}

/**
 * The rule that applies where someone lives.
 *
 * @param rules every rule.
 * @param countryCode the two-letter country, or null when unknown.
 * @param regionCode the region with its own law, or "".
 * @return the region's rule, else the country's, else the default; null only while the rules
 *   haven't loaded.
 */
fun ruleFor(rules: List<AgeRule>, countryCode: String?, regionCode: String = ""): AgeRule? {
    // Step 1: a region's own law wins (Quebec over Canada).
    val regional = rules.firstOrNull { rule ->
        rule.countryCode == countryCode && regionCode != "" && rule.regionCode == regionCode
    }
    if (regional != null) return regional
    // Step 2: the country's rule, else the strictest default.
    val national = rules.firstOrNull { rule -> rule.countryCode == countryCode && rule.regionCode == "" }
    return national ?: rules.firstOrNull { rule -> rule.countryCode == DEFAULT_RULE_COUNTRY }
}

/**
 * What a rule says about an exact age (DOB-1; as age_rule_outcome_for_age() in the database).
 *
 * @param rule the rule where the person lives.
 * @param age the age in whole years, or null while the date of birth isn't complete.
 * @return the outcome; UNKNOWN without an age or a rule.
 */
fun ageRuleOutcome(rule: AgeRule?, age: Int?): AgeRuleOutcome {
    if (rule == null || age == null) return AgeRuleOutcome.UNKNOWN
    val blockedBelow = rule.signupBlockedBelow
    if (blockedBelow != null && age < blockedBelow) return AgeRuleOutcome.BLOCKED
    if (age < rule.minimumAge) return AgeRuleOutcome.UNDER_MINIMUM
    if (age < rule.parentalConsentBelow) return AgeRuleOutcome.CONSENT_NEEDED
    return AgeRuleOutcome.OK
}

/**
 * The age below which someone can't join at all in this place: the block age when there is one,
 * else the minimum age. The refusal names it ("isn't open to under-16s in Australia").
 *
 * @return the age.
 */
fun joiningAge(rule: AgeRule): Int = maxOf(rule.minimumAge, rule.signupBlockedBelow ?: 0)
