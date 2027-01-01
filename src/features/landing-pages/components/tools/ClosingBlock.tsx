/**
 * ClosingBlock: a product page's last band (S1-E11-92): the heading, the live early-member offer
 * line or the block's own words, the page's main button, a quiet second link and
 * the band's picture (S1-E11-93: staff pick it, the unravelling yarn when they don't).
 * Who shows it: ToolBlockView. What it calls: ClosingBand (shared with the home page) and
 * OfferClosingLine.
 */
import type { ReactNode } from 'react';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { OfferClosingLine } from '@/features/join-prompt/components/OfferClosingLine';
import { ClosingBand } from '@/features/website/components/landing/ClosingBand';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { safeLandingLink } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { tintClassOf } from '../../lib/tints';

/**
 * Renders the band.
 *
 * @param props.joinButton - the page's main button, with the hero's words and link; left out when
 *   staff hide it, so the band has its quiet link alone (S1-E20-16)
 * @returns the band
 */
export function ClosingBlock({
  block,
  language,
  joinButton,
}: {
  block: LandingBlock;
  language: LandingLanguage;
  joinButton?: ReactNode;
}) {
  const linkTo = useWebsiteLink();
  const body = wordsOf(block, language, 'body');
  const ownLabel = wordsOf(block, language, 'button_label');
  const secondLabel = wordsOf(block, language, 'second_label');
  return (
    <ClosingBand
      picture={block.picture_hidden === true ? null : (block.closing_picture ?? 'unravel')}
      tintClass={tintClassOf(block.tint)}
      heading={wordsOf(block, language, 'heading')}
      line={
        <>
          {body !== '' && <p className="m-0 type-lead text-on-card">{body}</p>}
          {/* The one real deadline, for visitors, until the day it ends. */}
          {block.offer_line === true && <OfferClosingLine language={language} />}
        </>
      }
      buttons={
        <>
          {/* The page's main button, or the band's own when staff gave it words (S1-E11-96). */}
          {ownLabel === '' ? (
            block.main_button_hidden !== true && joinButton
          ) : (
            <a
              href={linkTo(safeLandingLink(block.link))}
              className={buttonClassName({ variant: 'primary', size: 'hero' })}
            >
              {ownLabel}
            </a>
          )}
          {secondLabel !== '' && (
            <a
              href={linkTo(safeLandingLink(block.link))}
              className={buttonClassName({ variant: 'secondary', size: 'hero' })}
            >
              {secondLabel}
            </a>
          )}
        </>
      }
    />
  );
}
