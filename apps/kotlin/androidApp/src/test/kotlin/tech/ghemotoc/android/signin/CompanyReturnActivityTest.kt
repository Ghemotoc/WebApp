/* The way back into the app after Google's or Apple's page (APPS-SOCIAL-1). */
package tech.ghemotoc.android.signin

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import tech.ghemotoc.android.MainActivity
import tech.ghemotoc.core.GhemotocBrand
import tech.ghemotoc.data.CHECKED_RETURN_ADDRESS
import tech.ghemotoc.data.COMPANY_RETURN_ADDRESS
import tech.ghemotoc.data.COMPANY_RETURN_SCHEME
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

    /** Opens the return activity with [address], as the browser does. */
    private fun comeBackWith(address: String) {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(address))
        val activity = Robolectric.buildActivity(CompanyReturnActivity::class.java, intent).create().get()
        assertEquals(MainActivity::class.java.name, shadowOf(activity).nextStartedActivity.component?.className)
    }

    @Test
    fun theWebsitesCheckedAddressIsHandedOverToo() {
        val checked = "$CHECKED_RETURN_ADDRESS?code=abc"
        comeBackWith(checked)
        assertEquals(checked, CompanyReturns.take())
    }

    @Test
    fun comingBackFromTheAgeCheckHandsNothingOver() {
        comeBackWith("$COMPANY_RETURN_SCHEME://age-check")
        comeBackWith("${GhemotocBrand.siteUrl}/age-check/app-return?cancelled=1")
        assertNull(CompanyReturns.take())
    }

    @Test
    fun theAppOpensForTheWebsiteOnlyOnceAndroidChecksTheAddress() {
        val application = RuntimeEnvironment.getApplication()
        val alias = ComponentName(application, "${CompanyReturnActivity::class.java.packageName}.CheckedReturn")
        val info = application.packageManager.getActivityInfo(alias, PackageManager.MATCH_DISABLED_COMPONENTS)
        assertEquals(GhemotocBrand.isAndroidReturnChecked, info.enabled)
        assertEquals(CompanyReturnActivity::class.java.name, info.targetActivity)
    }

    @Test
    fun onceItIsOnOnlyTheTwoReturnAddressesOpenTheApp() {
        val application = RuntimeEnvironment.getApplication()
        val phone = application.packageManager
        val alias = ComponentName(application, "${CompanyReturnActivity::class.java.packageName}.CheckedReturn")
        phone.setComponentEnabledSetting(
            alias,
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP,
        )
        val opened = listOf("/sign-in/app-return?code=abc", "/age-check/app-return", "/sign-in", "/s/a-story").map {
            val link = Intent(Intent.ACTION_VIEW, Uri.parse(GhemotocBrand.siteUrl + it))
            phone.resolveActivity(link.addCategory(Intent.CATEGORY_BROWSABLE), 0)?.activityInfo?.name == alias.className
        }
        assertEquals(listOf(true, true, false, false), opened)
    }
}
