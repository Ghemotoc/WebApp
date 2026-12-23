/**
 * Gives the emails written as lines of text the branded HTML look of boards E01 to E05 (the
 * Emails page of the member design file; S1-E11-19), next to the plain text they already send.
 *
 * Why: the Auth and notification emails were drawn in the branded layout first; the rest (parent
 * consent and spotlight, the data request emails to parents, the teacher check, support tickets,
 * the waitlist alert, decision emails, and the Contact us and public notice
 * acknowledgements) still went out as plain text only. They all write their email the same way,
 * as lines followed by the sign-off, so one helper turns those same lines into
 * the layout, and the plain text stays exactly as it was for apps that show no HTML.
 * How a letter is drawn: the subject is the heading; the first line that ends with "words:
 * address" becomes the one button, with the full address under it; lines before it sit above,
 * lines after it below; any other address in a line becomes a link; the sign-off ends the card.
 * No "An app by …" line follows it (Robert, 27 Nov 2026).
 * Emails that are one finished text in email.json (the acknowledgements and the decisions to people
 * who used the report form) go through withLetterLayout(), which reads the same shape from the finished text:
 * paragraphs split on blank lines, the last one the sign-off.
 * Who calls it: the email builders in server/ (parent-consent, data-request-parent,
 * teacher-check, support-emails, waitlist-alerts, age-check-emails, decision-emails, contact, notice).
 * What it calls: renderEmailHtml() in server/email-layout.ts.
 */
import { brandDefaults } from '../src/config/brand';

import type { OutgoingEmail } from './contact';
import { emailLanguageFor, emailTextsIn } from './email-texts';
import {
  emailLogoUrl,
  renderEmailHtml,
  type EmailAction,
  type EmailBrand,
  type EmailContent,
} from './email-layout';

/** One email written as lines of text, already in the person's language. */
export interface Letter {
  to: string;
  subject: string;
  /** The language of the words, for the lang attribute screen readers use. */
  language: string;
  /** The words, one paragraph each, with any address written out in them. */
  lines: string[];
  /** The sign-off line, such as "The {{productName}} team" (email.json signOff). */
  signOff: string;
  /** "Or paste this link into your browser:" (email.json pasteLink), shown above the full link. */
  pasteLabel: string;
  brand: EmailBrand;
  /** The address a reply goes to, when it isn't the sender. */
  replyTo?: string;
}

/** What the brand part of a letter is made from; every value comes from the brand settings. */
export interface LetterBrandParts {
  productName: string;
  companyName: string;
  supportEmail: string;
  /** The site's address (the request's origin), where the PNG logo is served. */
  siteUrl: string;
  /** The company's site; today's value from src/config/brand.ts when left out. */
  companySiteUrl?: string;
}

/** The layout's brand when the email's server knows only the product's name and inbox. */
export interface PlainBrandParts {
  productName: string;
  supportEmail: string;
  siteUrl: string;
  /** VITE_BRAND_COMPANY_NAME; today's value from src/config/brand.ts when left out. */
  companyName?: string;
  companySiteUrl?: string;
}

/**
 * The brand part of the layout for a letter.
 *
 * @param parts - the names and addresses the email's server already has
 * @returns the layout's brand
 */
export function letterBrand(parts: LetterBrandParts): EmailBrand {
  return {
    productName: parts.productName,
    companyName: parts.companyName,
    companySiteUrl: parts.companySiteUrl ?? brandDefaults.companySiteUrl,
    supportEmail: parts.supportEmail,
    logoUrl: emailLogoUrl(parts.siteUrl),
  };
}

/** A line that is a call to act: "Agree here: https://…" (the words, then the address alone). */
const buttonLinePattern = /^(.*\S)\s*:\s*(https?:\/\/\S+)$/s;

/**
 * Reads a line as a button, when it is the words followed by one address.
 *
 * @param line - one line of the letter
 * @param pasteLabel - the words above the full link
 * @returns the button, or null for a line that stays a paragraph
 */
function buttonFrom(line: string, pasteLabel: string): EmailAction | null {
  const match = buttonLinePattern.exec(line.trim());
  if (match === null) return null;
  const label = match[1] ?? '';
  const url = match[2] ?? '';
  // A long sentence before the address reads better as words with a link than as a button.
  if (label.includes('\n') || label.length > 60) return null;
  return { label, url, pasteLabel };
}

/**
 * What a letter says, for the layout.
 *
 * @param letter - the email's lines and names
 * @returns the content for renderEmailHtml()
 */
export function letterContent(letter: Letter): EmailContent {
  // Step 1: the first line that reads as a button becomes the one button; the rest keep order.
  const before: string[] = [];
  const after: string[] = [];
  let action: EmailAction | undefined;
  for (const line of letter.lines) {
    if (action !== undefined) {
      after.push(line);
      continue;
    }
    const button = buttonFrom(line, letter.pasteLabel);
    if (button === null) before.push(line);
    else action = button;
  }
  // Step 2: the heading is the subject; the first words are what an inbox shows beside it.
  return {
    heading: letter.subject,
    preheader: before[0] ?? action?.label ?? letter.subject,
    paragraphs: before,
    action,
    afterAction: after,
    signOff: letter.signOff,
  };
}

/**
 * The plain text the letter sends: the lines and the sign-off (no "An app by …" line since
 * Robert's 27 Nov 2026 answer).
 *
 * @param letter - the email's lines and names
 * @returns the text part
 */
export function letterText(letter: Letter): string {
  return [...letter.lines, letter.signOff].join('\n\n');
}

/**
 * Adds the branded HTML part to an email that is one finished text (the acknowledgements of Contact
 * us and the report form, and the decisions to people who used that form). The text is left exactly
 * as it was.
 *
 * @param email - the finished email; its text's paragraphs are split on blank lines and the last
 *   one is read as the sign-off ("The … team")
 * @param language - the person's language
 * @param brandParts - the names and addresses the email's server has
 * @returns the same email with its html part
 */
export function withLetterLayout(
  email: OutgoingEmail,
  language: string,
  brandParts: PlainBrandParts,
): OutgoingEmail {
  // Step 1: the paragraphs, and the sign-off at the end.
  const paragraphs = email.text
    .trim()
    .split(/\n{2,}/)
    .map((paragraph) => paragraph.trim());
  const signOff = paragraphs.length > 1 ? (paragraphs.pop() ?? '') : '';
  // Step 2: the layout's own words come from email.json's file text in the email's language.
  const usedLanguage = emailLanguageFor(language);
  const pasteLabel = emailTextsIn(language).pasteLink;
  const companyName = brandParts.companyName ?? brandDefaults.companyName;
  const brand = letterBrand({ ...brandParts, companyName });
  // Step 3: the same layout as every other letter.
  const letter: Letter = {
    to: email.to,
    subject: email.subject,
    language: usedLanguage,
    lines: paragraphs,
    signOff,
    pasteLabel: typeof pasteLabel === 'string' ? pasteLabel : '',
    brand,
  };
  return { ...email, html: renderEmailHtml(usedLanguage, letterContent(letter), brand) };
}

/**
 * The email, ready to send: the same plain text as before, now with the branded HTML part.
 *
 * @param letter - the email's lines and names
 * @returns the email
 */
export function letterEmail(letter: Letter): OutgoingEmail {
  const email: OutgoingEmail = {
    to: letter.to,
    subject: letter.subject,
    text: letterText(letter),
    html: renderEmailHtml(letter.language, letterContent(letter), letter.brand),
  };
  if (letter.replyTo !== undefined) email.replyTo = letter.replyTo;
  return email;
}
