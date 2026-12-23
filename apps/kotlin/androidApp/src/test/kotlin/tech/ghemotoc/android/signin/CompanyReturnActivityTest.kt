/* The way back into the app after Google's or Apple's page (APPS-SOCIAL-1). */
package tech.ghemotoc.android.signin

import android.content.Intent
import android.net.Uri
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.android.MainActivity
import tech.ghemotoc.data.COMPANY_RETURN_ADDRESS
import tech.ghemotoc.ui.platform.CompanyReturns
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], application = android.app.Application::class)
class CompanyReturnActivityTest {
    private val address = "$COMPANY_RETURN_ADDRESS?code=abc"
    private val fromBrowser = Intent(Intent.ACTION_VIEW, Uri.parse(address)).addCategory(Intent.CATEGORY_BROWSABLE)

    @Test
    fun theAddressSupabaseSendsPeopleToOpensThisActivity() {
        val phone = RuntimeEnvironment.getApplication().packageManager
        val answer = phone.resolveActivity(fromBrowser, 0)
        assertEquals(CompanyReturnActivity::class.java.name, answer?.activityInfo?.name)
    }

    @Test
    fun theAddressIsHandedOverOnceAndTheAppComesBack() {
        val activity = Robolectric.buildActivity(CompanyReturnActivity::class.java, fromBrowser).create().get()
        assertTrue(activity.isFinishing)
        assertEquals(MainActivity::class.java.name, shadowOf(activity).nextStartedActivity.component?.className)
        assertEquals(address, CompanyReturns.take())
        assertNull(CompanyReturns.take())
    }
}
