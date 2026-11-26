# Cafe Queue — UI/UX Design Brief

> Use this brief as a prompt for an AI design tool (e.g., Galileo AI, Uizard, v0, Figma AI) to generate an attractive visual redesign of the Cafe Queue product.

## 1. Product Overview

**Cafe Queue** is a virtual queue management system. Cafe owners manage a live waitlist from a phone app; customers join the queue by scanning a QR code and track their place from their own phone — no app install required for customers.

Two distinct audiences, two very different contexts:
- **Cafe owners / staff** — busy, at the counter, need fast and glanceable actions on a phone screen.
- **Customers** — casual, one-time-per-visit, on mobile web, often checking their phone on the go while they wait.

## 2. Current Visual Identity (evolve, don't discard)

- **Palette**: Brown `#6F4E37` (primary), Brown Dark `#4E3728`, Brown Lite `#F5EDE6` (background), Amber `#E8A045` (accent), plus status colors — orange (waiting), gold (next), green (called/success/seated), blue (seated), grey (cancelled/skipped/no-show).
- **System**: Material Design 3, `ColorScheme.fromSeed(brown)`, 12–20px border radii, soft brown-tinted shadows, card-based layouts.
- The coffee-shop warmth is the right emotional direction. **Please elevate and modernize this — don't replace it.** Think richer gradients, better depth/elevation, refined type hierarchy, micro-interactions, and more breathing room, all while keeping the brown/amber identity recognizable.

## 3. New Brand Asset: Logo

The app currently has **no real logo** — just a generic placeholder icon. Please design a distinctive **logo mark** for "Cafe Queue":
- Must work both as a small square **app icon** and as a larger **animated splash lockup** (mark + wordmark together)
- Warm and coffee-themed, but modern — avoid generic coffee-cup clipart. Consider abstract marks that suggest **queueing/flow/position** (e.g., a stylized steam swirl that doubles as a number/position motif, or a cup-and-arc shape implying both coffee and a queue indicator)
- Must read clearly at very small sizes (status bar / app icon) and scale gracefully for splash and loading animations
- Deliver in a vector/SVG-friendly form with a limited color count matching the brown/amber palette, so it can be ported into a Flutter app

## 4. Branded Motion: Splash Screen & Loading States

Two specific animation moments to design — both should replace generic, "stock" behavior with something that reinforces the brand:

- **App launch (splash screen)**: the logo mark animates in (e.g., draws on, scales/fades up), followed by the "Cafe Queue" wordmark — a short, polished brand-intro sequence (~1–2 seconds).
- **Loading states throughout the app**: replace the generic spinning circular loader (currently shown when switching tabs or fetching data on screens like Dashboard and Today's Queue) with a **branded loading animation built around the logo mark** — e.g., a subtle pulse, rotation, or fill animation on the mark itself.

Both should be simple enough to implement with standard Flutter animation tools (`AnimatedOpacity` / `AnimationController`, or a Lottie/JSON export). Please describe the animation in concrete terms (timing, easing, what moves/fades/scales) or provide a Lottie/JSON export so it can be reproduced faithfully.

## 5. Typography Direction

The app currently uses plain system fonts (Roboto / Segoe UI / system-ui) with no real personality. Please recommend a **font pairing**:
- A distinctive **display/heading typeface** with character — for screen titles, the big hero queue-number, and stat numbers. Something warm that suits a specialty-coffee brand (e.g., a humanist serif or rounded display sans), legible at large sizes.
- A clean, highly legible **body/UI typeface** for everything else (labels, buttons, lists) — should pair well with the display face and stay crisp at small sizes on mobile.

Please name **specific font families available on Google Fonts** (or similarly free/open licensing), not just describe a vibe — they need to be droppable into Flutter via the `google_fonts` package and into the web pages via a simple `<link>` import.

## 6. Screens to Redesign — Owner App (Flutter, Material 3, mobile portrait)

- **Splash & Auth (login/register)** — first impression; should feel premium and welcoming, and is where the new animated logo intro lives
- **Dashboard** — stats grid (Waiting / Next / Called / Seated counts), next-customer preview, quick actions; needs strong visual hierarchy so the most important number is glanceable in under a second
- **Today's Queue** — filterable live list (Active / All / Waiting / Next / Called / Seated / Cancelled) with inline action buttons (Call / Seat / No-show / Cancel); needs clear status differentiation, comfortable tap targets, and a sense of "live" motion (the list auto-refreshes every few seconds)
- **Queue entry detail** — single customer record with status timeline and actions
- **Add customer** — manual queue-entry form
- **Settings** — toggles and preferences (queue on/off, notification channel picker, average-wait-time slider)
- **Profile** — cafe identity (name, logo, contact info)
- **QR code screen** — effectively the cafe's digital storefront signage (what customers see when they scan to join); should feel inviting and on-brand

## 7. Pages to Redesign — Customer Web (mobile-first, card max-width ~440px)

- **Join page** — phone / party-size / name form with a party-size +/- stepper. This is the customer's *first digital impression* of the cafe — it should feel inviting, fast, and trustworthy (they're handing over their phone number).
- **Tracking page** — live position tracker: hero queue number, animated status badge progressing waiting → next → called → seated, "people ahead" / ETA stats. Customers check this repeatedly while they wait, so it should feel reassuring and satisfying — a great place for delightful motion / progress visualization.
- **Shared layout** — cafe header with logo, consistent footer branding across both pages.

## 8. Design Direction Summary

- **Mood**: warm, modern, specialty/third-wave coffee-shop branding — not generic corporate, not childish
- **Elevate**: typography hierarchy (with the new font pairing), richer use of the brown/amber palette via gradient/depth, refined spacing and rhythm, subtle motion for state changes (queue number updates, status progression, the new branded loaders)
- **Keep**: the brown/amber coffee identity, Material 3 component patterns (so it stays buildable in Flutter), card-based structure, status color-coding logic
- **Respect these constraints**: mobile-first/portrait layouts, large tap targets for busy staff, fast glanceability of key numbers (queue position, wait time, counts), accessible contrast on status badges

## 9. What to Ask the AI Tool to Deliver

1. A **logo mark + wordmark** (app icon and splash lockup) — see section 3
2. An **animation spec** for the splash intro and branded loading state — see section 4 (motion description, or a Lottie/JSON export)
3. **Two specific font family recommendations** (display + body) — see section 5
4. High-fidelity mockups for the four highest-impact screens: **Dashboard, Today's Queue, Join page, Tracking page**
5. A refined **color palette + type scale** that builds on (not replaces) the brown/amber identity
6. A **component style guide** — buttons, status chips/badges, cards, stat tiles — so the new look stays consistent across the rest of the app
