/**
 * faqStructuredData: turns the CMS questions into schema.org FAQPage data, so search engines can
 * show the questions and answers (G5b; the handoff's public pages list "FAQ JSON-LD").
 *
 * Who calls it: QuestionsStructuredData, on the home page and the Help centre, and LandingQuestions
 * on landing pages (LANDING-FIX-1a).
 * What it calls: markdownAsPlainText to drop each answer's Markdown marks, and withBrand to fill
 * the product name. It only builds data; nothing here touches the page.
 */
import type { QuestionContent } from '@/schemas/websiteContent';

import type { ParsedEntry } from '../hooks/useWebsiteContent';

import { withBrand } from './brandText';
import { markdownAsPlainText } from './cmsPlainText';

/** One question in schema.org's shape. */
interface FaqQuestion {
  '@type': 'Question';
  name: string;
  acceptedAnswer: { '@type': 'Answer'; text: string };
}

/** The whole FAQPage object. */
export interface FaqStructuredData {
  '@context': 'https://schema.org';
  '@type': 'FAQPage';
  mainEntity: FaqQuestion[];
}

/** One question and its answer, as any page holds them. */
export interface QuestionAndAnswer {
  question: string;
  answer: string;
}

/**
 * Builds the FAQPage data for questions and answers in the order shown (since LANDING-FIX-1a
 * landing pages use it too, for their Questions block). The answers' Markdown marks are dropped.
 *
 * @param pairs - each question and its answer, with the brand already filled
 * @returns the FAQPage object; its mainEntity is empty when there are none
 */
export function faqStructuredDataOf(pairs: QuestionAndAnswer[]): FaqStructuredData {
  return {
    '@context': 'https://schema.org',
    '@type': 'FAQPage',
    mainEntity: pairs.map((pair) => ({
      '@type': 'Question',
      name: pair.question,
      acceptedAnswer: { '@type': 'Answer', text: markdownAsPlainText(pair.answer) },
    })),
  };
}

/**
 * Builds the FAQPage data for a list of questions, in their order.
 *
 * @param questions - the published questions shown on the page
 * @returns the FAQPage object; its mainEntity is empty when there are no questions
 */
export function faqStructuredData(questions: ParsedEntry<QuestionContent>[]): FaqStructuredData {
  // Same order as the list on the page, so the data matches what people see.
  const ordered = [...questions].sort(
    (first, second) => first.content.position - second.content.position,
  );
  // The brand is filled first, because an email token becomes a Markdown link.
  return faqStructuredDataOf(
    ordered.map((entry) => ({
      question: withBrand(entry.content.question),
      answer: withBrand(entry.content.answer),
    })),
  );
}

/**
 * The data as text that is safe inside a <script> element: every "<" is escaped, so an answer
 * containing "</script>" can't end the element early.
 *
 * @param data - the FAQPage object
 * @returns JSON text
 */
export function structuredDataText(data: FaqStructuredData): string {
  return JSON.stringify(data).replace(/</g, '\\u003c');
}
