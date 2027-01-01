/**
 * Reads an OpenDocument text (.odt), which LibreOffice and Google Docs write (story S1-E3-32).
 *
 * The text is read tag by tag. Pictures, comments, deleted words, hidden words, contents lists and
 * the author's name stay out; headers and footers are in another part, which is never read as text.
 * Who calls it: manuscriptWorker.ts. What it calls: zipParts.ts, openDocumentStyles.ts, xmlPieces.ts
 * and flatText.ts.
 */
import { FlatText, plainParagraph, type FlatParagraph, type WordsLook } from './flatText';
import { ManuscriptProblem, nothingLeftOut, type LeftOut } from './manuscriptFile';
import { OpenDocumentStyles, type StyleLook } from './openDocumentStyles';
import { attributeOf, xmlPieces, type XmlPiece } from './xmlPieces';
import type { ZipParts } from './zipParts';

/** Parts of the text that are left out with everything in them. */
const LEFT_OUT = new Set([
  'office:annotation',
  'office:forms',
  'office:event-listeners',
  'text:tracked-changes',
  'text:note-citation',
  'text:table-of-content',
  'text:illustration-index',
  'text:table-index',
  'text:object-index',
  'text:user-index',
  'text:alphabetical-index',
  'text:bibliography',
  'text:variable-decls',
  'text:sequence-decls',
  'text:user-field-decls',
  'draw:object',
  'draw:object-ole',
  'svg:title',
  'svg:desc',
  'math:math',
]);

/** A tag that is open, with what it changes for the words inside. */
interface OpenTag {
  name: string;
  look: WordsLook;
  /** True when its words stay out. */
  isLeftOut: boolean;
  paragraph: FlatParagraph | null;
}

/** An open list. */
interface OpenList {
  styleName: string;
  /** True until the first paragraph of an item was read. */
  startsItem: boolean;
}

/** Whether a tag hides what it holds, by itself. */
function hidesItself(name: string, attributes: string): boolean {
  if (LEFT_OUT.has(name)) return true;
  if (name === 'text:section') {
    const display = attributeOf(attributes, 'text:display');
    // A section can hide on a condition; the file says if it is hidden now.
    const isHiddenNow = attributeOf(attributes, 'text:is-hidden') === 'true';
    return display === 'none' || (display === 'condition' && isHiddenNow);
  }
  if (name === 'text:hidden-text') {
    return attributeOf(attributes, 'text:is-hidden') !== 'false';
  }
  return false;
}

/** The look of some words, changed by a style. */
function withStyle(look: WordsLook, style: StyleLook): WordsLook {
  return {
    ...look,
    isBold: style.isBold ?? look.isBold,
    isItalic: style.isItalic ?? look.isItalic,
  };
}

/** Reads the text part. */
class OpenDocumentReader {
  readonly text = new FlatText();
  readonly leftOut: LeftOut = { ...nothingLeftOut };
  private readonly openTags: OpenTag[] = [];
  private readonly lists: OpenList[] = [];
  /** The words of the note that is being read, or null outside a note. */
  private note: string | null = null;
  /** Paragraphs that a sign inside them hides as a whole. */
  private readonly hiddenParagraphs = new Set<FlatParagraph>();
  /** True once the text itself has started. */
  private isInText = false;

  constructor(private readonly styles: OpenDocumentStyles) {}

  /** Reads one tag or some words. */
  read(piece: XmlPiece) {
    if (piece.kind === 'words') this.addWords(piece.words);
    else if (piece.kind === 'end') this.end(piece.name);
    else {
      this.start(piece.name, piece.attributes);
      if (piece.isEmpty) this.end(piece.name);
    }
  }

  /** The innermost open tag. */
  private get around(): OpenTag {
    return (
      this.openTags.at(-1) ?? {
        name: '',
        look: { isBold: false, isItalic: false, link: '' },
        isLeftOut: false,
        paragraph: null,
      }
    );
  }

  /** Adds words where they belong: to the open note or the open paragraph. */
  private addWords(html: string) {
    const { isLeftOut, paragraph, look } = this.around;
    if (isLeftOut || html === '') return;
    if (this.note !== null) this.note += html;
    else if (paragraph !== null) this.text.addWords(paragraph, html, look);
  }

  /** Opens a tag. */
  private start(name: string, attributes: string) {
    if (name === 'office:text') this.isInText = true;
    this.countLeftOut(name);
    const around = this.around;
    const tag: OpenTag = { ...around, name };
    // Nothing counts before the text itself: what stands there are styles.
    tag.isLeftOut =
      name !== 'office:text' &&
      (around.isLeftOut || !this.isInText || hidesItself(name, attributes));
    this.openTags.push(tag);
    if (!tag.isLeftOut) this.startShown(tag, attributes);
  }

  /** Opens a tag whose words count. */
  private startShown(tag: OpenTag, attributes: string) {
    const { name } = tag;
    if (name === 'text:p' || name === 'text:h') this.startParagraph(tag, attributes);
    else if (name === 'text:span') this.startSpan(tag, attributes);
    else if (name === 'text:a') {
      tag.look = { ...tag.look, link: attributeOf(attributes, 'xlink:href') };
    } else if (name === 'text:note') this.note = '';
    else if (name.startsWith('text:list')) this.startList(name, attributes);
    else this.readSign(name, attributes);
  }

