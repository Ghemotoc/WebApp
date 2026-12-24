/* Which step before writing Home shows (S1-E16-21; board X05). */
package tech.ghemotoc.android.home

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.data.AgeCheck
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.ParentConsent
import tech.ghemotoc.ui.home.HomeContent
import tech.ghemotoc.ui.home.HomeNotice
import tech.ghemotoc.ui.home.HomeRepository
import tech.ghemotoc.ui.home.homeNoticeFrom

class HomeNoticeTest {
    private val checkDue = DataResult.Success(AgeCheck("ok", needsCheck = true))
    private val noCheck = DataResult.Success(AgeCheck("ok"))
    private val request = ParentConsent("ok", needsConsent = true)
    private val noConsent = DataResult.Success(ParentConsent("ok"))

    @Test
    fun `the age check comes before asking a parent`() {
        assertEquals(HomeNotice.AgeCheck, homeNoticeFrom(checkDue, DataResult.Success(request)))
        assertEquals(HomeNotice.Parent(request), homeNoticeFrom(noCheck, DataResult.Success(request)))
        assertNull(homeNoticeFrom(noCheck, noConsent))
    }

    @Test
    fun `a question that couldn't be answered shows no step`() {
        val offline = DataResult.Failure(DataProblem.Offline)
        assertNull(homeNoticeFrom(offline, offline))
    }

    @Test
    fun `Home carries the step to its page`() {
        val repository = HomeRepository(memberDatabase()) { HomeNotice.AgeCheck }
        val home = assertIs<DataResult.Success<HomeContent>>(runBlocking { repository.memberHome("en") }).value
        assertEquals(HomeNotice.AgeCheck, assertIs<HomeContent.Member>(home).notice)
    }
}
