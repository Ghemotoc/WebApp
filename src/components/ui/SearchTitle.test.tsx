/**
 * Tests for SearchTitle's language (S1-E11-61): a title is in one language, the page's own, also
 * when the reader's interface is in another.
 */
import { waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

import { brand } from '@/config/brand';
import { renderWithProviders } from '@/test/renderWithProviders';

import { SearchTitle } from './SearchTitle';

vi.mock('react-i18next', async (importOriginal) => ({
  ...(await importOriginal<typeof import('react-i18next')>()),
  // A reader whose interface is in Romanian.
  useTranslation: () => ({ t: (key: string) => key, i18n: { language: 'ro' } }),
}));

describe('SearchTitle', () => {
  it('keeps an English guide’s title in English for a Romanian reader', async () => {
    renderWithProviders(<SearchTitle title="Characters" kind="guide_area" language="en" />);
    await waitFor(() =>
      expect(document.title).toBe(`Characters · Writing guides · ${brand.productName}`),
    );
  });

  it('writes a Romanian guide’s title in Romanian', async () => {
    renderWithProviders(<SearchTitle title="Arată, apoi spune" kind="guide" language="ro" />);
    await waitFor(() =>
      expect(document.title).toBe(`Arată, apoi spune · Ghiduri de scris · ${brand.productName}`),
    );
  });

  it('follows the interface when the page names no language', async () => {
    renderWithProviders(<SearchTitle title="Ajutor" kind="guide" />);
    await waitFor(() =>
      expect(document.title).toBe(`Ajutor · Ghiduri de scris · ${brand.productName}`),
    );
  });
});
