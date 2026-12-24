# Room Reset: Release Guide

Everything needed to get version 1.0 onto TestFlight and the App Store. Steps marked **Owner** need the account holder (your wife's Apple Developer account). She signs in herself. Nobody else needs her password.

---

## 1. Release checklist

### In Xcode (she is signed in, Settings › Accounts)
- [ ] MyApp target › Signing & Capabilities: set **Team** to her team. Keep "Automatically manage signing" on.
- [ ] Change the bundle ID from `com.ideatoapps.roomreset.dev` to the final one (suggested `com.ideatoapps.roomreset`). It can't be changed after the first upload.
- [ ] If the bundle ID prefix changes, the subscription IDs in `MyApp/App/Plans.swift` and `RoomReset.storekit` should match the ones made in App Store Connect (step below).
- [ ] Version `1.0`, build `1`. Raise the build number for every upload.
- [ ] Run the unit tests (Product › Test). All should pass.
- [ ] Product › Archive, then Distribute App › App Store Connect › Upload.

### In App Store Connect (**Owner**)
- [ ] Agreements, Tax and Banking: accept the Paid Apps agreement and add bank and tax details. Subscriptions can't be sold without it.
- [ ] Apps › New App: platform iOS, name **Room Reset**, primary language English (U.S.), the bundle ID above, SKU e.g. `roomreset1`.
- [ ] Subscriptions: create a group named **Room Reset Plus** with two auto-renewable subscriptions:

| Reference name | Product ID | Duration | Price | Intro offer |
|---|---|---|---|---|
| Room Reset Plus Yearly | `com.ideatoapps.roomreset.plus.yearly` | 1 year | $29.99 | 1-week free trial (new subscribers) |
| Room Reset Plus Monthly | `com.ideatoapps.roomreset.plus.monthly` | 1 month | $4.99 | none |

  Give each one a display name and description (e.g. "Unlimited resets, streak, history and weekly plan"), and a review screenshot of the paywall.
- [ ] App Privacy: answers in section 4. Privacy Policy URL: section 5.
- [ ] Age rating questionnaire: answer **None / No** to everything → **4+**.
- [ ] Category: Primary **Lifestyle**, secondary **Productivity**.
- [ ] Paste the listing text (section 2) and review notes (section 3).
- [ ] Screenshots (section 6).
- [ ] Add the subscriptions to the version before submitting ("In-App Purchases and Subscriptions" on the version page). The first subscriptions must be reviewed together with the app.

### TestFlight
- [ ] After the upload is processed, add internal testers (family) first.
- [ ] External testing: make a group, add 10–20 people outside the family, fill in "What to Test" (below). The first external build gets a short Beta App Review.
- [ ] Sandbox: buy, restore and cancel with a Sandbox Apple Account (Settings › Developer › Sandbox Apple Account on the iPhone).

**What to Test:** Take a photo of a messy spot and try the five jobs and the 10-minute timer. Take an after photo. Set up a weekly plan and see whether the reminder and Reports make sense. Tell us about any job that felt unsafe, unkind or didn't fit the photo.

### Before submitting
- [ ] Host the privacy policy (section 5) and open the link from the app's Settings to check it works.
- [ ] Decide whether the GitHub repo stays public (CLAUDE.md asked for private).
- [ ] Optional: replace the placeholder icon.
- [ ] Fill in `PHOTO-TESTS.md` with the 20-photo test on a real iPhone.

---

## 2. App Store listing

**Name** (30): `Room Reset`

**Subtitle** (30): `10-minute tidy, one room a day`

**Promotional text** (170):
> Plan which room to reset each day, get a reminder, and see your week at a glance in Reports. Ten minutes, five small jobs, one room at a time.

**Keywords** (100): `declutter,tidy,chores,cleaning,routine,timer,ADHD,habit,before after,organize,home,planner,streak`

**Description:**
> Tidying a whole room can feel like too much. Room Reset makes it ten minutes.
>
> Take a photo of the spot that's bugging you. Room Reset gives you five small, simple jobs for that room, starts a 10-minute timer, and gets out of the way. When you're done, take an after photo and see the difference side by side.
>
> FIVE SMALL JOBS
> On iPhones with Apple Intelligence, the jobs come from your photo, worked out on your iPhone. On other iPhones, you get a short list made for the room you pick. Jobs are always quick and safe: no cleaning chemicals, no heavy lifting, nothing electrical.
>
> TEN MINUTES, THEN STOP
> One timer, one room. Tick jobs off as you go, or finish early. It's fine.
>
> BEFORE AND AFTER
> See your before and after photos together, keep them in History, and share them if you like.
>
> A WEEKLY PLAN
> Pick which rooms to reset on which days. Room Reset reminds you on those days, and rest days never break your streak.
>
> REPORTS
> See any week or month: what you planned, what you did, and every extra reset along the way.
>
> PRIVATE BY DESIGN
> No account, no ads, no tracking. Your photos stay on your iPhone unless you share them.
>
> ROOM RESET PLUS
> Your first 3 resets are free. Room Reset Plus gives you unlimited resets, monthly or yearly. The yearly plan starts with a 1-week free trial for new subscribers. Payment is charged to your Apple Account. Subscriptions renew automatically unless cancelled at least 24 hours before the end of the current period, and can be managed in your Apple Account settings.
>
> Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
> Privacy Policy: https://ideatoapps01-wq.github.io/room-picker/privacy

**Support URL:** a page or email where people can reach you (required). The privacy page can be used until there's a support page, if it has the contact email.

**Copyright:** `2026 <account holder's name or company>`

---

## 3. Notes for App Review

> Room Reset helps people tidy one room in 10 minutes.
>
> No account or sign-in is needed. The first 3 resets are free; after that, a subscription (Room Reset Plus, monthly or yearly) is needed to start new resets. History, streak, Reports and Settings stay available without one. Restore Purchases and Manage Subscription are in Settings.
>
> How to try it: tap "Take Photo" on the home screen, photograph any room or desk, confirm the room, then tick off jobs while the timer runs. Tap "Finish Early", then take or skip an after photo. On devices without Apple Intelligence, the app uses built-in job lists, so the flow is the same.
>
> Photos are processed on device with Apple's Foundation Models framework. Nothing is sent to a server; the app makes no network requests apart from StoreKit.
>
> Camera permission is used only for before and after photos. Notification permission is asked for only when the user turns on reminders.

---

## 4. App Privacy answers (App Store Connect › App Privacy)

- "Do you or your third-party partners collect data from this app?" → **No, we do not collect data from this app.**
- Result shown on the store: **Data Not Collected**.
- Why this is true: photos, history, plan and settings are stored only on the device; the on-device model doesn't send anything; there's no analytics, ads, crash-reporting SDK or server. Purchases go through Apple, which Apple covers itself.
- The privacy manifest (`MyApp/PrivacyInfo.xcprivacy`) matches: no tracking, no collected data, UserDefaults with reason CA92.1.

---

## 5. Privacy policy hosting

The policy is in `docs/privacy.md`. The app links to `https://ideatoapps01-wq.github.io/room-picker/privacy`.

**Owner:**
1. Replace `CONTACT_EMAIL` in `docs/privacy.md` with the email that should get privacy questions.
2. On GitHub: repo **Settings › Pages** → Source **Deploy from a branch** → Branch **main**, folder **/docs** → Save.
3. After a minute or two, open the link above and check that it loads.

GitHub Pages on a free account needs the repo to be **public**. If the repo goes private, host the page somewhere else (or use GitHub Pro) and update `privacyURL` in `MyApp/App/Plans.swift`.

---

## 6. Screenshots

Required: 6.9-inch iPhone (1320 × 2868 or 1290 × 2796). Up to 10; the first 3 matter most.

1. Before/after result ("Nice work"). The first screenshot is a before/after pair (PLAN.md §9a).
2. The five jobs with the timer running.
3. Home with Today's plan and streak.
4. Weekly Plan.
5. Reports (a week with some done and some not done).
6. The paywall is optional; don't lead with it.

Use your own tidy-ish rooms, with no people, documents or personal items visible.
