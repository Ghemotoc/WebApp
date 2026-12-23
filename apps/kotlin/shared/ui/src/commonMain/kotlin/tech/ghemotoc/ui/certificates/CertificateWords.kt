/*
 * The words of a certificate in English and Romanian, whatever language the app is in (S1-E16-25):
 * the member picks the language it prints in.
 * Who calls it: CertificateScreen draws them, CertificatePrint prints them.
 * What it calls next: the texts named eachLanguage__…, which the text generator writes into every
 * language's file. CertificateWordsTest covers the functions here.
 */
package tech.ghemotoc.ui.certificates

import androidx.compose.runtime.Composable
import kotlin.time.Instant
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.classes.ClassResult
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.eachLanguage__en__appProfile__longDate
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__april
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__august
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__december
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__february
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__january
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__july
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__june
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__march
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__may
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__november
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__october
import tech.ghemotoc.ui.resources.eachLanguage__en__appSignIn__months__september
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__page__checkAt
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__didContestFinalist
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__didContestParticipant
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__didContestWinner
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__didFinalist
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__didParticipant
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__didReadersChoice
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__didWinner
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__issuedBy
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__issuedSigned
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__kicker
import tech.ghemotoc.ui.resources.eachLanguage__en__certificates__sheet__teacherRole
import tech.ghemotoc.ui.resources.eachLanguage__ro__appProfile__longDate
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__april
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__august
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__december
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__february
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__january
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__july
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__june
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__march
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__may
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__november
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__october
import tech.ghemotoc.ui.resources.eachLanguage__ro__appSignIn__months__september
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__page__checkAt
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__didContestFinalist
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__didContestParticipant
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__didContestWinner
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__didFinalist
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__didParticipant
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__didReadersChoice
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__didWinner
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__issuedBy
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__issuedSigned
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__kicker
import tech.ghemotoc.ui.resources.eachLanguage__ro__certificates__sheet__teacherRole
import tech.ghemotoc.ui.story.interfaceLanguage

/** The sentences for each result. Each marks the programme's name with <b>. */
internal class CertificateSentences(
    val winner: StringResource,
    val finalist: StringResource,
    val participant: StringResource,
    val readersChoice: StringResource,
)

/** One language a certificate prints in. @property code as in the web's lang attribute. */
enum class CertificateLanguage(
    val code: String,
    internal val kicker: StringResource,
    internal val teacherRole: StringResource,
    internal val issuedBy: StringResource,
    internal val issuedSigned: StringResource,
    internal val checkAt: StringResource,
) {
    English(
        "en",
        Res.string.eachLanguage__en__certificates__sheet__kicker,
        Res.string.eachLanguage__en__certificates__sheet__teacherRole,
        Res.string.eachLanguage__en__certificates__sheet__issuedBy,
        Res.string.eachLanguage__en__certificates__sheet__issuedSigned,
        Res.string.eachLanguage__en__certificates__page__checkAt,
    ),
    Romanian(
        "ro",
        Res.string.eachLanguage__ro__certificates__sheet__kicker,
        Res.string.eachLanguage__ro__certificates__sheet__teacherRole,
        Res.string.eachLanguage__ro__certificates__sheet__issuedBy,
        Res.string.eachLanguage__ro__certificates__sheet__issuedSigned,
        Res.string.eachLanguage__ro__certificates__page__checkAt,
    ),
}

/** The language the app is in, or English where a certificate has no words in it. */
@Composable
internal fun interfaceCertificateLanguage(): CertificateLanguage {
    val interfaceCode = interfaceLanguage()
    return CertificateLanguage.entries.firstOrNull { it.code == interfaceCode } ?: CertificateLanguage.English
}

