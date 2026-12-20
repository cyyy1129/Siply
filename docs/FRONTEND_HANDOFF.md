# Siply frontend handoff

## Feature coverage

| Area | Frontend behaviour | Integration status |
|---|---|---|
| Splash | Animated drop falls, ripples and reveals original Siply mascot; no progress bar | Local animation |
| Auth | Sign-in, registration, reset confirmation, simulated Google and guest | Authentication intentionally mocked; no real credentials or emails |
| Onboarding | 8 steps; optional private details, manual goal, cup selection and completion | Local preferences |
| Hydration goal | Custom mL or L; editable; fasting target separate | Local state; no AI endpoint |
| Intake logging | Presets, custom amount, date/time, validation, edit and confirmed delete | Local CRUD for demo |
| Progress | Animated cup or tumbler, total/goal, remaining amount, goal achieved state; reset by wake time | Local calculations; old records retained |
| History | Day/Week/Month, date navigation, calendar, charts and record list | Local aggregation |
| Streaks | Daily check-in after at least one recorded entry; current and longest streaks; locked/earned achievements | Local logic |
| Reminders | Toggle, interval, active hours, schedule display and in-app preview | No device notification permissions or background jobs |
| Fasting | User-controlled custom mode and date-limited Ramadan toggle; separate goal; paused reminders and new logging during fasting; history retained | Manual date/time configuration; no live calendar API |
| Locator | Search, mock map and station detail | Illustrative data only, no geolocation |
| Profile | Current-week summary, chart and streak activity | Local state |
| Settings | Personal info, account, goals, routine, reminder preferences, language, fasting, cup, privacy, premium, about, logout | Local state / previews |
| Premium | Free cup/tumbler; demo switch enables cosmetic designs and colour controls | No payment or verified entitlement |
| Language | Navigation and common UI labels in English, BM, Chinese; native date/time picker locale | Some detailed screen copy is English |
| Privacy | Local preview data can be deleted; no passwords stored, no public sharing | Demo only; not production authentication or encrypted storage |

## Teammate integration points

- Ahmad: replace the simulated session methods in controller.dart and AuthPage with real authentication. Replace local SharedPreferences record persistence with the agreed database. Keep the profile and water-entry models consistent with the team's schema.
- Sanjay: connect native local notification scheduling to saved reminder options; handle permissions and fasting windows. Replace demo reminder preview with actual inbox/status as appropriate. Implement geolocation/maps only if planned.
- ZX: use theme.dart and the UI modules as the source of truth for frontend. Keep the root navigation stable. Build UI screenshots from the running Android app once integrated.
- AI: implement recommendation as optional, consent-based and clearly distinguished from a manual target; do not ship API secrets in the Flutter client.
- Production premium: verify entitlement in backend; the preview toggle is only for evaluating the design.

## Manual acceptance checklist (not executed yet)

1. Splash displays falling drop, ripple and mascot; moves to login without loading bar.
2. Guest or demo account can open onboarding; returning completed preview bypasses setup.
3. All eight steps support Next, Back and Skip; invalid numerical values are rejected.
4. Select either free cup or tumbler; verify premium designs are locked.
5. Set a goal, add 250 mL, add 500 mL; observe cup and total update.
6. Edit an intake, verify total; cancel and confirm deletion separately.
7. Test a backdated entry and wake-day boundary; confirm history remains intact.
8. Switch Day/Week/Month and calendar dates; check charts and record lists.
9. Check in after logging water; recheck cannot duplicate.
10. Open Settings and Notifications from each main tab and from a subpage; back should return to the subpage.
11. Check seasonal mode dates (test range contains today), custom fasting window, goal changes and paused logging. User can disable mode at any time.
12. Search mock stations, open station details and return.
13. Toggle premium preview, select premium cup, change colour, then return to free; premium-only design resets.
14. Set reminder preferences, send in-app reminder preview; no system notification expected.
15. Switch language and check navigation + date/time picker labels.
16. Restart the app; verify preferences and entries persist.
17. Delete local profile data; check it returns to login and data is cleared.
18. Test small Android screens, landscape, larger fonts, keyboard visibility and contrast.
19. Run flutter analyze / flutter test; resolve all actual build issues.
20. Build APK and install on a physical Android device.

## Known limits

This source intentionally does not connect Firebase, cloud databases, AI, real payments, exact Ramadan dates, location permission, or OS-level scheduling. Its local auth is not secure and is for demonstrations only. The wireframe includes placeholder images; this implementation replaces them with original coloured artwork and Flutter Material icons. A subset of wireframes were retrieved visually; other pages follow the agreed screen names and requirements because the Figma reader was rate-limited.
