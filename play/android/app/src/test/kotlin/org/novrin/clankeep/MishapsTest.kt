package org.novrin.clankeep

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException

class MishapsTest {
    @Test fun aPageThatBreaksAgainAndAgainIsNotStartedAgain() {
        val breaks = Mishaps.Breaks()
        assertTrue(breaks.mayRestart(5_000))
        assertFalse(breaks.mayRestart(35_000))
        assertFalse(breaks.mayRestart(36_000))
        assertTrue(breaks.mayRestart(66_001))
    }

    @Test fun aLackOfMemoryIsAnAnswerToo() {
        assertEquals(true to "text", Mishaps.attempt { "text" })
        assertEquals(true to null, Mishaps.attempt { })
        assertEquals(false to "why", Mishaps.attempt { throw IOException("why") })
        assertEquals(false to Mishaps.NO_MEMORY, Mishaps.attempt { throw OutOfMemoryError() })
        val said = mutableListOf<String>()
        Mishaps.withMemory({ said += "sent" }) { said += it }
        Mishaps.withMemory({ throw OutOfMemoryError() }) { said += it }
        assertEquals(listOf("sent", Mishaps.NO_MEMORY), said)
    }

    @Test fun onlyADocumentWithNothingInItIsEmpty() {
        assertTrue(Mishaps.isEmpty(0, "".byteInputStream()))
        assertTrue(Mishaps.isEmpty(null, "".byteInputStream()))
        assertFalse(Mishaps.isEmpty(0, "{}".byteInputStream()))
        assertFalse(Mishaps.isEmpty(null, "{}".byteInputStream()))
        assertFalse(Mishaps.isEmpty(2, "".byteInputStream()))
        assertFalse(Mishaps.isEmpty(0, null))
    }
}
