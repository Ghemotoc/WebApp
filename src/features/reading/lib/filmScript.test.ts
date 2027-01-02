/**
 * Tests for how the reader's page draws a film script (S1-E3-25): each line gets its kind's
 * class and a name loses its bold; the words stay as typed.
 */
import type { Element, Root } from 'hast';
import { describe, expect, it } from 'vitest';

import { filmScript } from './filmScript';

/** An element of the page's tree. */
function element(tagName: string, ...children: Element['children']): Element {
  return { type: 'element', tagName, properties: {}, children };
}

/** A piece of text. */
const text = (value: string) => ({ type: 'text' as const, value });

describe('a film script on the page', () => {
  it('classes each line and unwraps the name', () => {
    const name = element('p', element('strong', text('Mara')));
    const speech = element(
      'blockquote',
      element('p', text('(quietly)')),
      element('p', text('Hi.')),
    );
    const scene = element('h3', text('int. kitchen'));
    const tree: Root = { type: 'root', children: [scene, name, speech] };

    filmScript()(tree);

    expect(scene.properties.className).toEqual(['tmc-script-line', 'tmc-script-scene']);
    expect(name.properties.className).toContain('tmc-script-character');
    expect(name.children).toEqual([text('Mara')]);
    expect(speech.properties.className).toEqual(['tmc-script-speech']);
    expect((speech.children[0] as Element).properties.className).toContain('tmc-script-bracket');
    expect((speech.children[1] as Element).properties.className).toContain('tmc-script-dialogue');
    expect(scene.children).toEqual([text('int. kitchen')]);
  });
});
