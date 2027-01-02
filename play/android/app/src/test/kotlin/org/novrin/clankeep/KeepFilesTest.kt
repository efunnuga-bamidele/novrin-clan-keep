package org.novrin.clankeep

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.IOException

class KeepFilesTest {
    @get:Rule val dir = TemporaryFolder()
    private val files by lazy { KeepFiles(File(dir.root, "keep")) }
    private fun names() = File(dir.root, "keep").list()!!.toList()

    @Test fun aFileComesBackAndLeavesNothingBesideIt() {
        assertEquals(emptyList<String>(), files.list())
        files.write("village.json", "one")
        files.write("village.json", "Ä 村 🏰")
        assertEquals("Ä 村 🏰", files.read("village.json"))
        assertEquals(listOf("village.json"), names())
        assertNull(files.read("other.json"))
    }

    @Test fun theOldFileStaysWhenTheNewOneIsTooLarge() {
        files.write("village.json", "old")
        assertThrows(IOException::class.java) { files.write("village.json", "x".repeat(KeepFiles.LIMIT + 1)) }
        assertEquals("old", files.read("village.json"))
        assertEquals(listOf("village.json"), names())
    }

    @Test fun anImportMayHave4MB() {
        val most = "x".repeat(KeepFiles.IMPORT_LIMIT)
        assertEquals(most, KeepFiles.text(most.byteInputStream(), KeepFiles.IMPORT_LIMIT))
        val e = assertThrows(IOException::class.java) { KeepFiles.text("${most}x".byteInputStream(), KeepFiles.IMPORT_LIMIT) }
        assertEquals("More than 4 MB", e.message)
    }

    @Test fun onlyPlainNames() {
        for (bad in listOf("", ".", "..", "../x", "a/b", "a\\b", ".new-x", "c:x", "NUL", "com1.json", "x.", "x ", "a\nb", "ä", "x".repeat(101))) {
            assertThrows(bad, IllegalArgumentException::class.java) { files.write(bad, "x") }
        }
    }

    @Test fun onlyFilesOfTestsCanBeRemoved() {
        for (name in listOf("village.json", "test-1-village.json", "contest-1.json")) files.write(name, "x")
        files.remove("test-1-village.json")
        files.remove("test-not-there.json")
        for (bad in listOf("village.json", "contest-1.json", "Test-1.json", "test-/../village.json", "test-\\x", "../test-x", ".new-test-x")) {
            assertThrows(bad, IllegalArgumentException::class.java) { files.remove(bad) }
        }
        assertEquals(listOf("contest-1.json", "village.json"), files.list())
    }

    @Test fun aBrokenFileIsKeptAside() {
        files.write("village.json", "old")
        File(dir.root, "keep/village.json").writeBytes(byteArrayOf(-1, -2, 0))
        assertThrows(IOException::class.java) { files.read("village.json") }
        val kept = files.setAside("village.json")!!
        assertTrue(kept, Regex("village-aside-\\d{17}\\.json").matches(kept))
        assertEquals(listOf(kept), files.list())
        assertNull(files.setAside("village.json"))
    }
}
