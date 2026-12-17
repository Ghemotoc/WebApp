/*
 * Tests for the width rule in AppLayout.kt (APPS-1). They run on the JVM, the iPhone
 * simulator and Android from the same file, so every app gets the same answer.
 */
package tech.ghemotoc.core

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith

class AppLayoutTest {
    @Test
    fun aSmallPhoneLikeTheIphone11ProGetsThePhoneLayout() {
        assertEquals(AppLayout.Phone, layoutForWidth(375))
    }

    @Test
    fun aFoldedDuoGetsThePhoneLayout() {
        assertEquals(AppLayout.Phone, layoutForWidth(466))
    }

    @Test
    fun anOpenedDuoGetsTheTabletLayout() {
        assertEquals(AppLayout.Tablet, layoutForWidth(669))
    }

    @Test
    fun anIpadOnItsSideGetsTheTabletLayout() {
        assertEquals(AppLayout.Tablet, layoutForWidth(1180))
    }

    @Test
    fun theBreakpointItselfIsAlreadyTablet() {
        assertEquals(AppLayout.Phone, layoutForWidth(TABLET_MIN_WIDTH_POINTS - 1))
        assertEquals(AppLayout.Tablet, layoutForWidth(TABLET_MIN_WIDTH_POINTS))
    }

    @Test
    fun aNegativeWidthIsABugAndIsRefused() {
        assertFailsWith<IllegalArgumentException> { layoutForWidth(-1) }
    }
}
