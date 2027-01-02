/*
 * Tests starting, changing, deleting and restoring a story: what is sent, in which order, and how
 * each answer is read (S1-E16-35).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.database.AgeBand
import tech.ghemotoc.core.database.AiDisclosure
import tech.ghemotoc.core.database.CoverKind
import tech.ghemotoc.core.database.CoverStyle
import tech.ghemotoc.core.database.CoverTitleFont
import tech.ghemotoc.core.database.StoryRating
import tech.ghemotoc.core.database.StoryRatingReason
import tech.ghemotoc.core.database.StoryVisibility

private const val OK = """{"outcome":"ok"}"""

/** Answers each function by name; one without an answer of its own says "ok". */
private class StoryAccount(private val answers: Map<String, String> = emptyMap()) : DatabaseCalls {
    val asked = mutableListOf<Pair<String, JsonObject?>>()
    val names: List<String> get() = asked.map { it.first }

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> {
        asked += name to args
        val answer = answers[name] ?: OK
        if (answer == "offline") return DataResult.Failure(DataProblem.Offline)
        return DataResult.Success(DataJson.decodeFromString(result, answer))
    }

    fun sentTo(name: String): JsonObject = requireNotNull(asked.last { it.first == name }.second)
}

private const val MADE = """{"outcome":"ok","slug":"harbor-lights-1"}"""
private const val FIRST_CHAPTER = """{"outcome":"ok","code":"ch1"}"""
private val newAccount = mapOf("create_story" to MADE, "create_chapter" to FIRST_CHAPTER, "register_picture" to "\"pic1\"")

private val newStory = NewStory(
    storyId = "0b9f0f6e-0000-4000-8000-000000000001",
    categorySlug = "fiction",
    languageCode = "en",
    title = "Harbor lights",
    blurb = "A town that never sleeps.",
    tags = listOf("sea"),
    setIn = emptyList(),
    look = StoryCoverLook(),
    picture = null,
    visibility = StoryVisibility.PUBLIC,
    isAppOnly = false,
    labels = StoryLabels(rating = StoryRating.ALL_AGES, ai = AiDisclosure.NO_AI),
)

class OwnStoryTest {
    private val sentFiles = mutableListOf<String>()

    private fun repository(account: DatabaseCalls, tables: TableReads = PreparedTables(emptyMap())): OwnStoryRepository {
        val files = FileUploads { bucket, path, _ ->
            sentFiles += "$bucket/$path"
            DataResult.Success(Unit)
        }
        val website = PreparedWebsite(isSuccess = false, body = "")
        val pictures = PictureUploadRepository(files, account, website)
        return OwnStoryRepository(account, tables, pictures, WritingRepository(account, tables))
    }

    private fun change(account: StoryAccount): JsonObject =
        account.sentTo("update_my_story").getValue("changes").jsonObject

    @Test
    fun aPlainNewStoryIsMadeWithItsFirstChapterAndNothingElseIsAsked() = runTest {
        val account = StoryAccount(newAccount)
        val made = repository(account).create(newStory)
        assertEquals(DataResult.Success(MadeStory("harbor-lights-1", "ch1", hasEverything = true)), made)
        assertEquals(listOf("create_story", "create_chapter"), account.names)
        val sent = account.sentTo("create_story")
        assertEquals("automatic", sent.getValue("cover").jsonObject.getValue("kind").jsonPrimitive.content)
        assertEquals("all_ages", sent.getValue("labels").jsonObject.getValue("rating").jsonPrimitive.content)
        assertEquals("no_ai", sent.getValue("labels").jsonObject.getValue("ai_disclosure").jsonPrimitive.content)
    }

    @Test
    fun whatDiffersFromANewStorysOwnValuesIsSetAfterIt() = runTest {
        val account = StoryAccount(newAccount)
        val wanted = newStory.copy(visibility = StoryVisibility.UNLISTED, isAppOnly = true, setIn = listOf("RO"))
        repository(account).create(wanted)
        val expected = listOf(
            "create_story", "set_my_story_visibility", "set_my_story_app_only", "set_my_story_set_in_countries",
            "create_chapter",
        )
        assertEquals(expected, account.names)
    }

