/*
 * What the text of a downloaded book needs from the page; the e-reader decides the rest (S1-E16-32;
 * the same stylesheet as the website's src/lib/book-file/bookFileToEpub.ts, checked by BookEpubTest).
 * Who calls it: BookEpub.kt.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.bookfile

/** The stylesheet of every page: a poem's lines and indents, a play's names, a centred title. */
internal val bookStylesheet = """
body { margin: 0 5%; line-height: 1.5; }
h1 { margin: 2em 0 1.5em; text-align: center; line-height: 1.3; font-size: 1.4em; }
h2, h3 { margin: 1.5em 0 0.5em; line-height: 1.3; }
h2 { font-size: 1.2em; }
h3 { font-size: 1.05em; }
p { margin: 0; text-indent: 1.5em; }
h1 + p, h2 + p, h3 + p, hr + p, .plain p, .first { text-indent: 0; }
.plain p { margin: 0 0 1em; }
hr { margin: 2em auto; width: 30%; border: none; border-top: 1px solid currentColor; }
blockquote { margin: 1em 2em; }
ul, ol { margin: 1em 0; padding: 0 1.5em; }
.cover { margin: 0; padding: 0; text-align: center; }
.cover img { max-width: 100%; max-height: 100%; }
.title-page { text-align: center; margin-top: 25%; }
.title-page h1 { font-size: 2em; margin: 0 0 0.5em; }
.title-page .chapter { font-weight: bold; font-size: 1.2em; margin-top: 1.5em; }
.title-page .translator { font-style: italic; }
.title-page .made-by { margin-top: 4em; font-weight: bold; }
.publisher { margin-top: 25%; font-size: 0.9em; }
.last { text-align: center; margin-top: 35%; }
.centred { text-align: center; }
.stanza { margin: 0 0 1.2em; page-break-inside: avoid; break-inside: avoid; }
.stanza p { text-indent: -1.4em; margin: 0 0 0 1.4em; }
.stanza .in-1 { margin-inline-start: 2.9em; }
.stanza .in-2 { margin-inline-start: 4.4em; }
.stanza .in-3 { margin-inline-start: 5.9em; }
.stanza .in-4 { margin-inline-start: 7.4em; }
.stanza.centred p { text-indent: 0; margin: 0; }
[dir="rtl"] .stanza p { margin: 0; margin-inline-start: 1.4em; }
.speech, .direction { text-indent: 0; margin: 0 0 0.6em; }
.speech .name { font-weight: bold; text-transform: uppercase; }
.direction { font-style: italic; margin-inline-start: 1.5em; }
.direction.centred { margin-inline-start: 0; }
.cast { margin: 0 0 2em; }
.cast p { text-indent: 0; }
.notes { margin-top: 2em; font-size: 0.9em; }
.notes p { text-indent: 0; margin: 0 0 0.5em; }
nav ol { list-style: none; padding: 0; }
nav li { margin: 0 0 0.4em; }
""".trimStart()
