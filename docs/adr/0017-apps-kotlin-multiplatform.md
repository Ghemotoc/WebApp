# ADR 0017: Every app is Kotlin Multiplatform, generated from the website's sources

- **Date:** 1 December 2026 (building started 16 December 2026)
- **Status:** Decided by Robert (1 Dec 2026, APPS thread; go to build, 16 Dec 2026). Replaces the Tauri 2 desktop route and the Capacitor recommendation (architecture 1.3 and 1.5; open question 12).

## Context
March 2027 became the full public launch, with the iPhone, iPad and Android apps in the stores by then (Robert, 1 Dec 2026). Robert wants every app to feel native, with Apple's own tab bar and navigation (Liquid Glass) on iPhone and iPad and separate tablet layouts in both orientations. The earlier route wrapped the web app (Capacitor for phones, Tauri 2 for desktops), which can't give Apple's own navigation and which Apple may reject as a thin web wrapper (guideline 4.2). The comparison with React Native and Expo is in the doc "Apps: Kotlin Multiplatform or React Native" (tab "Comparison and decision").

## Decision
- **Kotlin Multiplatform with Compose Multiplatform** for every app: iPhone and iPad, Android phones and tablets, and later one desktop app for Mac, Windows and Linux. iPhone and iPad get a small SwiftUI shell for Apple's tab bar and navigation; the screens and logic are shared Kotlin.
- **The website stays React** at the repository root; the apps live in `apps/kotlin/` in the same repository.
- **One source of truth.** The database (through the Supabase Kotlin client, supabase-kt), the ro and en locale files, `src/styles/tokens.css` and the brand config are read by the website and generated into Kotlin for the apps. CI fails when the generated files drift (architecture 1.14).
- **Staff stay on the website.** No staff screen, function, text or colour is generated into an app, and staff accounts can't sign in to any app (Robert, 1 Dec 2026).

## Consequences
- The rules about who can see or change what stay in Postgres row-level security, so the apps need no second copy of them; the few rules kept in TypeScript get Kotlin ports tested against shared JSON cases.
- Two languages to maintain (TypeScript and Kotlin), offset by generating every type, text and colour.
- CI gains a Kotlin job, and an iOS build on a macOS runner (not required until it is stable).
- Store accounts are opened in Robert's own name and moved to a company account later, if a company is opened; the apps are built unsigned until then.
- Stories: APPS-0 to APPS-2f (the conversion), then APPS-3 to APPS-9 (milestone 1), in the doc "Apps: Kotlin Multiplatform or React Native".
