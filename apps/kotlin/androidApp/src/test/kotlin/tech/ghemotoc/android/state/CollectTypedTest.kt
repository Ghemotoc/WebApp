/*
 * A field whose words a model keeps shows each typed letter at once (S1-E16-77).
 * Who calls it: the test run. What it calls next: collectTyped(), in a page of its own.
 */
package tech.ghemotoc.android.state

import android.app.Application
import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.runtime.Recomposer
import androidx.compose.runtime.State
import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.android.components.closeForGood
import tech.ghemotoc.ui.state.collectTyped

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = Application::class)
class CollectTypedTest {
    private val page = Robolectric.buildActivity(ComponentActivity::class.java).setup()
    private val words = MutableStateFlow("")

    // The page's own engine. Android's engine is one for the whole run, and it can still wait for a
    // drawing of an earlier test's page that will never come; then this page would never start to listen.
    private val engine = Recomposer(Dispatchers.Main.immediate)

    @AfterTest
    fun closePage() {
        engine.cancel()
        page.closeForGood()
    }

    @Test
    fun `a typed letter is there before the page draws again`() {
        lateinit var shown: State<String>
        page.get().setContent(engine) { shown = words.collectTyped() }
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(1, words.subscriptionCount.value, "The page listens to the words.")
        // Nothing waits in between: the next drawing must already see the new words.
        listOf("g", "gh", "ghe").forEach { typed ->
            words.value = typed
            assertEquals(typed, shown.value)
        }
    }
}
