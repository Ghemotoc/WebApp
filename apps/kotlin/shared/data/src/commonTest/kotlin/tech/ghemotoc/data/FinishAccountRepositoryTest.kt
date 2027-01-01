/* The date of birth and the new terms an account still owes (S1-E16-37). */
package tech.ghemotoc.data

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonPrimitive
import tech.ghemotoc.core.rules.CalendarDay

class FinishAccountRepositoryTest {
    private val birthday = CalendarDay(1990, 3, 7)

    @Test
    fun whatIsMissingIsReadAndTheAddressStaysOutOfLogs() = runTest {
        val answer = """{"needs_birth_date":true,"needs_email":false,"email":"lia@example.com","added_later":1}"""
        val gaps = assertIs<DataResult.Success<AccountGaps>>(FinishAccountRepository(FakeDatabaseCalls(answer)).read()).value
        assertTrue(gaps.isOpen)
        assertFalse("lia" in gaps.toString())
        assertFalse(AccountGaps().isOpen)
    }

    @Test
    fun theDateIsSentAsADay() = runTest {
        val calls = FakeDatabaseCalls("\"active\"")
        assertNull(FinishAccountRepository(calls).saveBirthDate(birthday))
        assertEquals(listOf("1990-03-07"), calls.sentArgs.single()?.values?.map { it.jsonPrimitive.content })
    }

    @Test
    fun withoutAnAnswerTheDateIsNotSaved() = runTest {
        val repository = FinishAccountRepository(FakeDatabaseCalls(problem = DataProblem.Offline))
        assertEquals(BirthDateRefusal.Failed, repository.saveBirthDate(birthday))
    }

    @Test
    fun aYesNamesTheDocumentsAndTheLanguage() = runTest {
        val calls = FakeDatabaseCalls("2")
        LegalUpdateRepository(calls).accept(listOf(LegalUpdate("terms"), LegalUpdate("privacy")), "ro")
        val sent = calls.sentArgs.single().toString()
        assertTrue("""["terms","privacy"]""" in sent)
        assertTrue("\"ro\"" in sent)
    }
}
