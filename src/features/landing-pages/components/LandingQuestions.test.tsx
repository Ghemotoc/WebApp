/**
 * Tests for LandingQuestions (NEWLOOK-3d, board A10): the contact line's mail link always holds
 * the address, in both languages, so it is never an empty link (axe link-name).
 * Calls: LandingQuestions through renderWithProviders, with the brand's contact address.
 */
import { screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { brand } from '@/config/brand';
import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingQuestions } from './LandingQuestions';

/** A questions block with one question in each language. */
const questionsBlock: LandingBlock = {
  id: 'questions-1',
  kind: 'questions',
  ro: { heading: 'Înainte să începi', items: [{ question: 'Este gratuit?', answer: 'Da.' }] },
  en: { heading: 'Before you start', items: [{ question: 'Is it free?', answer: 'Yes.' }] },
};

describe('LandingQuestions', () => {
  it('names the contact address inside its mail link, in English', () => {
    renderWithProviders(<LandingQuestions block={questionsBlock} language="en" />, 'en');
    const link = screen.getByRole('link', { name: brand.contactEmail });
    expect(link).toHaveAttribute('href', `mailto:${brand.contactEmail}`);
    expect(link.parentElement).toHaveTextContent(`Anything else goes to ${brand.contactEmail}.`);
  });

  it('names the contact address inside its mail link, in Romanian', () => {
    renderWithProviders(<LandingQuestions block={questionsBlock} language="ro" />, 'ro');
    const link = screen.getByRole('link', { name: brand.contactEmail });
    expect(link.parentElement).toHaveTextContent(
      `Pentru orice altceva, scrie la ${brand.contactEmail}.`,
    );
  });
});