/** The sentences for a class. */
private fun classSentences(language: CertificateLanguage): CertificateSentences = when (language) {
    CertificateLanguage.English -> CertificateSentences(
        Res.string.eachLanguage__en__certificates__sheet__didWinner,
        Res.string.eachLanguage__en__certificates__sheet__didFinalist,
        Res.string.eachLanguage__en__certificates__sheet__didParticipant,
        Res.string.eachLanguage__en__certificates__sheet__didReadersChoice,
    )
    CertificateLanguage.Romanian -> CertificateSentences(
        Res.string.eachLanguage__ro__certificates__sheet__didWinner,
        Res.string.eachLanguage__ro__certificates__sheet__didFinalist,
        Res.string.eachLanguage__ro__certificates__sheet__didParticipant,
        Res.string.eachLanguage__ro__certificates__sheet__didReadersChoice,
    )
}

/** The sentences for a writing contest, which has no Readers' choice. */
private fun contestSentences(language: CertificateLanguage): CertificateSentences = when (language) {
    CertificateLanguage.English -> CertificateSentences(
        Res.string.eachLanguage__en__certificates__sheet__didContestWinner,
        Res.string.eachLanguage__en__certificates__sheet__didContestFinalist,
        Res.string.eachLanguage__en__certificates__sheet__didContestParticipant,
        Res.string.eachLanguage__en__certificates__sheet__didContestParticipant,
    )
    CertificateLanguage.Romanian -> CertificateSentences(
        Res.string.eachLanguage__ro__certificates__sheet__didContestWinner,
        Res.string.eachLanguage__ro__certificates__sheet__didContestFinalist,
        Res.string.eachLanguage__ro__certificates__sheet__didContestParticipant,
        Res.string.eachLanguage__ro__certificates__sheet__didContestParticipant,
    )
}

/**
 * Every word of one certificate in one language.
 *
 * @property sentence with <b> around the programme.
 * @property teacher who signed, and for which school; null for a writing contest.
 * @property issuer the product's name and "Issued by".
 */
data class CertificateText(
    val language: CertificateLanguage,
    val kicker: String,
    val name: String,
    val sentence: String,
    val teacher: Pair<String, String>?,
    val issuer: Pair<String, String>,
    val issued: String,
    val check: String,
)

/** The words of [certificate] in [language]. */
@Composable
internal fun certificateText(certificate: CertificateAnswer, language: CertificateLanguage): CertificateText {
    val moment = Instant.parseOrNull(certificate.signedAt)
    val productName = GhemotocBrand.productName
    val teacher = certificate.teacherName?.takeUnless { certificate.isContest }?.let {
        // The teacher signs for the school when there is one, as on the website.
        it to (certificate.schoolName ?: stringResource(language.teacherRole))
    }
    return CertificateText(
        language = language,
        kicker = stringResource(language.kicker),
        name = certificate.penName,
        sentence = certificateSentence(certificate, language, moment),
        teacher = teacher,
        issuer = productName to stringResource(language.issuedBy),
        issued = stringResource(language.issuedSigned, moment?.let { dateIn(it, language) }.orEmpty()),
        check = stringResource(language.checkAt, siteDomain(), certificate.code),
    )
}

/** "won <b>Spring stories</b> with 8B, June 2027". */
@Composable
private fun certificateSentence(certificate: CertificateAnswer, language: CertificateLanguage, moment: Instant?): String {
    val sentences = if (certificate.isContest) contestSentences(language) else classSentences(language)
    val sentence = when (certificate.result) {
        ClassResult.Winner -> sentences.winner
        ClassResult.Finalist -> sentences.finalist
        ClassResult.Participant -> sentences.participant
        ClassResult.ReadersChoice -> sentences.readersChoice
    }
    val month = moment?.let { monthIn(it, language) }.orEmpty()
    val programme = programmeIn(certificate, language)
    return if (certificate.isContest) {
        stringResource(sentence, programme, month)
    } else {
        stringResource(sentence, programme, certificate.className.orEmpty(), month)
    }
}

/** What it was for: a writing contest has a name in each language. */
fun programmeIn(certificate: CertificateAnswer, language: CertificateLanguage): String {
    val name = certificate.contestName?.takeIf { certificate.isContest } ?: return certificate.programmeName
    return if (language == CertificateLanguage.Romanian) name.ro else name.en
}