    @Test
    fun aPictureCoverIsSentRegisteredAndThenPutOnTheStory() = runTest {
        val account = StoryAccount(newAccount)
        val look = StoryCoverLook(CoverKind.UPLOAD, style = CoverStyle.PICTURE, titleFont = CoverTitleFont.SANS)
        val made = repository(account).create(newStory.copy(look = look, picture = ReadyPicture(ByteArray(3), "sea.jpg")))
        assertTrue(assertIs<DataResult.Success<MadeStory>>(made).value.hasEverything)
        val expected =
            listOf("create_story", "register_picture", "update_my_story", "set_my_story_cover_look", "create_chapter")
        assertEquals(expected, account.names)
        val path = account.sentTo("register_picture").getValue("target_path").jsonPrimitive.content
        assertEquals(listOf("covers/$path"), sentFiles)
        assertTrue(path.startsWith("${newStory.storyId}/") && path.endsWith(".jpg"))
        assertEquals(path, change(account).getValue("cover").jsonObject.getValue("tall_path").jsonPrimitive.content)
    }

    @Test
    fun aStoryWhoseCoverFailsIsStillThereAndSaysSo() = runTest {
        val account = StoryAccount(newAccount + ("set_my_story_cover_look" to "offline"))
        val made = repository(account).create(newStory.copy(look = StoryCoverLook(titleFont = CoverTitleFont.HAND)))
        assertEquals(DataResult.Success(MadeStory("harbor-lights-1", "ch1", hasEverything = false)), made)
    }

    @Test
    fun aStoryWhoseAnswerWasLostIsFoundAndNotMadeTwice() = runTest {
        val account = StoryAccount(newAccount + ("create_story" to "offline"))
        val tables = PreparedTables(mapOf("stories" to """[{"slug":"harbor-lights-1"}]"""))
        val made = assertIs<DataResult.Success<MadeStory>>(repository(account, tables).create(newStory)).value
        assertEquals("harbor-lights-1", made.slug)
    }

    @Test
    fun anAccountThatCannotWriteMakesNoStory() = runTest {
        val account = StoryAccount(mapOf("create_story" to """{"outcome":"not_active"}"""))
        assertEquals(DataResult.Failure(DataProblem.NotAllowed), repository(account).create(newStory))
        assertEquals(listOf("create_story"), account.names)
    }

    @Test
    fun aChangeSendsOnlyWhatChanged() = runTest {
        val account = StoryAccount()
        val stories = repository(account)
        stories.setTitle("harbor", "Harbor nights")
        assertEquals(setOf("title"), change(account).keys)
        stories.setTags("harbor", listOf("sea", "night"))
        assertEquals(listOf("sea", "night"), change(account).getValue("tag_names").jsonArray.map { it.jsonPrimitive.content })
        stories.setCompleted("harbor", true)
        assertEquals("completed", change(account).getValue("completion_status").jsonPrimitive.content)
        stories.setCommentPause("harbor", CommentPause.ThreeDays)
        assertEquals("3d", change(account).getValue("comments_pause").jsonPrimitive.content)
    }

    @Test
    fun turningCommentsOffKeepsWhoCouldComment() = runTest {
        val account = StoryAccount()
        repository(account).setComments("harbor", CommentRule.Nobody)
        assertEquals(setOf("comments_enabled"), change(account).keys)
        repository(account).setComments("harbor", CommentRule.Followers)
        assertEquals("followers", change(account).getValue("comment_audience").jsonPrimitive.content)
    }

    @Test
    fun aNewLookOnAPictureThatIsThereSendsNoPicture() = runTest {
        val account = StoryAccount()
        val look = StoryCoverLook(CoverKind.UPLOAD, style = CoverStyle.CUSTOM)
        repository(account).setCover("harbor", newStory.storyId, look, picture = null)
        assertEquals(listOf("set_my_story_cover_look"), account.names)
    }

    @Test
    fun aDrawnCoverIsSavedBeforeItsLook() = runTest {
        val account = StoryAccount()
        val look = StoryCoverLook(CoverKind.DRAWN, "waves", "sky", "violet", CoverStyle.INITIAL)
        repository(account).setCover("harbor", newStory.storyId, look, picture = null)
        assertEquals(listOf("update_my_story", "set_my_story_cover_look"), account.names)
        assertEquals("waves", change(account).getValue("cover").jsonObject.getValue("design").jsonPrimitive.content)
    }

