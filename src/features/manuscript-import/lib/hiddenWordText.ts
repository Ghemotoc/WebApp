/**
 * Takes hidden text out of a Word file's main text and notes (story S1-E3-31; Sam's point 7).
 *
 * Word can hide words on the page while they stay in the file. Often they are notes or real names,
 * and the Word reader would bring them back into view. So they go before it reads the file.
 * Who calls it: readWordFile.ts. What it calls: nothing.
 */

/**
 * The tags that matter: a paragraph or a run of text starts or ends, or something says that it is
 * hidden. PrChange holds how the text looked before a tracked change, which no longer counts.
 */
const TEXT_TAGS =
  /<\/?w:(?:p|r|pPrChange|rPrChange)(?=[\s>/])[^>]*>|<w:(?:vanish|rStyle|pStyle)\b[^>]*>/g;

/** A paragraph or a run that is open while the text is read. */
interface OpenPart {
  kind: 'p' | 'r';
  start: number;
  /** Whether its style hides it. */
  isHiddenByStyle: boolean;
  /** What the run itself says; it wins over every style. */
  isHiddenByItself: boolean | null;
}

/** What a style says about hiding its text. */
interface HidingStyle {
  /** Null when the style says nothing, so the style it is based on decides. */
  isHidden: boolean | null;
  basedOn: string | undefined;
}

/** Whether a tag such as <w:vanish/> is switched on; w:val="0" or "false" switches it off. */
function isSwitchedOn(tag: string): boolean {
  return !/w:val="(0|false|off)"/.test(tag);
}

/** The value of a tag such as <w:rStyle w:val="Note"/>. */
function valueOf(tag: string | undefined): string | undefined {
  return /w:val="([^"]*)"/.exec(tag ?? '')?.[1];
}

/** Reads what every style says about hiding, by its ID. */
function readStyles(styles: string): Map<string, HidingStyle> {
  const found = new Map<string, HidingStyle>();
  // Each piece starts at one style and ends before the next.
  for (const style of styles.split(/(?=<w:style\b)/)) {
    const id = /^<w:style\b[^>]*w:styleId="([^"]*)"/.exec(style)?.[1];
    if (id === undefined) continue;
    const vanish = /<w:vanish\b[^>]*>/.exec(style)?.[0];
    found.set(id, {
      isHidden: vanish === undefined ? null : isSwitchedOn(vanish),
      basedOn: valueOf(/<w:basedOn\b[^>]*>/.exec(style)?.[0]),
    });
  }
  return found;
}

/**
 * The styles that hide their text, on their own or through the style they are based on.
 *
 * @param styles - the file's styles part
 * @returns the IDs of those styles
 */
function hidingStyles(styles: string): Set<string> {
  const found = readStyles(styles);
  const hiding = new Set<string>();
  for (const id of found.keys()) {
    // Go up from style to style until one says something. A broken file can lead in a circle.
    const passed = new Set<string>();
    let next: string | undefined = id;
    while (next !== undefined && !passed.has(next) && found.get(next)?.isHidden === null) {
      passed.add(next);
      next = found.get(next)?.basedOn;
    }
    if (next !== undefined && found.get(next)?.isHidden === true) hiding.add(id);
  }
  return hiding;
}

/** The style of paragraphs that name none, usually "Normal". */
function defaultParagraphStyle(styles: string): string {
  const tag = (styles.match(/<w:style\b[^>]*>/g) ?? []).find(
    (style) => /w:type="paragraph"/.test(style) && /w:default="(1|true|on)"/.test(style),
  );
  return /w:styleId="([^"]*)"/.exec(tag ?? '')?.[1] ?? '';
}

/** Notes on the open run or paragraph what one of its tags says about hiding. */
function noteHiding(part: OpenPart, tag: string, hiding: Set<string>) {
  if (part.kind === 'p') {
    // <w:vanish> on a paragraph hides only the mark at its end, not the words.
    if (tag.startsWith('<w:pStyle')) part.isHiddenByStyle = hiding.has(valueOf(tag) ?? '');
  } else if (tag.startsWith('<w:rStyle')) {
    // A run starts with its paragraph's answer, and its own style can only hide more.
    part.isHiddenByStyle ||= hiding.has(valueOf(tag) ?? '');
  } else if (tag.startsWith('<w:vanish')) {
    part.isHiddenByItself = isSwitchedOn(tag);
  }
}

/** Reads a part of the file tag by tag and remembers the places of hidden runs. */
class HiddenRunFinder {
  readonly places: { start: number; end: number }[] = [];
  private readonly openParts: OpenPart[] = [];
  /** How many tags with an older look are open. */
  private olderLooks = 0;

  constructor(
    private readonly hiding: Set<string>,
    /** Whether paragraphs that name no style are hidden. */
    private readonly isHiddenByDefault: boolean,
  ) {}

  /** Reads one tag at its place in the text. */
  read(tag: string, place: number) {
    const name = /^<\/?w:(\w+)/.exec(tag)?.[1] ?? '';
    if (name.endsWith('PrChange')) {
      if (!tag.endsWith('/>')) this.olderLooks += tag.startsWith('</') ? -1 : 1;
    } else if (this.olderLooks > 0) {
      return;
    } else if (name === 'p' || name === 'r') {
      this.readPart(tag, place, name);
    } else {
      const part = this.openParts.at(-1);
      if (part !== undefined) noteHiding(part, tag, this.hiding);
    }
  }

  /** Opens or closes a paragraph or a run. */
  private readPart(tag: string, place: number, kind: 'p' | 'r') {
    // An empty part closes itself and holds no words.
    if (tag.endsWith('/>')) return;
    if (!tag.startsWith('</')) {
      const isHiddenByStyle =
        kind === 'p' ? this.isHiddenByDefault : this.openParts.at(-1)?.isHiddenByStyle === true;
      this.openParts.push({ kind, start: place, isHiddenByStyle, isHiddenByItself: null });
      return;
    }
    const part = this.openParts.pop();
    if (part?.kind === 'r' && (part.isHiddenByItself ?? part.isHiddenByStyle)) {
      this.places.push({ start: part.start, end: place + tag.length });
    }
  }
}

/**
 * Takes the hidden runs out.
 *
 * @param text - a part of the Word file: the main text, the footnotes or the endnotes
 * @param styles - the file's styles part, or '' without one
 * @returns the part without them
 */
export function withoutHiddenText(text: string, styles: string): string {
  const hiding = hidingStyles(styles);
  const finder = new HiddenRunFinder(hiding, hiding.has(defaultParagraphStyle(styles)));
  for (const match of text.matchAll(TEXT_TAGS)) finder.read(match[0], match.index);
  return withoutPlaces(text, finder.places);
}

/** The text without some places; a place inside another one goes with it. */
function withoutPlaces(text: string, places: { start: number; end: number }[]): string {
  let kept = '';
  let copiedTo = 0;
  for (const { start, end } of places.toSorted((one, other) => one.start - other.start)) {
    if (start < copiedTo) continue;
    kept += text.slice(copiedTo, start);
    copiedTo = end;
  }
  return kept + text.slice(copiedTo);
}
