package org.novrin.clankeep

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class MishapsTest {
    @Test fun onlyADocumentWithNothingInItIsEmpty() {
        assertTrue(Mishaps.isEmpty(0, "".byteInputStream()))
        assertTrue(Mishaps.isEmpty(null, "".byteInputStream()))
        assertFalse(Mishaps.isEmpty(0, "{}".byteInputStream()))
        assertFalse(Mishaps.isEmpty(null, "{}".byteInputStream()))
        assertFalse(Mishaps.isEmpty(2, "".byteInputStream()))
        assertFalse(Mishaps.isEmpty(0, null))
    }
}
