# Writing timer

A countdown or a stopwatch in the chapter editor, with an optional word target (story S1-E3-30,
boards D29 to D32; Robert, 31 Dec 2026). Nothing about time shows until a writer opens it, and
nothing is saved: closing the page ends the timer.

- `components/WritingTimerProvider.tsx` keeps the timer above the chapter, so it goes on from
  chapter to chapter, and tells a screen reader about the start and the end.
- `components/TimerButton.tsx` is "Timer" on the formatting bar, after History. It opens
  `TimerPanel` in `TimerPopover` (from 1024 px) or in a `Sheet` (below).
- `components/TimerRow.tsx` shows the time, the words and the buttons over the text.
- `hooks/useWritingTimer.ts` is the timer itself; `lib/timerClock.ts` works out every time from the
  computer's clock, and `lib/timedWords.ts` counts the words added since Start.
- `hooks/useTimedWords.ts` is called by `ChapterEditorPage` with the words on the page.

Texts: `src/locales/<language>/writingTimer.json`, loaded with the editor.