    @Test
    fun settingsReadEverythingTheWriterSet() = runTest {
        val row = """[{"id":"s1","slug":"harbor","title":"Harbor","blurb":"By the sea.","language_code":"en",
            "cover_kind":"upload","cover_style":null,"completion_status":"completed","visibility":"unlisted",
            "is_app_only":true,"hidden_in_countries":["SE"],"set_in_countries":["RO"],"comments_enabled":true,
            "comment_audience":"followers","rating":"16_plus","rating_reasons":["drugs"],"ai_disclosure":"no_ai",
            "categories":{"slug":"fiction"},"story_tags":[{"tags":{"name":"sea","tag_names":[{"language_code":"ro","name":"mare"}]}}]}]"""
        val details = repository(StoryAccount(), PreparedTables(mapOf("stories" to row))).details("harbor")
        val story = assertIs<DataResult.Success<StoryDetails>>(details).value
        assertEquals(CommentRule.Followers, story.comments)
        assertEquals(CoverStyle.CUSTOM, story.cover.style)
        assertEquals(listOf("mare"), story.tags.map { it.nameIn("ro") })
        assertEquals(setOf(StoryRatingReason.DRUGS), story.labels.reasons)
        assertTrue(story.isCompleted && story.isAppOnly)
    }

    @Test
    fun aDeletedStoryHasNoSettingsButIsListedForUndo() = runTest {
        val rows = """[{"id":"s1","slug":"old","title":"Old","deleted_at":"2026-12-20T10:00:00Z"},
            {"id":"s2","slug":"new","title":"New","deleted_at":"2026-12-27T10:00:00Z"},
            {"id":"s3","slug":"here","title":"Here"},
            {"id":"s4","slug":"other","title":"Other language","deleted_at":"2026-12-24T10:00:00Z","edition_of_story_id":"s3"},
            {"id":"s5","slug":"with-new","title":"Gone with New","deleted_at":"2026-12-27T10:00:00Z","edition_of_story_id":"s2"}]"""
        val writing = WritingRepository(StoryAccount(), PreparedTables(mapOf("stories" to rows)))
        val listed = assertIs<DataResult.Success<MyWriting>>(writing.everything()).value
        // A language removed alone can come back alone; one that went with its story comes back with it.
        assertEquals(listOf("new", "other", "old"), listed.deleted.map { it.slug })
        assertEquals(listOf("here"), listed.stories.map { it.slug })
        val onlyDeleted = PreparedTables(mapOf("stories" to """[{"id":"s1","slug":"old","title":"Old","deleted_at":"x"}]"""))
        assertEquals(DataResult.Failure(DataProblem.NotFound), repository(StoryAccount(), onlyDeleted).details("old"))
    }

    @Test
    fun aStoryThatIsGoneCannotBeRestored() = runTest {
        val account = StoryAccount(mapOf("restore_my_story" to """{"outcome":"not_found"}"""))
        assertEquals(DataResult.Failure(DataProblem.NotFound), repository(account).restore("old"))
    }

    @Test
    fun aPoemCanFollowTheBookAgain() = runTest {
        val account = StoryAccount(mapOf("set_chapter_rating" to "\"ok\""))
        val stories = repository(account)
        assertEquals(DataResult.Success(ChapterRatingAnswer.Saved), stories.setChapterRating("ch8", null))
        assertEquals(JsonNull, account.sentTo("set_chapter_rating").getValue("new_rating"))
        stories.setChapterRating("ch8", StoryRating.V16_PLUS)
        assertEquals("16_plus", account.sentTo("set_chapter_rating").getValue("new_rating").jsonPrimitive.content)
    }

    @Test
    fun aPoemRatedLowerThanTheBookIsRefused() = runTest {
        val account = StoryAccount(mapOf("set_chapter_rating" to "\"below_book\""))
        val answer = repository(account).setChapterRating("ch8", StoryRating.ALL_AGES)
        assertEquals(DataResult.Success(ChapterRatingAnswer.BelowBook), answer)
    }

    @Test
    fun aStoryFromAPromptRemembersItAndSaysWhenItCouldNot() = runTest {
        val fromPrompt = newStory.copy(promptId = "prompt-1")
        val account = StoryAccount(newAccount + ("start_story_from_prompt" to "true"))
        val made = repository(account).create(fromPrompt)
        assertEquals(DataResult.Success(MadeStory("harbor-lights-1", "ch1", hasEverything = true)), made)
        assertEquals("prompt-1", account.sentTo("start_story_from_prompt").getValue("prompt_id").jsonPrimitive.content)

        val promptIsGone = StoryAccount(newAccount + ("start_story_from_prompt" to "false"))
        val kept = repository(promptIsGone).create(fromPrompt)
        assertEquals(DataResult.Success(MadeStory("harbor-lights-1", "ch1", hasEverything = false)), kept)
    }

    @Test
    fun aSavedChangeTellsTheListsAndAFailedOneDoesNot() = runTest {
        val stories = repository(StoryAccount())
        stories.setTitle("harbor", "Harbor nights")
        assertEquals(1, stories.changes.value)

        val offline = repository(StoryAccount(mapOf("update_my_story" to "offline")))
        offline.setTitle("harbor", "Harbor nights")
        assertEquals(0, offline.changes.value)
    }