  /** Counts pictures, comments and deleted words, wherever they are. */
  private countLeftOut(name: string) {
    if (name === 'draw:image') this.leftOut.pictures += 1;
    else if (name === 'office:annotation') this.leftOut.comments += 1;
    else if (name === 'text:deletion') this.leftOut.hasDeletedText = true;
  }

  /** Words with a style of their own. */
  private startSpan(tag: OpenTag, attributes: string) {
    const style = this.styles.styleOf('text', attributeOf(attributes, 'text:style-name'));
    tag.look = withStyle(tag.look, style);
    tag.isLeftOut ||= style.isHidden === true;
  }

  /** A paragraph or a heading. Inside a note only its words count. */
  private startParagraph(tag: OpenTag, attributes: string) {
    const style = this.styles.styleOf('paragraph', attributeOf(attributes, 'text:style-name'));
    tag.isLeftOut ||= style.isHidden === true;
    if (tag.isLeftOut) return;
    if (this.note !== null) {
      if (this.note !== '') this.note += ' ';
      return;
    }
    const isHeading = tag.name === 'text:h';
    const level = Number(attributeOf(attributes, 'text:outline-level')) || 1;
    tag.look = withStyle({ isBold: false, isItalic: false, link: '' }, style);
    tag.paragraph = this.text.startParagraph({
      ...plainParagraph,
      headingLevel: isHeading ? level : 0,
      isQuote: style.isQuote,
      isSceneBreak: style.isDrawnLine,
      borders: style.borders,
      list: isHeading ? null : this.placeInList(),
    });
  }

  /** Where the next paragraph stands in the open lists. */
  private placeInList() {
    const list = this.lists.at(-1);
    if (list === undefined) return null;
    const level = this.lists.length;
    const place = {
      level,
      isNumbered: this.styles.isNumbered(list.styleName, level),
      startsItem: list.startsItem,
    };
    list.startsItem = false;
    return place;
  }

  /** A list or one of its items. */
  private startList(name: string, attributes: string) {
    const list = this.lists.at(-1);
    if (name === 'text:list') {
      // A list inside a list may leave its style out; then it keeps the one around it.
      const styleName = attributeOf(attributes, 'text:style-name') || (list?.styleName ?? '');
      this.lists.push({ styleName, startsItem: true });
    } else if (name === 'text:list-item') {
      if (list !== undefined) list.startsItem = true;
    }
  }

  /** The tags that stand for a sign. */
  private readSign(name: string, attributes: string) {
    if (name === 'text:s') {
      // At most a line of spaces, whatever number the file gives.
      const count = Math.min(Number(attributeOf(attributes, 'text:c')) || 1, 100);
      this.addWords(' '.repeat(count));
    } else if (name === 'text:hidden-paragraph') {
      const { paragraph } = this.around;
      const isHidden = attributeOf(attributes, 'text:is-hidden') === 'true';
      if (isHidden && paragraph !== null) this.hiddenParagraphs.add(paragraph);
    } else if (name === 'text:tab') this.addWords('\t');
    else if (name === 'text:line-break') this.addWords(this.note === null ? '<br>' : ' ');
    // The reading of Japanese or Chinese signs stands over them; in a line it goes in brackets.
    else if (name === 'text:ruby-text') this.addWords(' (');
  }

  /** Empties a hidden paragraph. The sign can stand after the words, so they go only now. */
  private endParagraph({ paragraph }: OpenTag) {
    if (paragraph !== null && this.hiddenParagraphs.has(paragraph)) paragraph.pieces = [];
  }

  /** Ends a note and puts it into its paragraph. */
  private endNote() {
    const { paragraph } = this.around;
    if (paragraph !== null && this.note !== null) this.text.addNote(paragraph, this.note);
    this.note = null;
  }

  /** Closes a tag. */
  private end(name: string) {
    const tag = this.openTags.pop();
    // Tags that don't fit into each other mean that the file is damaged.
    if (tag?.name !== name) throw new ManuscriptProblem('broken');
    if (tag.isLeftOut) return;
    if (name === 'text:list') this.lists.pop();
    else if (name === 'text:p' || name === 'text:h') this.endParagraph(tag);
    else if (name === 'text:ruby-text') this.addWords(')');
    else if (name === 'text:note') this.endNote();
  }
}

/**
 * Reads the file.
 *
 * @param zip - the opened file
 * @returns its text as HTML, and what was left out
 * @throws ManuscriptProblem 'password' for a locked file, 'broken' or 'tooLong'
 */
export async function readOpenDocument(zip: ZipParts): Promise<{ html: string; leftOut: LeftOut }> {
  // Step 1: a file with a password says so in its list of parts.
  const list = zip.has('META-INF/manifest.xml') ? await zip.textOf('META-INF/manifest.xml') : '';
  if (list.includes('encryption-data')) throw new ManuscriptProblem('password');
  // Step 2: the styles, those with a name first.
  const styles = new OpenDocumentStyles();
  if (zip.has('styles.xml')) styles.read(await zip.textOf('styles.xml'));
  const content = await zip.textOf('content.xml');
  styles.read(content);
  // Step 3: the text.
  const reader = new OpenDocumentReader(styles);
  for (const piece of xmlPieces(content)) reader.read(piece);
  return { html: reader.text.toHtml(), leftOut: reader.leftOut };
}
