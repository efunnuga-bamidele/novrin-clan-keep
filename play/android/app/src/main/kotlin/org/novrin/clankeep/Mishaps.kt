package org.novrin.clankeep

import java.io.InputStream

/** What the shell decides when something went wrong, apart from Android so that it can be tested. */
internal object Mishaps {
    /** Whether nothing is in a document. Both its size, as far as it is known, and its content must say so: a content that broke off looks empty too. */
    fun isEmpty(size: Long?, content: InputStream?) = (size ?: 0L) == 0L && content?.read() == -1
}