    @Test
    fun aDeletedStoryIsToldOnceAndAFailedDeleteIsNot() = runTest {
        val stories = repository(StoryAccount())
        stories.delete("harbor", "Harbor lights")
        assertEquals("Harbor lights", stories.justDeleted.value?.title)
        stories.deletionShown()
        assertNull(stories.justDeleted.value)

        val offline = repository(StoryAccount(mapOf("delete_my_story" to "offline")))
        offline.delete("harbor", "Harbor lights")
        assertNull(offline.justDeleted.value)
    }

    @Test
    fun `genres and moods of a new story go to the database once it is made`() = runTest {
        val account = StoryAccount(newAccount)
        repository(account).create(newStory.copy(genres = listOf("fantasy"), moods = listOf("cosy")))
        assertEquals(
            listOf("create_story", "set_my_story_genres", "set_my_story_moods", "create_chapter"),
            account.names,
        )
        val sent = account.sentTo("set_my_story_genres").getValue("wanted_genres").jsonArray
        assertEquals(listOf("fantasy"), sent.map { it.jsonPrimitive.content })
    }

    @Test
    fun `a genre the database refuses leaves the story made and says a setting is missing`() = runTest {
        val account = StoryAccount(newAccount + ("set_my_story_genres" to "offline"))
        val made = repository(account).create(newStory.copy(genres = listOf("erotica")))
        assertEquals(false, assertIs<DataResult.Success<MadeStory>>(made).value.hasEverything)
    }

}

class StoryLabelsTest {
    @Test
    fun nothingIsPickedForTheWriter() {
        assertNull(StoryLabels().rating)
        assertEquals(setOf(MissingLabel.Rating, MissingLabel.Ai), StoryLabels().missing())
    }

    @Test
    fun aHigherRatingAsksWhyAndAnAdultOneStartsOnTheUsualReason() {
        val answered = StoryLabels(ai = AiDisclosure.NO_AI)
        assertEquals(setOf(MissingLabel.Reasons), answered.rated(StoryRating.V16_PLUS).missing())
        assertEquals(setOf(StoryRatingReason.SEXUAL_CONTENT), answered.rated(StoryRating.V18_PLUS).reasons)
        assertEquals(emptySet(), answered.rated(StoryRating.V18_PLUS).rated(StoryRating.ALL_AGES).reasons)
    }

    @Test
    fun aStoryAboutAbuseNeedsANoteAndAHigherRating() {
        val labels = StoryLabels(StoryRating.ALL_AGES, hasAbuse = true, ai = AiDisclosure.NO_AI)
        assertEquals(setOf(MissingLabel.HigherRating, MissingLabel.ContentNote), labels.missing())
    }

    @Test
    fun onlyAnAdultCanRateAStoryAdult() {
        assertTrue(StoryRating.V18_PLUS in ratingsFor(AgeBand.V18_PLUS))
        listOf(AgeBand.V16_TO_17, AgeBand.UNKNOWN).forEach { age ->
            assertEquals(listOf(StoryRating.ALL_AGES, StoryRating.V16_PLUS), ratingsFor(age))
        }
        assertEquals(listOf(StoryRating.ALL_AGES), ratingsFor(AgeBand.V13_TO_15))
    }
}

class StoryTagsTest {
    @Test
    fun lookAlikesAreOneTag() {
        assertEquals(listOf("Fantezie"), listOf("Fantezie").withTags("fantezie"))
        assertEquals(listOf("piraţi".replace('ţ', 'ț')), emptyList<String>().withTags("piraţi, pirati"))
        assertTrue(isSameTag("Été  noir", "ete noir"))
    }

    @Test
    fun aPastedListGivesSeveralTags() {
        assertEquals(listOf("sea", "Night train"), emptyList<String>().withTags(" sea,, Night   train\n"))
    }

    @Test
    fun anEleventhAndALongTagAreLeftOut() {
        val ten = (1..10).map { "tag $it" }
        assertEquals(ten, ten.withTags("one more"))
        assertEquals(emptyList(), emptyList<String>().withTags("a".repeat(41)))
        assertTrue(hasLongTag("a".repeat(41)))
    }

    @Test
    fun aNameIsFoundWithoutItsAccents() {
        assertEquals("osterrike", "Österrike".inPlainLetters())
        assertEquals("sao tome", "São Tomé".inPlainLetters())
    }
}
