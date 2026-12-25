/** Tests for the preview's language in a shared link (story S1-E18-35). Who runs it: `npm test`. */
import { describe, expect, it } from 'vitest';

import { linkInLanguage } from './linkLanguage';
import { messagesAddressForLink, splitStoryLinks } from './storyLinks';

const site = 'https://example.org';

describe('linkInLanguage', () => {
  it('names the sharer’s language, and nothing in English', () => {
    expect(linkInLanguage(`${site}/u/lia`, 'sv')).toBe(`${site}/u/lia?lang=sv`);
    expect(linkInLanguage(`${site}/u/lia`, 'en')).toBe(`${site}/u/lia`);
    expect(linkInLanguage(`${site}/u/lia`, '')).toBe(`${site}/u/lia`);
  });
});

describe('a story link with a language in a private message', () => {
  it('can still be pressed, and opens the plain address', () => {
    expect(splitStoryLinks(`Se ${site}/s/ploaia?lang=sv.`, site)).toEqual([
      { kind: 'text', text: 'Se ' },
      { kind: 'storyLink', text: `${site}/s/ploaia?lang=sv`, path: '/s/ploaia' },
      { kind: 'text', text: '.' },
    ]);
    expect(messagesAddressForLink(`${site}/s/ploaia?lang=sv`, site)).toBe(
      '/inbox?show=messages&share=%2Fs%2Fploaia',
    );
  });

  it('stays plain text with anything else after the address', () => {
    const body = `${site}/s/ploaia?lang=sv&next=evil`;
    expect(splitStoryLinks(body, site)).toEqual([{ kind: 'text', text: body }]);
  });
});
