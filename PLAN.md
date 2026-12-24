# Room Reset: Version 1 Plan

Status: **draft, waiting for owner approval.** No app code until this is approved.

"Room Reset" is a placeholder name. The owner checks App Store availability before we use it anywhere public.

---

## 1. What we are building

You take a photo of a messy room. The app gives you five small jobs. A 10-minute timer runs while you tick them off. You take an "after" photo, see before and after side by side, and your streak grows.

Everything runs on the phone. There are no accounts, no server and no cloud sync. Photos never leave the phone unless the user shares one.

---

## 2. Screens

Each screen has one main action, shown as a large button near the bottom where a thumb can reach it.

| # | Screen | Main action | What's on it |
|---|--------|-------------|--------------|
| 1 | **Welcome** (first launch only) | "Start" | Three short lines explaining the idea, plus a privacy line: "Your photos stay on your phone." |
| 2 | **Home** | "Reset a room" | Today's suggested room, the current streak, and the last before/after pair if there is one. Small links to History and Settings. |
| 3 | **Capture** | "Take photo" | The system camera, with "Choose from Photos" as a second option. |
| 4 | **Room type** (no-AI phones only, or if AI fails) | Pick a room | Big tiles: Kitchen, Bedroom, Bathroom, Living room, Desk, Garage, Entryway, Laundry. |
| 5 | **Getting jobs** | none (it waits) | The user's photo with a calm "Finding five quick jobs…" message. If it takes too long, it falls back to the checklist on its own. |
| 6 | **Jobs + timer** | Tick the next job | The photo, five jobs, and the 10-minute timer. Each tick gets a haptic and a small motion. A "Swap this job" option sits on each job. |
| 7 | **After photo** | "Take after photo" | Shows when all five are done or the timer ends. "Skip" is allowed. |
| 8 | **Result** | "Done" | Before and after side by side, jobs done, time taken, and the streak. "Share" makes one combined image and opens the share sheet. |
| 9 | **History** | Open a past reset | A grid of past before/after pairs with dates. Swipe to delete. |
| 10 | **Paywall** | "Continue" (subscribe) | Shown when free resets run out, and from Settings. Clear prices, restore purchases, and links to the terms and the privacy policy. |
| 11 | **Settings** | none | Daily reminder on/off and time, subscription status and restore, "Delete all photos and history", terms, privacy, and contact. |

**Design direction (revised December 23, 2026):** the first two Jobs styles (warm cards with serif type and terracotta) were rejected as looking AI-generated. The design is now **native iOS 27**:

- The user's photo runs edge to edge at the top of the screen. The controls (End, timer) float over it in Liquid Glass.
- Jobs are a plain checklist in the style of Reminders. Tap a row to tick it, and swipe it to swap the job.
- One Liquid Glass button at the bottom for the main action, shown only when it's needed.

