package org.novrin.clankeep

import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import java.nio.file.Files
import java.nio.file.StandardCopyOption.ATOMIC_MOVE
import java.nio.file.StandardOpenOption.READ
import java.time.Instant

/** The page's files: one folder, plain names, each written whole. The same rules as `play/desktop/src/files.js`. */
class KeepFiles(private val folder: File) {
    fun read(name: String): String? = at(name).takeIf { it.exists() }?.inputStream()?.use { text(it) }

    /** Writes beside the file, forces it to the disk and only then puts it in the place of the old one. */
    fun write(name: String, text: String) {
        val file = at(name)
        val bytes = bytes(text)
        if (!folder.isDirectory && !folder.mkdirs()) throw IOException("No folder for the files")
        val fresh = File(folder, ".new-$name")
        try {
            FileOutputStream(fresh).use { it.write(bytes); it.fd.sync() }
            Files.move(fresh.toPath(), file.toPath(), ATOMIC_MOVE)
        } catch (e: IOException) {
            fresh.delete()
            throw e
        }
        FileChannel.open(folder.toPath(), READ).use { it.force(true) }
    }

    fun list(): List<String> = folder.listFiles().orEmpty().filter { it.isFile && PLAIN.matches(it.name) }.map { it.name }.sorted()

    fun setAside(name: String): String? {
        val file = at(name)
        if (!file.exists()) return null
        val dot = name.lastIndexOf('.').takeIf { it > 0 } ?: name.length
        val time = Instant.now().toString().filter(Char::isDigit).take(17).padEnd(17, '0')
        val kept = "${name.take(dot).take(60)}-aside-$time${name.drop(dot).take(20)}"
        Files.move(file.toPath(), File(folder, kept).toPath(), ATOMIC_MOVE)
        return kept
    }

    /** Only what a test wrote. What the player has is never deleted. */
    fun remove(name: String) {
        val file = at(name)
        require(name.startsWith("test-")) { "Not a file of a test" }
        Files.deleteIfExists(file.toPath())
    }

    private fun at(name: String) = File(folder, plain(name))

    companion object {
        const val LIMIT = 20 * 1024 * 1024
        /** For a file from outside, which goes to the page in one piece. The largest true village is far below. */
        const val IMPORT_LIMIT = 4 * 1024 * 1024
        private val PLAIN = Regex("[A-Za-z0-9][A-Za-z0-9._ -]{0,99}")
        private val DEVICE = Regex("(con|prn|aux|nul|com\\d|lpt\\d)(\\..*)?", RegexOption.IGNORE_CASE)

        fun plain(name: String): String {
            require(PLAIN.matches(name) && name.last() != '.' && name.last() != ' ' && !DEVICE.matches(name)) { "Not a plain file name" }
            return name
        }

        fun bytes(text: String): ByteArray = text.toByteArray().also { if (it.size > LIMIT) throw IOException("More than 20 MB") }

        /** Bytes that are no text are an error, never a text with holes. */
        fun text(from: InputStream, limit: Int = LIMIT): String {
            val out = ByteArrayOutputStream()
            val part = ByteArray(65536)
            while (true) {
                val n = from.read(part)
                if (n < 0) break
                out.write(part, 0, n)
                if (out.size() > limit) throw IOException("More than ${limit / (1024 * 1024)} MB")
            }
            return Charsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(out.toByteArray())).toString()
        }
    }
}
