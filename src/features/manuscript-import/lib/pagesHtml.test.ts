/**
 * Tests for turning web pages and the pages of a book into one text (story S1-E3-32).
 */
import { describe, expect, it } from 'vitest';

import { pagesHtml } from './pagesHtml';

/** Reads one web page. */
const pageOf = (body: string, head = '') =>
  pagesHtml(
    [{ name: '', html: `<html><head>${head}</head><body>${body}</body></html>`, isAside: false }],
    [],
  );

/** Reads the pages of a book. */
const bookOf = (...pages: string[]) =>
  pagesHtml(
    pages.map((html, index) => ({ name: `p${index + 1}.xhtml`, html, isAside: false })),
    [],
  ).html;

const mark = (number: number) =>
  `<sup><a href="#footnote-${number}" id="footnote-ref-${number}">${number}</a></sup>`;

describe('a web page', () => {
  it('becomes one row of blocks, however deep its boxes are', () => {
    const body =
      '<div><div><h1>Rain</h1><section><p>One</p>loose <b>words</b></section></div></div>';
    expect(pageOf(body).html).toBe('<h1>Rain</h1><p>One</p><p>loose <b>words</b></p>');
  });

  it('starts a new paragraph after two line breaks, and keeps one', () => {
    expect(pageOf('One<br>two<br><br>Three').html).toBe('<p>One<br>two</p><p>Three</p>');
  });

  it('leaves out scripts, menus, hidden words, comments and pictures', () => {
    const head = '<style>.h { display: none }</style><script>run()</script>';
    const body =
      '<nav>menu</nav><p>Kept<span class="h">hidden</span><del>deleted</del><img src="https://example.com/a.png"></p>' +
      '<p hidden>hidden</p><iframe src="https://example.com"></iframe>' +
      '<p>Too<span class="MsoCommentReference">[A1]</span></p><div style="mso-element:comment">a remark</div>';
    expect(pageOf(body, head)).toEqual({
      html: '<p>Kept</p><p>Too</p>',
      leftOut: { pictures: 1, comments: 1, hasDeletedText: true },
    });
  });

  it('keeps web links and drops the others', () => {
    const body =
      '<p><a href="https://example.com/">web</a> <a href="javascript:alert(1)">run</a> <a href="#top">top</a></p>';
    expect(pageOf(body).html).toBe('<p><a href="https://example.com/">web</a> run top</p>');
  });

  it('puts the footnotes of Word and LibreOffice where they belong', () => {
    const body =
      '<p>Words<a href="#_ftn1" name="_ftnref1">[1]</a>.</p><hr>' +
      '<div><div id="ftn1"><p><a href="#_ftnref1" name="_ftn1">[1]</a> A note.</p></div></div>';
    expect(pageOf(body).html).toBe(
      `<p>Words${mark(1)}.</p><ol><li id="footnote-1">A note.</li></ol>`,
    );
  });

  it('leaves out the remarks of Google Docs and counts them', () => {
    const text =
      '<p>Words<sup><a href="#cmnt1" id="cmnt_ref1">[a]</a></sup> and a note<sup><a href="#ftnt1" id="ftnt_ref1">[1]</a></sup>.</p>';
    const remark = '<p><a href="#cmnt_ref1" id="cmnt1">[a]</a><span>Too slow here?</span></p>';
    const note = '<hr><div><p><a href="#ftnt_ref1" id="ftnt1">[1]</a> A note.</p></div>';
    const expected = {
      html: `<p>Words and a note${mark(1)}.</p><ol><li id="footnote-1">A note.</li></ol>`,
      leftOut: { pictures: 0, comments: 1, hasDeletedText: false },
    };
    expect(pageOf(`${text}${note}<div>${remark}</div>`)).toEqual(expected);
    // One box around everything is the text, not the remark.
    expect(pageOf(`<div>${text}${remark}${note}</div>`)).toEqual(expected);
  });

  it("leaves out the remarks of Word's filtered web page", () => {
    const body =
      '<p>Words<span class="MsoCommentReference"><a class="msocomanchor" href="#_msocom_1">[A1]</a></span>.</p>' +
      '<div><div id="_com_1" class="msocomtxt"><p class="MsoCommentText">Too slow here?</p></div></div>';
    expect(pageOf(body)).toEqual({
      html: '<p>Words.</p>',
      leftOut: { pictures: 0, comments: 1, hasDeletedText: false },
    });
  });

  it('stays quick when thousands of marks lead to one very long note', () => {
    const marks = '<a class="n" href="#n" role="doc-noteref">1</a> '.repeat(4_000);
    const { html } = pageOf(`<p>${marks}</p><aside id="n">${'word '.repeat(60_000)}</aside>`);
    // Without a limit this page became more than a billion letters.
    expect(html.length).toBeLessThan(8_000_000);
    expect(html.match(/id="footnote-ref-/g)?.length).toBeGreaterThan(1);
  });

  it('keeps a list inside a list', () => {
    const body = '<ul><li>one</li></ul><ul><ul><li>inner</li></ul></ul><ul><li>two</li></ul>';
    expect(pageOf(body).html).toBe('<ul><li>one<ul><li>inner</li></ul></li><li>two</li></ul>');
  });
});

describe('a book', () => {
  it('starts a chapter at the heading most of its pages start with', () => {
    expect(bookOf('<h1>The Book</h1>', '<h2>One</h2><h3>Morning</h3>', '<h2>Two</h2>')).toBe(
      '<h1>The Book</h1><h1>One</h1><h3>Morning</h3><h1>Two</h1>',
    );
  });

  it('without headings starts a chapter at a bold line on top of a page', () => {
    expect(bookOf('<p><b>One</b></p><p>Words</p>', '<p>Words</p>')).toBe(
      '<h1><b>One</b></h1><p>Words</p><p>Words</p>',
    );
  });

  it('leaves out its cover and the page that lists the chapters', () => {
    const contents =
      '<p>Contents</p><p><a href="p3.xhtml">Chapter One</a></p><p><a href="p3.xhtml#a">Chapter Two</a></p><p><a href="p3.xhtml#b">Chapter Three</a></p>';
    expect(
      bookOf('<section epub:type="cover"><p>Cover</p></section>', contents, '<p>Words</p>'),
    ).toBe('<p>Words</p>');
  });

  it('finds footnotes that stand in a page of their own', () => {
    const text = '<p>Words<a id="r1" href="p2.xhtml#n1">1</a>.</p>';
    const notes = '<ol><li id="n1">A note. <a href="p1.xhtml#r1">back</a></li></ol>';
    expect(bookOf(text, notes)).toBe(
      `<p>Words${mark(1)}.</p><ol><li id="footnote-1">A note.</li></ol>`,
    );
  });
});
