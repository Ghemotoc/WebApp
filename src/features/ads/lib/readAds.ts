/**
 * The ad answers, checked without a library (bundle SPONSORS, S1-E1-29).
 *
 * Who calls it: api/ads.ts (a page's slots, "Sponsored by") and api/railAds.ts (the wide reader's
 * rails). The same shapes as pageAdsSchema, slotAdSchema and sponsorCreditSchema in
 * src/schemas/ads.ts, which hold the types; readAds.test.ts compares the two. The reader loads
 * these calls before the text shows, so they stay free of zod (src/lib/plainChecks.ts says why).
 */
import { hasFields, isOneOf, isText, isTextOrNull } from '@/lib/plainChecks';
import type { PageAdSlot, SlotAd, SponsorCredit } from '@/schemas/ads';

const adLabels: readonly SlotAd['label'][] = ['sponsored', 'ad', 'house'];
const slotFormats: readonly PageAdSlot['format'][] = ['wide', 'portrait', 'side_box', 'list_card'];

/** The fields every ad has, each a text or null. */
const ownTextFields = ['page_slug', 'title_ro', 'title_en'] as const;

/** The fields only some ads have: a sponsor's words and picture, a staff ad's link, the network's. */
const extraTextFields = [
  'sponsor_name',
  'text_ro',
  'text_en',
  'alt_ro',
  'alt_en',
  'picture_bucket',
  'picture_path',
  'link_url',
  'discount_code',
  'link_path',
  'publisher_id',
  'slot_id',
] as const;

/** The page's own context a choice could use. */
const contextFields = ['category', 'tag', 'language'] as const;

/** Says whether a value is a text, null or missing. */
const isTextOrNothing = (value: unknown) => value === undefined || isTextOrNull(value);

/** Says whether a value is a text or missing. */
const isTextOrMissing = (value: unknown) => value === undefined || isText(value);

/**
 * Says whether a value is one ad.
 *
 * @param value - the "ad" of a slot, or the rails' answer
 * @returns true when every field fits
 */
function isSlotAd(value: unknown): value is SlotAd {
  return (
    hasFields(value) &&
    isText(value.key) &&
    isText(value.kind) &&
    isOneOf(adLabels, value.label) &&
    ownTextFields.every((field) => isTextOrNull(value[field])) &&
    extraTextFields.every((field) => isTextOrNothing(value[field]))
  );
}

/**
 * Reads the context a slot's ad was chosen by.
 *
 * @param value - the slot's "matched"
 * @returns the context, empty when the slot has none
 * @throws Error when it has an unexpected shape
 */
function matchedFrom(value: unknown): PageAdSlot['matched'] {
  if (value === undefined) return {};
  if (hasFields(value) && contextFields.every((field) => isTextOrMissing(value[field]))) {
    return value;
  }
  throw new Error('The ad slot has an unexpected context.');
}

/**
 * Reads one slot of a page.
 *
 * @param value - one item of page_ads()'s answer
 * @returns the slot
 * @throws Error when it has an unexpected shape
 */
function slotFrom(value: unknown): PageAdSlot {
  if (!hasFields(value)) throw new Error('The ad slot has an unexpected shape.');
  const { slot_key, position, format } = value;
  if (!isText(slot_key) || !isOneOf(slotFormats, format) || !Number.isInteger(position)) {
    throw new Error('The ad slot has an unexpected shape.');
  }
  return {
    slot_key,
    position: position as number,
    format,
    matched: matchedFrom(value.matched),
    ad: readSlotAd(value.ad),
  };
}

/**
 * Reads one ad, or the answer that there is none.
 *
 * @param value - the "ad" of a slot, or reader_rail_ad()'s answer
 * @returns the ad, or null for an empty place
 * @throws Error when it has an unexpected shape
 */
export function readSlotAd(value: unknown): SlotAd | null {
  if (value === null || isSlotAd(value)) return value;
  throw new Error('The ad has an unexpected shape.');
}

/**
 * Reads what page_ads() answers.
 *
 * @param value - the answer
 * @returns the page's slots in order, none in a class space
 * @throws Error when it has an unexpected shape
 */
export function readPageAds(value: unknown): PageAdSlot[] {
  if (!Array.isArray(value)) throw new Error('The ads have an unexpected shape.');
  return value.map(slotFrom);
}

/**
 * Reads what sponsor_credit() answers.
 *
 * @param value - the answer
 * @returns the sponsor's name and link, or null when nobody sponsors it today
 * @throws Error when it has an unexpected shape
 */
export function readSponsorCredit(value: unknown): SponsorCredit {
  if (value === null) return null;
  if (hasFields(value)) {
    const { sponsor_name, link_url, ad_key } = value;
    if (isText(sponsor_name) && isTextOrNull(link_url) && isTextOrMissing(ad_key)) {
      return { sponsor_name, link_url, ad_key: ad_key as string | undefined };
    }
  }
  throw new Error('The sponsor has an unexpected shape.');
}
