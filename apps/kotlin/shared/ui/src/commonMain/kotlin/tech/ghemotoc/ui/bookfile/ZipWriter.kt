/*
 * Writes a ZIP file, which is what an EPUB is (S1-E16-32; the website uses JSZip).
 * Who calls it: EpubPackage.kt.
 * What it calls next: okio, for the bytes and the compression.
 *
 * Kotlin has no ZIP writer that runs on both Android and iPhone, so this holds the small part an
 * EPUB needs: every file whole in memory one at a time, names in plain letters, no folders and no
 * file over 4 GB (APPNOTE.TXT 6.3, sections 4.3.7, 4.3.12 and 4.3.16).
 */
package tech.ghemotoc.ui.bookfile

import okio.Buffer
import okio.BufferedSink
import okio.ByteString
import okio.Deflater
import okio.DeflaterSink
import okio.buffer
import okio.use

/** Where each kind of record starts. */
private const val FILE_RECORD = 0x04034b50
private const val DIRECTORY_RECORD = 0x02014b50
private const val END_RECORD = 0x06054b50

/** ZIP version 2.0, the first with compression. */
private const val VERSION = 20

/** The two ways a file can stand in the ZIP. */
private const val STORED = 0
private const val DEFLATED = 8

/** The usual balance of size and speed (zlib's own default). */
private const val DEFAULT_LEVEL = -1

/** ZIP holds the bare compressed bytes, without zlib's own frame. Android's Deflater takes no named arguments. */
private const val NO_WRAPPER = true

/** One file already written, for the list at the end. */
private class ZipEntry(val name: ByteString, val method: Int, val checksum: Int, val packed: Int, val size: Int, val start: Int)

/**
 * Writes files into a ZIP one after another.
 *
 * @param sink where the ZIP goes; the caller closes it.
 * @param date the one date every file inside gets.
 */
internal class ZipWriter(private val sink: BufferedSink, private val date: ZipDate) {
    private val entries = mutableListOf<ZipEntry>()
    private var written = 0

    /** Adds a file. [isCompressed] is false for EPUB's "mimetype", which must be readable as it is. */
    fun add(name: String, content: ByteString, isCompressed: Boolean = true) {
        // Step 1: the content, compressed on its own first, because its size stands before it.
        val packed = Buffer()
        if (isCompressed) {
            DeflaterSink(packed, Deflater(DEFAULT_LEVEL, NO_WRAPPER)).buffer().use { it.write(content) }
        } else {
            packed.write(content)
        }
        val entry = ZipEntry(
            name = Buffer().writeUtf8(name).readByteString(),
            method = if (isCompressed) DEFLATED else STORED,
            checksum = crc32(content),
            packed = packed.size.toInt(),
            size = content.size,
            start = written,
        )
        // Step 2: the record in front of it, then the content.
        val record = Buffer().writeIntLe(FILE_RECORD).writeShortLe(VERSION)
        record.writeDetails(entry).writeShortLe(0).write(entry.name)
        written += (record.size + packed.size).toInt()
        sink.writeAll(record)
        sink.writeAll(packed)
        entries.add(entry)
    }

    /** Writes the list of files, which ends the ZIP. */
    fun finish() {
        val directory = Buffer()
        for (entry in entries) {
            directory.writeIntLe(DIRECTORY_RECORD).writeShortLe(VERSION).writeShortLe(VERSION)
            // No extra field, no comment, the first disk and no special attributes.
            directory.writeDetails(entry).writeShortLe(0).writeShortLe(0).writeShortLe(0).writeShortLe(0).writeIntLe(0)
            directory.writeIntLe(entry.start).write(entry.name)
        }
        val directorySize = directory.size.toInt()
        sink.writeAll(directory)
        sink.writeIntLe(END_RECORD).writeShortLe(0).writeShortLe(0)
        sink.writeShortLe(entries.size).writeShortLe(entries.size)
        sink.writeIntLe(directorySize).writeIntLe(written).writeShortLe(0)
    }

    /** The details both records share, from the flags to the length of the name. */
    private fun Buffer.writeDetails(entry: ZipEntry): Buffer {
        writeShortLe(0).writeShortLe(entry.method).writeShortLe(date.time).writeShortLe(date.day)
        return writeIntLe(entry.checksum).writeIntLe(entry.packed).writeIntLe(entry.size).writeShortLe(entry.name.size)
    }
}

/** A date the way ZIP writes it: two whole numbers, exact to two seconds. */
internal class ZipDate(val day: Int, val time: Int) {
    companion object {
        /** Reads "2026-12-20T08:15:30Z". ZIP's calendar starts in 1980, long before any text here. */
        fun from(isoSeconds: String): ZipDate {
            val (year, month, day) = isoSeconds.substringBefore('T').split('-').map(String::toInt)
            val (hour, minute, second) = isoSeconds.substringAfter('T').removeSuffix("Z").split(':').map(String::toInt)
            return ZipDate(((year - 1980) shl 9) or (month shl 5) or day, (hour shl 11) or (minute shl 5) or (second / 2))
        }
    }
}

/** CRC-32's table (ISO 3309, the polynomial ZIP uses). */
private val crcTable = IntArray(256) { index ->
    (0 until 8).fold(index) { value, _ -> if (value and 1 != 0) (value ushr 1) xor 0xEDB88320.toInt() else value ushr 1 }
}

/** The checksum a reader compares, to know the file arrived whole. */
internal fun crc32(content: ByteString): Int {
    var checksum = -1
    for (index in 0 until content.size) {
        checksum = crcTable[(checksum xor content[index].toInt()) and 0xFF] xor (checksum ushr 8)
    }
    return checksum.inv()
}
