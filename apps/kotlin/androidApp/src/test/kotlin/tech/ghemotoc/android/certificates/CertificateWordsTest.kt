/* What a certificate says and prints (S1-E16-25). */
package tech.ghemotoc.android.certificates

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.ui.certificates.CertificateAnswer
import tech.ghemotoc.ui.certificates.CertificateLanguage
import tech.ghemotoc.ui.certificates.CertificateText
import tech.ghemotoc.ui.certificates.SentencePart
import tech.ghemotoc.ui.certificates.certificateHtml
import tech.ghemotoc.ui.certificates.checkAddress
import tech.ghemotoc.ui.certificates.programmeIn
import tech.ghemotoc.ui.certificates.sentenceParts

private const val CONTEST = """{"id":"1","code":"GH-1","programme_name":"Winter","result":"winner","signed_at":"2027-01-14T10:00:00Z",
    "pen_name":"inkwolf","is_contest":true,"contest_name":{"ro":"Povești de iarnă","en":"Winter stories"},"real_name":"Somebody Else"}"""

private val text = CertificateText(
    language = CertificateLanguage.Romanian,
    kicker = "A story well told",
    name = "Ink & Wolf",
    sentence = "won <b>Tales < 500 words</b> with 8B, June 2027",
    teacher = "runa" to "School no. 8",
    issuer = "product" to "Issued by",
    issued = "15 June 2027",
    check = "Check it",
)

class CertificateWordsTest {
    @Test
    fun `the programme's name stands out in the sentence`() {
        val parts = listOf(SentencePart("won ", false), SentencePart("Spring", true), SentencePart(" with 8B", false))
        assertEquals(parts, sentenceParts("won <b>Spring</b> with 8B"))
        assertEquals(listOf(SentencePart("no marks", false)), sentenceParts("no marks"))
    }

    @Test
    fun `a writing contest has a name in each language`() {
        val certificate = DataJson.decodeFromString(CertificateAnswer.serializer(), CONTEST)
        assertEquals("Winter stories", programmeIn(certificate, CertificateLanguage.English))
        assertEquals("Povești de iarnă", programmeIn(certificate, CertificateLanguage.Romanian))
        assertEquals("Winter", programmeIn(certificate.copy(isContest = false), CertificateLanguage.English))
    }

    @Test
    fun `a certificate has the pen name and no place for a real name`() {
        val certificate = DataJson.decodeFromString(CertificateAnswer.serializer(), CONTEST)
        assertEquals("inkwolf", certificate.penName)
        assertFalse("Somebody Else" in certificate.toString())
    }

    @Test
    fun `the printed page shows what people typed as words, never as marks of the page`() {
        val page = certificateHtml(text, lookColour = "ember")
        assertTrue("Ink &amp; Wolf" in page)
        assertTrue("<b>Tales &lt; 500 words</b> with 8B" in page)
        assertTrue("""lang="ro"""" in page)
        assertTrue("#6B1D12" in page)
    }

    @Test
    fun `a color the app doesn't know prints in plum`() {
        assertEquals(certificateHtml(text, lookColour = "plum"), certificateHtml(text, lookColour = "new_one"))
    }

    @Test
    fun `the shared address checks the code on the website`() {
        assertTrue(checkAddress("GH-1").endsWith("/verify?code=GH-1"))
    }
}