**Look and feel**
- System font (SF Pro), system backgrounds, native List, toolbars, dialogs and Liquid Glass controls. No custom cards or decorative backgrounds.
- Light and dark mode, Dynamic Type up to the largest sizes, and full VoiceOver labels.
- One accent color, a deep green (#1A7F50), used only for ticks, progress and the main button.
- No gradients, glowing cards, emoji used as icons, or stock illustrations. Icons are SF Symbols. The user's photos are the only pictures.
- Short, calm, kind wording. No shaming, no exclamation-mark hype, and no comments on how messy the room is.
- Every row and button is at least 56 points tall (Apple's minimum is 44). People will use this with wet or full hands.
- Reusable pieces (paywall, design tokens) go in their own folder so later apps can copy them.

---

## 3. Data model

There is no large database. A small local SwiftData store holds history, with cloud sync turned off. Photos are saved as JPEG files in the app's private folder, and the store only keeps their file names.

| Thing | Fields | Notes |
|-------|--------|-------|
| **Reset** | id, date started, date finished, room type, before-photo file, after-photo file (optional), jobs, seconds used, source (AI or checklist) | One per room reset. |
| **Job** | text, done (yes/no), order | Always 5 per reset. |
| **RoomType** | fixed list in code (kitchen, bedroom, …) | Not stored. It's part of the app. |
| **Checklist** | built into the app: about 15–25 jobs per room type | Written once. The app picks 5 and rotates them so repeats are rare. |
| **Settings** | reminder on/off, reminder time, onboarding seen | Stored in simple app preferences. |
| **Free resets used** | a count | Stored on the device. If the app is reinstalled the count may reset. That's accepted for version 1, since there's no server. |

**Streak rule:** the number of calendar days in a row with at least one finished reset. Missing a day resets it to zero, using the user's local time zone.

**Tomorrow's room:** the app suggests the room type that was reset least recently, or one not tried yet.

---

## 4. How jobs are made from a photo

**Checked in Apple's documentation, December 2026:**
- Foundation Models accepts images in a prompt through `Attachment` (from a `CGImage`, an image file URL, and so on). The framework handles scaling.
- The on-device model (`SystemLanguageModel`) runs on iPhone 15 Pro and later, with the right language and region and enough free storage. The iPhone Air, the 17 Pro and later get the larger "Core Advanced" model on iOS 27. Apple's docs say all of these models understand images.
- The app checks `SystemLanguageModel.default.availability` every time, and handles each case: `available`, `deviceNotEligible`, `appleIntelligenceNotEnabled` and `modelNotReady`. On iOS 27, Apple Intelligence is on by default.
- The app targets iOS 27 as its minimum. Before coding phase 3, I'll confirm that `Attachment` (image input) works with the on-device model on iOS 27.

**Steps**
1. The user takes or picks a photo. It's saved to the app's private folder.
2. If the on-device model is available, the app sends the photo plus fixed instructions to it. The answer comes back in a set structure (`@Generable`):
   - the room type (from our fixed list)
   - exactly 5 jobs, each one short sentence of up to about 8 words, starting with a verb ("Put the cups in the sink").
3. The instructions tell the model:
   - Only small, physical jobs that take one or two minutes.
   - Never suggest mixing cleaning products, using strong chemicals, moving or lifting heavy furniture, or touching sockets, cables, wiring or appliances' insides.
   - Never mention people, faces, documents, screens, mail, medicine or other private items. Talk only about everyday objects and surfaces.
   - Never judge the room or the user.
4. **Safety check after the model answers:** the app scans every job against a built-in list of blocked words and topics (bleach, ammonia, mix, outlet, wire, lift, couch, sofa, ladder, and so on). It also rejects jobs that are too long or empty. Any rejected job is swapped for a job from the built-in checklist for that room type, so the user always gets five safe jobs.
5. **Off-device check:** the PCC entitlement is optional, so version 1 does **not** use Private Cloud Compute. Photos never leave the phone. If we want PCC later, I'll ask you first, because it sends the photo to Apple's servers, even though those are private.
6. A time limit (about 15 seconds) and any error fall back to the room-type picker and the checklist. The user sees "Let's use a quick list instead", never an error code.
7. "Swap this job" pulls a replacement from the checklist, so it never needs another AI call.

---

## 5. The no-AI fallback

This is a complete path, not a lesser one. It's used on every phone without Apple Intelligence, and any time the AI step fails.

- After the photo, the user picks the room type from big tiles (screen 4).
- The app picks 5 jobs from that room's built-in checklist. It mixes easy wins first (for example, "Throw away any rubbish you can see") with a few specific ones, and avoids jobs used in the last few resets.
- The rest of the flow is the same: timer, ticks, after photo, before/after, streak.
- The checklists are written once (8 room types × about 20 jobs) and reviewed by the owner. Nothing needs updating after launch.
- The UI tests run the whole app on this path, so it's always tested.

---

## 6. Paywall

- **Free:** 3 room resets. A reset counts when the user starts the timer.
- **Paid:** $4.99 per month or $29.99 per year, as StoreKit auto-renewing subscriptions in one subscription group.
- The paywall uses Apple's `SubscriptionStoreView` with:
  - prices and renewal periods shown clearly (from the App Store, never hard-coded)
  - a "Restore Purchases" button, also in Settings
  - links to the terms of use and the privacy policy (both needed for App Store review)
  - a close button. The user can still see their history when they're not subscribed.
- Subscription status comes from StoreKit's current entitlements when the app starts and whenever it changes. There's no server and no receipt checking of our own.
- No trial in version 1, unless you want one. It's easy to add in App Store Connect later.
- The paywall code lives in its own folder so later apps can reuse it.
- **Owner tasks:** set up the subscriptions in App Store Connect under your wife's account, and host simple terms and privacy pages (for example, a free GitHub Pages site).

---

## 7. Daily reminder and the timer

- **Reminder:** one local notification a day at a time the user chooses, with wording like "Got 10 minutes? Your entryway is up next." Permission is asked only when the user turns it on, never at first launch. It's skipped on days the user has already done a reset.
- **Timer:** it stores the end time rather than counting down, so it stays correct if the phone locks or the app goes to the background. A local notification fires when the 10 minutes are up, if notifications are allowed. When time runs out, the user can finish anyway. The timer is a nudge, not a test.

---

## 8. Testing

| What | How |
|------|-----|
| Streak, free-reset limit, checklist picking (always 5, no recent repeats), safety filter, timer maths | Unit tests with Swift Testing |
| Main flow on the no-AI path: photo → room → jobs → ticks → after → result | UI tests with XCUIAutomation, using a sample photo instead of the camera |
| Subscriptions: buy, renew, expire, cancel, restore | A StoreKit configuration file in Xcode, then the StoreKit sandbox on a real iPhone |
| **Photo to jobs quality** | At least 20 real messy-room photos across different rooms, on a supported iPhone. For each one we record whether the 5 jobs were useful, whether any were unsafe or off-topic, and how long it took. The goal is at least 16 out of 20 useful and 0 unsafe. The results go in `PHOTO-TESTS.md`. |
| Accessibility | Largest text sizes, VoiceOver through the whole flow, color contrast in light and dark mode, using Xcode's accessibility audit |
| Real device | Camera, haptics and notifications tested on a real iPhone, not only the simulator |

---

## 9. Build phases

I stop after each phase, show what works, and wait for your approval.

| Phase | What gets done | You check |
|-------|----------------|-----------|
| **1. Setup** | Set the minimum iOS version to 27. Rename the project and bundle ID. Set the signing team to your wife's account (she signs in to Xcode herself). Add a `.gitignore` with no keys or certificates. Put the project in a private GitHub repo (you create it). Get it running on a real iPhone. | The app launches on the iPhone. |
| *(before phase 2)* | **Owner task:** install "Clean Your Room: ADHD Cleaning" and "dubbii". Note whether either turns a photo into jobs and how well. | Decide whether we need a different angle. |
| **2. Main flow, no AI** | Two Jobs screen styles as previews (you pick one). Then Home → Capture → Room type → Jobs + timer → After → Result, using built-in checklists. Design colors and fonts. | You run the full flow on the iPhone. |
| **3. Photo to jobs** | Foundation Models with image input, availability checks, safety filter, time limit and fallback. The 20-photo test with results recorded. | The test results, and the flow on both a supported and an unsupported phone. |
| **4. Keep it going** | Before/after share image, History, streak, tomorrow's room, daily reminder, Settings, "Delete all". | A week of use on your phone. |
| **5. Paywall** | Subscriptions, paywall, restore, free limit. StoreKit file and sandbox testing. | Buy, restore and expire in the sandbox. |
| **6. Release** | App icon, App Store screenshots and text, privacy labels ("Data not collected"), TestFlight with 10–20 people outside the family, then App Store submission. | Tester feedback, then submit. |

---

## 9a. Added after the GitHub skills review (December 23, 2026)

Things the plan was missing, found while reading the skill repos and checked against Apple's docs where possible.

**App Store review**
- Subscriptions must offer ongoing value (guideline 3.1.2). Ours is unlimited resets, history and the streak. The paywall states this plainly.
- Add a "Manage subscription" button in Settings (`manageSubscriptionsSheet`), next to Restore.
- Add a privacy manifest (`PrivacyInfo.xcprivacy`): no tracking, and UserDefaults with reason CA92.1.
- Add a camera usage string (`NSCameraUsageDescription`). The Photos picker needs no permission. If we ever save to Photos, add `NSPhotoLibraryAddUsageDescription`.
- Link the privacy policy both in the app and in App Store Connect. Fill in the age rating questionnaire, and add a launch screen.

**Photo to jobs (phase 3)**
- Before sending the image, check that the model supports vision and the user's language.
- Handle each model error calmly, falling back to the checklist: guardrail, refusal, context too long, assets unavailable, too many requests, and parsing errors.
- Keep one model session and prewarm it while the camera is open. Downscale the photo first, and cancel the request after 15 seconds.

**Reminder and streak**
- Schedule one-off reminders for the next 7 days instead of one repeating reminder, so days with a finished reset can be skipped. Reschedule whenever the app opens.
- Reminder wording is about the room, never about losing the streak.
- Streak days use the start of day in the local calendar.

**Subscriptions (phase 5)**
- Listen to `Transaction.updates` from launch, verify each transaction and call `finish()` on it.
- Treat grace period and billing retry as still subscribed.
- Restore uses `AppStore.sync()`.

**Storage (phase 4)**
- SwiftData with a versioned schema from day one.
- Deleting a reset also deletes its JPEG files. Only file names are stored, never full paths.

**Product ideas (not committed)**
- First launch goes straight into the first reset, with no long tour.
- Ask for a rating (`requestReview`) once, after the first before/after.
- Optional "rest day" so one missed day doesn't break the streak.
- The share image is the before/after pair with a small app name, no stickers.
- App Store keyword ideas: declutter, tidy, chores, ADHD, cleaning, routine, timer. The first screenshot is a before/after pair.

**UI rules adopted**
- Liquid Glass only on floating controls (toolbar, bottom button), never on list rows or cards.
- Respect Reduce Motion, and check Increase Contrast, Reduce Transparency and the largest text sizes on every screen.

---

## 10. Out of scope for version 1

Accounts, cloud sync, social feed, family sharing, Apple Watch, a cleaning products shop, Private Cloud Compute, and the later apps (Guess Our Year, My Drawing's Story, Find It!, TableBeat).

---

## 11. Decisions made

- **Bundle ID for development: `com.ideatoapps.roomreset.dev`**, signed with the owner's personal team (December 23, 2026). Before release, switch to the wife's team with a new release bundle ID that she registers, so the IDs don't conflict.
- **iPhone and iPad only** (December 23, 2026). Mac and Vision Pro were removed from the target so the app can use the camera and UIKit directly.
- **Testing without a camera:** in debug builds only, launching with `-useSamplePhoto` makes "Take Photo" use the bundled sample photo. Used by the simulator checks and, later, the UI tests. It isn't in release builds.
- **Photo to jobs (phase 3, December 23, 2026):** built with `SystemLanguageModel` only (on device, no Private Cloud Compute).
  - The app uses the photo step only when the model is available, can read images (`.vision`) and supports the language.
  - It prewarms the model while the camera is open.
  - After 15 seconds, or on any error, it falls back to the room picker with "Let's use a quick list instead."
  - Every suggested job goes through `JobSafety`, and anything unsafe is replaced from the checklist.
  - The simulator on this Mac (macOS 26.6) can't read images (missing model files), so photo quality must be tested on an iPhone. See PHOTO-TESTS.md.
  - The debug flag `-forceChecklist` forces the no-AI path.
- **Minimum iOS version: iOS 27** (owner, December 23, 2026). There's one code path and no checks for older iOS versions. iPhones that run iOS 27 but don't support Apple Intelligence get the full checklist path.
- **History, streak and reminder (phase 4, December 23, 2026):**
  - Resets are saved in a local SwiftData store with a versioned schema (`SchemaV1`) and a migration plan. CloudKit sync is off.
  - Photos are JPEG files in Application Support, with complete file protection. The folder is excluded from iCloud Backup, so photos stay on this iPhone only. Deleting a reset deletes its photos.
  - The streak counts days in a row with at least one reset. Today doesn't break the streak until it's over.
  - "Up next" is the room not reset for the longest (rooms never tried come first).
  - The daily reminder is off by default. Permission is asked only when the user turns it on.
    - It is scheduled as one-off notifications for the next 7 days, topped up every time the app opens.
    - If a reset is already done today, today's reminder is skipped.
  - The time-up notification fires only if permission was already given.
  - Settings has "Delete All Photos and History".
  - The debug flag `-inMemoryStore` starts with empty, unsaved history (for UI tests).
- **Paywall (phase 5, December 23, 2026):**
  - Two auto-renewing subscriptions in one group, "Room Reset Plus":
    - `com.ideatoapps.roomreset.plus.yearly` at $29.99
    - `com.ideatoapps.roomreset.plus.monthly` at $4.99
    - App Store Connect must use these exact IDs.
  - Uses Apple's `SubscriptionStoreView`, loaded by product ID so the subscription group ID isn't needed.
  - Status comes from `Transaction.currentEntitlements` at launch and from `Transaction.updates` while the app runs.
  - The reusable parts are in `MyApp/Paywall/`. The app-specific setup (IDs, links, the free limit of 3) is in `App/Plans.swift`.
  - **Free resets:** a reset counts when its timer starts, even if it's ended early. The count is kept apart from History, so deleting history doesn't give resets back. Reinstalling the app does reset it (no server in version 1).
  - **Out of free resets:** Home replaces the photo buttons with "See Plans". History and Settings still work.
  - **Settings:** shows the free resets left or "Active", See Plans or Manage Subscription, and Restore Purchases, plus links to the Terms of Use and the Privacy Policy.
  - **Terms of Use:** Apple's standard licence agreement. **Owner task:** host the privacy policy at the URL in `Plans.swift`, or give us another URL.
  - **Testing:** `RoomReset.storekit` (local StoreKit testing) is attached to the shared MyApp scheme. In debug builds, launching with `-resetFreeUses` gives the 3 free resets back. To undo a test purchase, use Xcode › Debug › StoreKit › Manage Transactions.
- **Photo check on the result screen (owner, December 23, 2026):**
  - When there's an after photo, the on-device model compares the before and after photos and marks each job "Looks done", "Not done yet" or "Can't tell from the photo". Above the list: "3 of 5 look done in your after photo".
  - The owner chose per-job checking over a praise-only note.
  - The wording stays neutral (never "you didn't"). The model is told to answer "can't tell" unless it's sure, because jobs like wiping don't show in a photo.
  - The user's own ticks still count as "Jobs ticked". The check sits alongside them and doesn't change the score, the streak or History.
  - Other messages, instead of the list:
    - Different spots: "These photos look like different spots…"
    - No Apple Intelligence: "Checking jobs from photos needs Apple Intelligence on this iPhone."
    - Failed or slow (over 25 seconds): "Couldn't check the photos this time."
  - Runs on the device only. The check isn't saved to History yet.
- **My Rooms and tap-to-start Up next (owner, December 23, 2026):**
  - Settings › My Rooms lets the user tick the rooms they have. At least one stays ticked; all 8 by default.
  - "Up next" and the daily reminder only suggest ticked rooms.
  - Tapping Up next starts a reset for that room: photo first, then jobs. The room picker is skipped.
  - With AI, the jobs come from the photo, but the chosen room wins over the model's guess. Without AI, or if the AI step fails, the room's checklist is used.
- **Always confirm the room (owner, December 23, 2026):**
  - With Apple Intelligence, "Take Photo" now always shows "Which room is this?". The room guessed from the photo is filled in green with a check mark.
  - Tapping any room continues with the jobs from the photo.
  - Resets started from Up next skip this screen, because the room is already chosen.
- **Weekly plan, plan streak and reports (owner, December 23, 2026):**
  - Home › Plan Your Week (or Settings › Weekly Plan): for each weekday, the user picks which of My Rooms to reset. Days with no rooms are rest days.
  - Home shows a "Today" section with each planned room. Tap a room to start a reset for it; done rooms show a check.
  - **Reminders:** with a plan, they come only on planned days and name the rooms still to do today ("Today's plan: kitchen and desk. Got 10 minutes?"). Without a plan, the daily "Up next" reminder stays as before.
  - **Streak:** with a plan, it counts planned days where every planned room was reset. Rest days don't break it, and today doesn't break it until the day is over. Without a plan, it's the daily streak as before.
  - **Plan history:** editing the plan doesn't rewrite the past. Each change is kept from the day it was made, and days before the first plan show as "Before your plan".
  - **Reports** (chart button on Home) show any week or month:
    - "X of Y planned resets done", planned days fully done, and extra resets.
    - A bar chart of Done / Not done by day, then per-room and per-day lists.
    - A Share button that shares a text summary only, no photos.
  - Wording stays neutral: "Not done", never "missed".
- **App icon (owner, December 24, 2026):** "messy → tidy" (B3). Scattered pieces on a darker left half become a neat stack on a lighter right half, on Room Reset green. Chosen after comparing the top cleaning apps' icons (houses, hearts, sparkles, brooms, light blue). Source and notes are in `Design/AppIcon/`.
- **Release prep (December 24, 2026):**
  - Unit tests (Swift Testing, `MyAppTests` target, 71 tests) cover:
    - the daily and plan streak, reports and plan history
    - Up next
    - checklist picking, the job safety filter and My Rooms
  - The tests found a filter bug: "pill" blocked "pillows". Short words like this are now matched as whole words only.
  - `RELEASE.md` has:
    - the release checklist for the owner's account
    - the App Store listing text and review notes
    - the privacy label answers ("Data Not Collected")
    - the screenshot list
  - `docs/privacy.md` is the privacy policy, for GitHub Pages.
