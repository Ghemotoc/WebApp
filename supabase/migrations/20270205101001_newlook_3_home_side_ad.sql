/*
 * Migration: Home's side-column advert (NEWLOOK-3, board A01 of the website new look, approved by
 * Robert on 4 Dec 2026, 19:39 UTC).
 *
 * What it adds: one row in ad_slots. home_side (page home, position 2, a side box), which the Home
 * page draws in its right column under Continue reading (desktop only, as every side box). Home
 * already has home_wide in position 1 (20270205100446), so it stays at two slots a page (decided
 * 17 Oct 2026, 11:53). page_ads() fills it like every other slot: a booked sponsor first, then the
 * ad network where it is on, else a house ad; only signed-in members see it (G7e), and Home is
 * only for members. The board draws a 300×100 box; side_box is the format the site has for the
 * side column, so the slot uses it (docs/board-fixes.md).
 * Where staff change it: Sponsors › Placements in the admin site, which lists every row of
 * ad_slots, turns a slot off and books it (S1-E12-05).
 * Who reads it: src/features/ads/ (PageAdSlot pageKey="home" position={2}).
 */
insert into public.ad_slots (slot_key, page_key, position, format) values
  ('home_side', 'home', 2, 'side_box')
on conflict (slot_key) do nothing;
