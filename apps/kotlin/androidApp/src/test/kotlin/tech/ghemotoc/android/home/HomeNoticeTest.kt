/* Which step before writing Home shows (S1-E16-21; board X05). */
package tech.ghemotoc.android.home

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.runBlocking
import tech.ghemotoc.data.AccountGaps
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
    private val finished = DataResult.Success(AccountGaps())
    private val noConsent = DataResult.Success(ParentConsent("ok"))

    @Test
    fun `the age check comes before asking a parent`() {
        assertEquals(HomeNotice.AgeCheck, homeNoticeFrom(finished, checkDue, DataResult.Success(request)))
        assertEquals(HomeNotice.Parent(request), homeNoticeFrom(finished, noCheck, DataResult.Success(request)))
        assertNull(homeNoticeFrom(finished, noCheck, noConsent))
    }

    @Test
    fun `a missing date of birth comes before every other step`() {
        val noDate = DataResult.Success(AccountGaps(needsBirthDate = true))
        assertEquals(HomeNotice.FinishAccount, homeNoticeFrom(noDate, checkDue, DataResult.Success(request)))
    }

    @Test
    fun `a question that couldn't be answered shows no step`() {
        val offline = DataResult.Failure(DataProblem.Offline)
        assertNull(homeNoticeFrom(offline, offline, offline))
    }

    @Test
    fun `Home carries the step to its page`() {
        val repository = HomeRepository(memberDatabase()) { listOf(HomeNotice.AgeCheck) }
        val home = assertIs<DataResult.Success<HomeContent>>(runBlocking { repository.memberHome("en") }).value
        assertEquals(listOf(HomeNotice.AgeCheck), assertIs<HomeContent.Member>(home).notices)
    }
}
