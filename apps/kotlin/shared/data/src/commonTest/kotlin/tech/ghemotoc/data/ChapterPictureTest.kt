/*
 * Tests sending a picture for a chapter and seeing the ones already there (S1-E16-43).
 * Who calls it: the shared data tests on every platform.
 */
package tech.ghemotoc.data

import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonPrimitive
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertTrue

class ChapterPictureTest {
    private val sentFiles = mutableListOf<String>()

    private fun repository(account: FakeDatabaseCalls): ChapterPictureRepository {
        val files = FileUploads { bucket, path, _ ->
            sentFiles += "$bucket/$path"
            DataResult.Success(Unit)
        }
        return ChapterPictureRepository(account, PictureUploadRepository(files, account, PreparedWebsite(false, "")))
    }

    @Test
    fun aPictureGoesInTheChaptersOwnFolderAndItsIdComesBack() = runTest {
        val account = FakeDatabaseCalls("\"pic7\"")
        val sent = repository(account).send("row4", ReadyPicture(ByteArray(3), "stairs.jpg"))
        assertEquals(DataResult.Success("pic7"), sent)
        assertTrue(sentFiles.single().startsWith("chapter-images/row4/"))
        assertEquals(listOf("register_chapter_picture"), account.names)
        val path = account.sentArgs.single()!!.getValue("target_path").jsonPrimitive.content
        assertEquals("chapter-images/$path", sentFiles.single())
    }

    @Test
    fun aPictureTheAccountRefusesIsNotAdded() = runTest {
        val sent = repository(FakeDatabaseCalls(problem = DataProblem.TooMany)).send("row4", ReadyPicture(ByteArray(3), "a.jpg"))
        assertEquals(DataProblem.TooMany, assertIs<DataResult.Failure>(sent).problem)
    }

    @Test
    fun theWritersPicturesAreFoundById() = runTest {
        val account = FakeDatabaseCalls("""{"pic7":{"state":"shown","bucket":"chapter-images","path":"row4/a.jpg"}}""")
        val states = assertIs<DataResult.Success<Map<String, *>>>(repository(account).states(listOf("pic7", "gone"))).value
        assertEquals(setOf("pic7"), states.keys)
    }
}
