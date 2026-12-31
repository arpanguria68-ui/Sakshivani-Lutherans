# Sakshi Vani — `mobile-agent-testers` Feature Brief

Drop this file into `briefs/sakshivani.md` in your `sakshivani-testers` repo (created from `pierridotite/mobile-agent-testers`).

**App ID:** `com.sakshivani.Lutherans`  
**Source repo:** `arpanguria68-ui/Sakshivani-Lutherans`  
**Recommended Android personas:** `ravi,grace,malik,anna,lucia`

## What to Test End-to-End

1. **Onboarding & Loading**
   - Watch the initial loading screen (`साक्षी वाणी` / `Sakshi Vani` + Nuri mascot). Report blank frames, stuck spinners, or broken layout.
   - Step through or skip onboarding and confirm you land on the **Home** tab cleanly.

2. **UI-Only Hindi ↔ English Localization (Critical)**
   - In **Hindi mode**, confirm all UI chrome (tabs, buttons, section headings, labels, search placeholders, dialogs, empty states) is in Hindi — flag any leftover English UI text.
   - In **English mode**, confirm all UI chrome is in English — flag any leftover Hindi UI text (the `हिंदी` language-switch chip is intentional).
   - Confirm **sacred texts are never translated or altered** by the UI switcher: Bible verses, Sakshi Vani hymns (Hindi), Durang Puthi hymns (Mundari), and Catechism chapter bodies must keep their original wording.

3. **Core Reading Flows**
   - **Songs:** Switch between **Sakshi Vani** (`साक्षी वाणी`) and **Durang Puthi** (`दुरंग पुथी`), search a hymn (note 300 ms debounce), open a song, scroll lyrics, return and confirm **scroll position is preserved**.
   - **Bible:** Open the Bible tab. If the offline archive prompt appears, check copy/progress/error handling (no raw stack traces or `$e` exceptions). If already downloaded, open a chapter and scroll.
   - **Catechism:** Expand an inline accordion card, collapse it, search/filter, open the full chapter reader, press Back.
   - **Favorites / Saved:** Open Saved when empty; verify sleeping Nuri + explanation + working **Browse songs / गीत देखें** CTA button.

4. **Learn Tab & Mascot (`Nuri`)**
   - Open Learn, switch between Path / Pasture / Church tabs, tap a lesson puck and chest/mascot. Verify zero overlap, clipping, or overflow.

5. **Accessibility, Font Scale & Dark Mode**
   - At **1.3× and 2.0× system font scale** (`anna`, `grace`): flag any clipped Devanagari matras/*shirorekha*, overflowing chips, truncated buttons, or unreachable controls.
   - In **Dark Mode** (`malik`): flag any low-contrast terracotta (`#93452B`) text on dark espresso (`#1A1210`) or unreadable labels/icons.
   - Check that tap targets feel comfortable (>= 44 px) and nothing hides behind Android navigation/status bars.

6. **Settings & Offline Resilience**
   - Open Settings: toggle Light/Dark mode, toggle Daily Reminder, open **Offline Voice Search (TinyASR)** card (do **not** trigger paid purchases), open **Privacy Policy** and **Terms** links inside the app.
   - Relaunch the app (`am force-stop` then open) and verify language, theme, and onboarding-complete state persist.

## What Is Out of Scope
- Real Google Play Billing payments (`remove_ads_tier1`) and live AdMob clicks.
- Live microphone speech recognition quality (emulators have no real Hindi mic audio).
- Production account creation or sending real email OTPs.
