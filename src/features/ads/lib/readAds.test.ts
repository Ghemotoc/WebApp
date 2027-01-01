/**
 * Tests for reading the ad answers (bundle SPONSORS, S1-E1-29). Who runs it: `npm test`.
 * The checks must agree with the schemas in src/schemas/ads.ts, which hold the types.
 */
import { describe, expect, it } from 'vitest';

import { pageAdsSchema, slotAdSchema, sponsorCreditSchema } from '@/schemas/ads';

import { readPageAds, readSlotAd, readSponsorCredit } from './readAds';

const ownAd = {
  key: 'house:write',
  label: 'house',
  kind: 'write',
  page_slug: null,
  title_ro: null,
  title_en: 'Write a story',
};
const extraFields = Object.keys(slotAdSchema.shape).filter((field) => !(field in ownAd));
const sponsorAd = {
  ...ownAd,
  label: 'sponsored',
  ...Object.fromEntries(extraFields.map((field) => [field, `words for ${field}`])),
};

/** Ads of every kind: ours, a sponsor's, and each field missing, null or a number. */
const ads: unknown[] = [
  null,
  ownAd,
  sponsorAd,
  ...Object.keys(sponsorAd).flatMap((field) => [
    { ...sponsorAd, [field]: undefined },
    { ...sponsorAd, [field]: null },
    { ...sponsorAd, [field]: 5 },
  ]),
  undefined,
  'ad',
  [],
];

const slot = {
  slot_key: 'discover_wide',
  position: 1,
  format: 'wide',
  matched: { language: 'ro' },
  ad: ownAd,
};

/** Page answers of every kind: none, whole slots, and damaged ones. */
const pages: unknown[] = [
  [],
  [slot, { ...slot, format: 'list_card', ad: null }],
  [{ ...slot, format: 'portrait', matched: undefined }],
  [{ ...slot, format: 'side_box', matched: {} }],
  [{ ...slot, matched: null }],
  [{ ...slot, matched: { tag: 5 } }],
  [{ ...slot, matched: { category: null } }],
  [{ ...slot, format: 'round' }],
  [{ ...slot, position: 1.5 }],
  [{ ...slot, position: '1' }],
  [{ ...slot, slot_key: null }],
  [{ ...slot, ad: undefined }],
  [{ ...slot, ad: { ...ownAd, label: 'other' } }],
  [null],
  null,
  {},
];

const credits: unknown[] = [
  null,
  { sponsor_name: 'A bookshop', link_url: 'https://example.com', ad_key: 'campaign:1' },
  { sponsor_name: 'A bookshop', link_url: null },
  { sponsor_name: 'A bookshop' },
  { sponsor_name: 'A bookshop', link_url: null, ad_key: null },
  { sponsor_name: null, link_url: null },
  'A bookshop',
  undefined,
];

/** Names each case by its JSON, for the test's title. */
const named = (values: unknown[]) =>
  values.map((value): [string, unknown] => [JSON.stringify(value) ?? 'nothing', value]);

/** What a reader answers, or 'refused' when it throws. */
function answerOf(read: () => unknown): unknown {
  try {
    return read();
  } catch {
    return 'refused';
  }
}

describe('the ad answers', () => {
  it.each(named(ads))('reads the ad %s as its schema does', (_words, ad) => {
    const expected = answerOf(() => slotAdSchema.nullable().parse(ad));
    expect(answerOf(() => readSlotAd(ad))).toEqual(expected);
  });

  it.each(named(pages))('reads the page %s as its schema does', (_words, page) => {
    const expected = answerOf(() => pageAdsSchema.parse(page));
    expect(answerOf(() => readPageAds(page))).toEqual(expected);
  });

  it.each(named(credits))('reads the sponsor %s as its schema does', (_words, credit) => {
    const expected = answerOf(() => sponsorCreditSchema.parse(credit));
    expect(answerOf(() => readSponsorCredit(credit))).toEqual(expected);
  });
});
