package org.novrin.clankeep

import java.io.InputStream

/** What the shell decides when something went wrong, apart from Android so that it can be tested. */
internal object Mishaps {
    /** The page may start again by itself, but not again and again: not when it broke off less than 30 seconds before. */
    class Breaks {
        private var last: Long? = null
        fun mayRestart(now: Long): Boolean = (last?.let { now - it > 30_000 } ?: true).also { last = now }
    }

    const val NO_MEMORY = "There is not enough memory for it"

    /** What came of it: true with the value, or false with the reason. A lack of memory is a reason too, though it is no `Exception`. */
    fun attempt(what: () -> Any?): Pair<Boolean, Any?> =
        try { true to what().takeUnless { it is Unit } }
        catch (e: Exception) { false to (e.message ?: e.javaClass.simpleName) }
        catch (_: OutOfMemoryError) { false to NO_MEMORY }

    /** An answer that does not fit into the memory gives way to one that says so. */
    fun withMemory(send: () -> Unit, instead: (String) -> Unit) = try { send() } catch (_: OutOfMemoryError) { instead(NO_MEMORY) }

    /** Whether nothing is in a document. Both its size, as far as it is known, and its content must say so: a content that broke off looks empty too. */
    fun isEmpty(size: Long?, content: InputStream?) = (size ?: 0L) == 0L && content?.read() == -1
}
