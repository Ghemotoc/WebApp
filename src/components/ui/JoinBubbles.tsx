/**
 * JoinBubbles: the two speech bubbles beside the Join and Log in titles (boards H01d and H05,
 * kit `.hjbub`; join layout brief, Robert, 12 Dec 2026, 07:34 UTC).
 *
 * What it draws: a white bubble and a yellow one, each a bold first line and a plain second, in
 * the speech-bubble shape (16 px corners with a 4 px tail corner at the bottom left) with the
 * pop-over shadow. From 1360 px, where the 112 px title, the 680 px left block and the 480 px card
 * fit side by side, they float over the title's right side at the places the boards draw; below
 * that they sit in a row under the lead line, and under 600 px they stack.
 * Who uses it: SignUpPage's and SignInPage's left column, inside JoinBand with `isCentred`.
 * What it calls: nothing.
 */

/** One bubble: its bold first line and the line under it. */
export interface JoinBubble {
  title: string;
  text: string;
}

/** Where each page puts its bubbles from 1360 px (left, top and width from the boards). */
const placements = {
  // H01d (canvas V78): white at 460 / 8 / 220 px, yellow at 330 / 392 / 220 px.
  join: {
    white: 'min-[1360px]:left-[460px] min-[1360px]:top-2 min-[1360px]:w-[220px]',
    yellow: 'min-[1360px]:left-[330px] min-[1360px]:top-[392px] min-[1360px]:w-[220px]',
  },
  // H05: white at 330 / 118 / 240 px, yellow at 480 / 262 / 200 px.
  logIn: {
    white: 'min-[1360px]:left-[330px] min-[1360px]:top-[118px] min-[1360px]:w-[240px]',
    yellow: 'min-[1360px]:left-[480px] min-[1360px]:top-[262px] min-[1360px]:w-[200px]',
  },
} as const;

/** The bubble's box, in a row below 1360 px and floating from 1360 px. */
const bubbleClasses =
  'm-0 flex w-full flex-col rounded-card rounded-bl-tail px-4 py-3 type-body shadow-popover min-[600px]:w-[232px] min-[1360px]:absolute';

/**
 * Renders the two bubbles.
 *
 * @param props.bubbles - the white bubble, then the yellow one
 * @param props.page - which board's places to use
 * @returns the bubbles
 */
export function JoinBubbles({
  bubbles,
  page,
}: {
  bubbles: readonly [JoinBubble, JoinBubble];
  page: keyof typeof placements;
}) {
  const [white, yellow] = bubbles;
  const place = placements[page];
  return (
    <div className="flex flex-wrap items-start gap-4 min-[1360px]:contents">
      <p className={`${bubbleClasses} bg-paper text-ink ${place.white}`}>
        <strong className="font-semibold text-ink-heading">{white.title}</strong>
        {white.text}
      </p>
      <p className={`${bubbleClasses} bg-card-yellow text-on-card ${place.yellow}`}>
        <strong className="font-semibold">{yellow.title}</strong>
        {yellow.text}
      </p>
    </div>
  );
}
