/**
 * Asks for the new link picture of a book whose picture is from before the new look (S1-E18-67; Robert,
 * 2 January 2027). There are more than 23,000 classics, so a picture is drawn again only when somebody
 * opens the link, never all at once.
 *
 * Who calls it: functions/s/[[path]].ts, after the page's answer is on its way.
 * What it calls: the database function ask_for_link_picture(), which changes something once for each book.
 */
import type { DatabaseSettings, LinkPreview } from './link-preview';

/**
 * Asks for a new picture when the book's picture is an old one.
 *
 * @param settings - the Supabase address and public anon key
 * @param preview - what the page shows, or null when the address has no preview
 * @returns when the database has heard it; the picture itself is drawn a few minutes later
 * Errors: none. A call that fails is written to the log, and the next visitor asks again.
 */
export async function askForNewPicture(
  settings: Pick<DatabaseSettings, 'supabaseUrl' | 'anonKey'>,
  preview: Pick<LinkPreview, 'slug' | 'card'> | null,
): Promise<void> {
  // Step 1: nothing to ask for when the picture is new, or when there is none.
  if (preview?.card?.isOutdated !== true) return;
  // Step 2: one short call, which answers nothing.
  try {
    const response = await fetch(`${settings.supabaseUrl}/rest/v1/rpc/ask_for_link_picture`, {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ story_slug: preview.slug }),
    });
    if (!response.ok) throw new Error(`ask_for_link_picture answered ${response.status}`);
  } catch {
    console.warn('Link preview: a new picture could not be asked for; the older one stays.');
  }
}
