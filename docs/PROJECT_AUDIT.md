# Project audit · 1 December 2026

## Starting point

The root is an existing Flutter application with Android, iOS, Linux, macOS, Windows and web runners. The only application code was the stock counter in `lib/main.dart`. The single widget test incremented it. The pubspec required Dart ^3.13.3 and declared Cupertino icons, Flutter Test and Flutter Lints. The directory had no Git metadata, server, database migrations, admin app, localisation resources, content catalogue or source registry.

## Design review

The original brief and the Design folder were removed after the first release work. They remain in Git history at commit `0d10a4c`.

| Reference in Design/ | What it establishes | Implementation consequence |
| --- | --- | --- |
| sheba_bd_frontend.html | Six views, five primary destinations, a nested detail view, service search, category chips, and text/voice modes. Breakpoints at 650, 900 and 1150 CSS pixels. | Preserve the navigation hierarchy. Combine search and filters, preserve back navigation and pass the selected service to chat. |
| sheba_bd_mobile_preview.png · 390 × 1654 | Compact language switch, blue discovery card, mint voice card, six service tiles and central microphone destination. Guides, videos and updates follow. | Keep discovery and voice within easy reach. Support wrapping and larger text instead of shrinking Bengali labels. |
| sheba_bd_preview.png · 1440 × 1000 | Desktop **E-Passport detail**, with left sidebar, banner, horizontal tabs, contextual assistant and official portal. | Show review date and source beside content. Keep the selected service when opening either assistant mode. |
| sheba_bd_voice_preview.png · 1440 × 1000 | Text/voice switch, central microphone, recording status and transcript area. | Request consent at point of use and let the guest edit the transcript before sending. |

The reference English switch changes styling and shows a toast. Replies and citations are canned. Unavailable browser recognition can produce a sample transcript. Saved items and tutorial cards are examples. These interactions establish layout only. The six service categories are suitable catalogue entries. Procedures, fees, verification dates and channel classifications require separate evidence and review.

Use NirdeshLink as the wordmark, AI as a small suffix, Nirdesh AI for chat, Talk to Nirdesh for voice and Nirdesh Learn for tutorials. Preserve the platform configuration.

## Environment and dependencies

Windows with Node 22.14.0, npm 10.9.2, Python 3.13.1 and Git installed. The SDK cache reports Flutter 3.50.1 and Dart 3.14.0. Existing package metadata records Flutter 3.47.4. Docker, psql and the Supabase CLI were absent from PATH. No project credentials for a database, hosted model, speech service or YouTube Data API were found in the checked configuration. Release publication requires an authorised human reviewer, device testing and deployment credentials. No existing user data or production content was identified.
