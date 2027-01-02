/** Tests for asking for a book's new link picture (old-link-picture.ts, S1-E18-67). */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { linkCardFrom } from './link-preview';
import { askForNewPicture } from './old-link-picture';

const settings = { supabaseUrl: 'https://db.example.test', anonKey: 'anon' };
/** A book with a picture, as the database sends it. */
const bookWith = (card: { path: string; alt: string; is_outdated?: boolean } | null) => ({
  slug: 'emma',
  card: linkCardFrom(settings.supabaseUrl, card),
});

afterEach(() => vi.unstubAllGlobals());

describe('askForNewPicture', () => {
  it('asks once for a book whose picture is from before the new look', async () => {
    const fetchMock = vi.fn(async () => new Response(null, { status: 204 }));
    vi.stubGlobal('fetch', fetchMock);
    await askForNewPicture(settings, bookWith({ path: 'a.png', alt: 'Emma', is_outdated: true }));
    expect(fetchMock).toHaveBeenCalledExactlyOnceWith(
      'https://db.example.test/rest/v1/rpc/ask_for_link_picture',
      expect.objectContaining({ method: 'POST', body: '{"story_slug":"emma"}' }),
    );
  });

  it('asks for nothing when the picture is new, or when there is none', async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal('fetch', fetchMock);
    await askForNewPicture(settings, bookWith({ path: 'a.png', alt: 'Emma' }));
    await askForNewPicture(settings, bookWith(null));
    await askForNewPicture(settings, null);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('keeps quiet for the visitor when the database can’t be reached', async () => {
    const warning = vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    vi.stubGlobal('fetch', async () => new Response(null, { status: 500 }));
    const book = bookWith({ path: 'a.png', alt: 'Emma', is_outdated: true });
    await expect(askForNewPicture(settings, book)).resolves.toBeUndefined();
    expect(warning).toHaveBeenCalledOnce();
    warning.mockRestore();
  });
});
