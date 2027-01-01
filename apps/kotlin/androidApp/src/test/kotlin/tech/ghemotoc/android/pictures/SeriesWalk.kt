/*
 * Gives a series another name and deletes it, the way a finger and a keyboard do (S1-E16-41), with
 * pictures of the two windows.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: openApp() over SeriesAccount; the fingers of EditorWalk.kt.
 */
package tech.ghemotoc.android.pictures

import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.serialization.KSerializer
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.DatabaseCalls
import tech.ghemotoc.data.GhemotocBackend
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.navigation.TopLevelDestination

private const val STORY = "sample-5"
private const val OLD_NAME = "The Lift stories"
private const val NEW_NAME = "Under Slănic"

/** The writer of the Atlas pictures, whose one series remembers its name. */
private class SeriesAccount(private val sample: SampleDatabase = SampleDatabase("atlas-pages", live = null)) :
    DatabaseCalls, TableReads by sample {
    /** Null once it is deleted. */
    @Volatile var name: String? = OLD_NAME

    /** True while the database can't take a change. */
    @Volatile var refuses = false

    override suspend fun <R> call(name: String, args: JsonObject?, result: KSerializer<R>): DataResult<R> = when (name) {
        "my_series" -> DataResult.Success(DataJson.decodeFromString(result, series()))
        "rename_series" -> change(result) { this.name = args?.get("new_name")?.jsonPrimitive?.contentOrNull }
        "delete_series" -> change(result) { this.name = null }
        else -> sample.call(name, args, result)
    }

    private fun <R> change(result: KSerializer<R>, make: () -> Unit): DataResult<R> {
        if (refuses) return DataResult.Failure(DataProblem.Offline)
        make()
        return DataResult.Success(DataJson.decodeFromString(result, "{}"))
    }

    private fun series(): String = if (name == null) "[]" else """[{"slug":"lift-stories","name":"$name","books":[
        {"storyId":"id-sample-5","slug":"sample-5","title":"Under the Lift"},
        {"storyId":"id-sample-10","slug":"sample-10","title":"On Being Bad at Chess"}]}]"""
}

/** Another name, a try that doesn't save, and the end of the series. */
fun walkThroughASeries() {
    val account = SeriesAccount()
    val backend = GhemotocBackend.forTesting(FixedSession(isSignedIn = true), account, tables = account)
    val app = openApp(Shot("series", TopLevelDestination.Write, AppRoute.StorySeries(STORY)), backend)
    app.lookFor("the series") { app.shows(OLD_NAME) }
    app.tapOn("Series settings")
    app.tapOn("Rename")
    app.lookFor("the field") { app.holdsText(OLD_NAME) }
    app.savePicture("window-series-name")
    app.type("", "Name of the series")
    app.tapOn("Save")
    app.lookFor("what is missing") { app.showsPart("Give the series a name.") }

    // The words stay in the window while the save doesn't work.
    account.refuses = true
    app.type(NEW_NAME, "Name of the series")
    app.tapOn("Save")
    app.lookFor("why it didn't save") { app.showsPart("That wasn’t saved. Try again.") }
    assertEquals(OLD_NAME, account.name)
    account.refuses = false
    app.tapOn("Save")
    app.lookFor("the new name") { app.shows(NEW_NAME) }

    app.tapOn("Series settings")
    app.tapOn("Delete the series")
    app.lookFor("the question") { app.showsPart("The books stay as separate stories.") }
    app.savePicture("window-series-delete")
    app.tapOn("Keep it")
    app.lookFor("the page") { !app.showsPart("The books stay as separate stories.") }
    assertEquals(NEW_NAME, account.name)
    app.tapOn("Series settings")
    app.tapOn("Delete the series")
    app.tapOn("Delete")
    app.lookFor("the end of the series") { account.name == null && !app.shows(NEW_NAME) }
    assertTrue(!app.shows("New series"), "Deleting a series leaves its page")
    app.close()
}
