/*
 * The way back into the app after Google's or Apple's sign-in page (APPS-SOCIAL-1) and after the
 * age check (S1-E16-21).
 * Who calls it: the browser, with the return address (AndroidManifest.xml), directly or through the
 * checked address on our website (S1-E16-12).
 * What it calls next: CompanyReturns, which keeps the address, and MainActivity, where Log in
 * reads it as soon as it is on screen again. After the age check the address itself is dropped:
 * coming back only makes AgeCheckScreen ask the database how the check went.
 *
 * It shows nothing. It is separate from MainActivity so that tapping the app's icon while the
 * browser tab is open, for example after reading a code in another app, goes back to that tab.
 */
package tech.ghemotoc.android.signin

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import tech.ghemotoc.android.MainActivity
import tech.ghemotoc.ui.platform.CompanyReturns
import tech.ghemotoc.ui.platform.isAgeCheckReturn

/** Hands the return address over and closes the browser tab. */
class CompanyReturnActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val address = intent.dataString
        if (address == null || !isAgeCheckReturn(address)) CompanyReturns.keep(address)
        // Clear top closes the browser tab above MainActivity; single top keeps that same
        // MainActivity, with Log in still open, and doesn't start a second one.
        val home = Intent(this, MainActivity::class.java)
        startActivity(home.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP))
        finish()
    }
}
