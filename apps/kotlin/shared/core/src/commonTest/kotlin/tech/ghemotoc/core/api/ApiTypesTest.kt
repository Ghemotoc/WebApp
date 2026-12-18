/*
 * Tests for the generated /api types (APPS-2d): they write the JSON the website's zod schemas
 * accept and read what the server answers, so an app and the website send the same bodies.
 * They run on the JVM, the iPhone simulator and Android from the same file.
 */
package tech.ghemotoc.core.api

import kotlinx.serialization.json.Json
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class ApiTypesTest {
    /** The settings the apps decode with: fields a newer server adds don't break older apps. */
    private val json = Json { ignoreUnknownKeys = true }

    @Test
    fun aDrawnCoverIsWrittenWithItsKindSoTheServerKnowsWhichCoverItIs() {
        val cover: StoryCover = StoryCover.Drawn(
            design = StoryCover.Drawn.Design.STRIPES,
            background = StoryCover.Drawn.Background.SKY,
            accent = StoryCover.Drawn.Accent.INK,
        )

        val sent = json.encodeToString(StoryCover.serializer(), cover)

        assertTrue(sent.contains("\"kind\":\"drawn\""))
        assertTrue(sent.contains("\"design\":\"stripes\""))
    }

    @Test
    fun anAutomaticCoverIsReadFromItsKindAlone() {
        val cover = json.decodeFromString(StoryCover.serializer(), """{"kind":"automatic"}""")

        assertEquals(StoryCover.Automatic, cover)
    }

    @Test
    fun anAvatarAlwaysSendsItsStyleAndVersionBecauseTheServerChecksThem() {
        val recipe = AvatarRecipe(
            skin = "f2d3b1",
            hair = "fonze",
            hairColour = "2a0e33",
            eyebrows = "up",
            eyes = "eyes",
            mouth = "smile",
            nose = "curve",
            facialHair = "none",
            glasses = "none",
            earrings = "none",
            extrasColour = "ca064b",
            shirt = "open",
            shirtColour = "f6f1fb",
            background = "ffffff",
        )

        val sent = json.encodeToString(AvatarRecipe.serializer(), recipe)

        assertTrue(sent.contains("\"style\":\"micah\""))
        assertTrue(sent.contains("\"version\":1"))
    }

    @Test
    fun aContactMessageLeavesOutTheFieldsNobodyFilledIn() {
        val request = ContactRequest(
            topic = ContactRequest.Topic.BUG_REPORT,
            message = "The reader skips a page.",
            email = "reader@example.com",
            language = ContactRequest.Language.EN,
            bugKind = ContactRequest.BugKind.BROKE,
        )

        val sent = json.encodeToString(ContactRequest.serializer(), request)

        assertTrue(sent.contains("\"topic\":\"bug_report\""))
        assertFalse(sent.contains("pageContext"))
        assertFalse(sent.contains("handle"))
    }

    @Test
    fun anEmbedFailureIsReadWithItsWait() {
        val failure = json.decodeFromString(
            EmbedFailure.serializer(),
            """{"error":"too_many","waitMinutes":5,"later":true}""",
        )

        assertEquals(EmbedFailure.Error.TOO_MANY, failure.error)
        assertEquals(5L, failure.waitMinutes)
    }

    @Test
    fun aPlayCastIsAListOfCastMembersAndANoteDefaultsToEmpty() {
        val cast: PlayCast = json.decodeFromString("""[{"name":"Lia"}]""")

        assertEquals(listOf(CastMember(name = "Lia", note = "")), cast)
    }
}