/** The site without "https://", as it is printed. */
internal fun siteDomain(): String = GhemotocBrand.siteUrl.substringAfter("://")

/** Where anyone checks a code, without an account. */
fun checkAddress(code: String): String = "${GhemotocBrand.siteUrl}/verify?code=$code"

/** A piece of a sentence. */
data class SentencePart(val words: String, val isBold: Boolean)

/** The pieces of [sentence], split at its <b> marks. */
fun sentenceParts(sentence: String): List<SentencePart> {
    val before = sentence.substringBefore(BOLD_START)
    if (before.length == sentence.length) return listOf(SentencePart(sentence, isBold = false))
    // The last end mark: a programme could hold the mark itself, and stays whole.
    val bold = sentence.substringAfter(BOLD_START).substringBeforeLast(BOLD_END)
    val after = sentence.substringAfterLast(BOLD_END, missingDelimiterValue = "")
    return listOf(SentencePart(before, false), SentencePart(bold, true), SentencePart(after, false)).filter { it.words.isNotEmpty() }
}

private const val BOLD_START = "<b>"
private const val BOLD_END = "</b>"

/** "June 2027". */
@Composable
private fun monthIn(moment: Instant, language: CertificateLanguage): String {
    val day = dayOf(moment)
    return "${stringResource(monthsIn(language)[day.month - 1])} ${day.year}"
}

/** "15 June 2027", in the order the language writes it. */
@Composable
private fun dateIn(moment: Instant, language: CertificateLanguage): String {
    val day = dayOf(moment)
    val pattern = when (language) {
        CertificateLanguage.English -> Res.string.eachLanguage__en__appProfile__longDate
        CertificateLanguage.Romanian -> Res.string.eachLanguage__ro__appProfile__longDate
    }
    return stringResource(pattern, day.day.toString(), stringResource(monthsIn(language)[day.month - 1]), day.year.toString())
}

private fun monthsIn(language: CertificateLanguage): List<StringResource> = when (language) {
    CertificateLanguage.English -> englishMonths
    CertificateLanguage.Romanian -> romanianMonths
}

private val englishMonths: List<StringResource> = listOf(
    Res.string.eachLanguage__en__appSignIn__months__january,
    Res.string.eachLanguage__en__appSignIn__months__february,
    Res.string.eachLanguage__en__appSignIn__months__march,
    Res.string.eachLanguage__en__appSignIn__months__april,
    Res.string.eachLanguage__en__appSignIn__months__may,
    Res.string.eachLanguage__en__appSignIn__months__june,
    Res.string.eachLanguage__en__appSignIn__months__july,
    Res.string.eachLanguage__en__appSignIn__months__august,
    Res.string.eachLanguage__en__appSignIn__months__september,
    Res.string.eachLanguage__en__appSignIn__months__october,
    Res.string.eachLanguage__en__appSignIn__months__november,
    Res.string.eachLanguage__en__appSignIn__months__december,
)

private val romanianMonths: List<StringResource> = listOf(
    Res.string.eachLanguage__ro__appSignIn__months__january,
    Res.string.eachLanguage__ro__appSignIn__months__february,
    Res.string.eachLanguage__ro__appSignIn__months__march,
    Res.string.eachLanguage__ro__appSignIn__months__april,
    Res.string.eachLanguage__ro__appSignIn__months__may,
    Res.string.eachLanguage__ro__appSignIn__months__june,
    Res.string.eachLanguage__ro__appSignIn__months__july,
    Res.string.eachLanguage__ro__appSignIn__months__august,
    Res.string.eachLanguage__ro__appSignIn__months__september,
    Res.string.eachLanguage__ro__appSignIn__months__october,
    Res.string.eachLanguage__ro__appSignIn__months__november,
    Res.string.eachLanguage__ro__appSignIn__months__december,
)
