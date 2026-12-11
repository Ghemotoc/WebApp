/**
 * Tests for cmsHeadings (NEWLOOK-12b, board J26 "In this page").
 */
import { createElement } from 'react';
import { describe, expect, it } from 'vitest';

import { cmsHeadings, headingAnchor, textOfChildren } from './cmsHeadings';

describe('cmsHeadings', () => {
  it('lists the first- and second-level headings in order, with their anchors', () => {
    const markdown = '# Pick a date and time\nWords.\n\n## Change or cancel\n### Smaller\n';
    expect(cmsHeadings(markdown)).toEqual([
      { text: 'Pick a date and time', anchor: 'section-pick-a-date-and-time' },
      { text: 'Change or cancel', anchor: 'section-change-or-cancel' },
    ]);
  });

  it('leaves out headings inside a code block and strips Markdown marks', () => {
    const markdown = '```\n## Not a heading\n```\n## **Bold** [link](/help) words';
    expect(cmsHeadings(markdown)).toEqual([
      { text: 'Bold link words', anchor: 'section-bold-link-words' },
    ]);
  });

  it('gives Romanian headings plain anchors', () => {
    expect(headingAnchor('Schimbă sau anulează')).toBe('section-schimba-sau-anuleaza');
  });

  it('reads the words of nested heading children', () => {
    const children = ['Pick ', createElement('strong', null, 'a date'), ' and time'];
    expect(textOfChildren(children)).toBe('Pick a date and time');
  });
});
