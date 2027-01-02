# Sakshi Vani Privacy Policy

**Last updated:** January 2027  
**Languages:** English (this document) · [हिंदी](PRIVACY_HI.md)  
**Also see:** [Terms & Conditions](TERMS.md)

Sakshi Vani (“the app”, “we”) is an offline-first Lutheran hymns and Bible study app. This policy explains what data we collect, why, how long we keep it, and your choices — including requirements relevant to the **United States**, the **European Economic Area (EEA) / UK**, and **India**.

---

## 1. Data we collect

### 1.1 On your device (local only)
- Reading progress, prayer logs, favorites, and reflections
- App preferences (theme, TTS engine, reminders, reader settings)
- Optional manual city for weather
- Downloaded Bible archive (stored in app documents after first download)
- Downloaded voice model files, if you turn on voice features
- Names you type on share cards, and time spent in the app
- Your age group (under 18, or 18 and over). We ask for a date of birth when the App first opens, use it once to work this out, and do not save it
- Your profile name and picture. A photo you choose never leaves your device

This data stays on your device unless you sign in and enable cloud sync.

### 1.2 When you sign in (optional)
If you create an account (email/password or Google, for people aged 18 and over), we store under your user ID in **Firebase**:
- Account identifiers (e.g. UID, email, and the name on your Google account)
- Favorites, reflections, and prayer logs you choose to sync
- Your profile name and the mascot picture you pick, if you set them
- Signed-in learning progress includes Sparks, activity dates and counts, completed lessons, reward identifiers, and companion settings. Firebase stores these under your account so they can be restored on another device.

We use **Firebase Authentication** to manage your account. We do **not** sell your personal data.

### 1.3 Analytics and crash reports
For people aged 18 and over, we collect:
- Usage analytics are off by default. Turn **Share usage analytics** on or off in Settings. When on, Firebase Analytics records feature interactions, including reading activity, quiz results, and prayer or reflection activity. Journal text and microphone recordings are excluded from these events.
- Crash and diagnostic reports via **Firebase Crashlytics**

Purpose: improve stability and understand feature usage.

### 1.4 Ads
The free tier may show **Google AdMob** ads. AdMob may collect device advertising identifiers and similar data per [Google’s privacy policy](https://policies.google.com/privacy). You can remove ads via the in-app purchase. People under 18 see only child-directed, non-personalized ads (see section 6).

In the EEA/UK, consent for personalized ads (where required) is requested through Google’s **UMP** consent form.

### 1.5 Location
Weather is available to people aged 18 and over. It uses **coarse location** only when you allow it, via **MET Norway** (the Norwegian Meteorological Institute). The App sends your location rounded to about 1 km, and MET Norway logs it with your IP address. Your phone’s location service (usually Google) turns coordinates into a place name and looks up a city you type. You can enter a manual city instead. We do not continuously track your location in the background for marketing.

### 1.6 Your profile
A name and picture are optional. They stay on your device. If you sign in, the name and your choice of mascot picture are also saved with your account so they appear on your other devices. Photos are never uploaded.

### 1.7 Microphone and voice features
Voice search and read-along are optional. The App asks for **microphone** permission when you first use them and listens only while a voice feature is active.
- Speech is turned into text **on your device**. We do not send audio or the recognized text to our servers or to any speech service.
- Voice search saves a temporary recording on your device and deletes it after processing. Read-along processes live audio without saving a recording.
- The first time, the App downloads about 68 MB of voice model files from **Hugging Face**. Like any download, this shares your IP address with Hugging Face. Your voice is not included.

You can remove the voice files in Settings and withdraw microphone permission in Android settings. The rest of the App works without them.

### 1.8 Data we do **not** collect intentionally
- Payment card numbers (handled by Google Play)
- Precise continuous GPS trails for advertising
- Contacts, SMS content, or microphone audio for our own servers (speech recognition runs on your device; read-aloud uses your phone’s text-to-speech engine)

---

## 2. Why we process data (purposes)

| Purpose | Examples | Legal basis (EEA/UK) |
|--------|----------|----------------------|
| Provide the App | Local storage, Bible download, reminders | Contract / legitimate interests |
| Age group | Choosing child-safe ads and features | Legal obligation / legitimate interests |
| Optional account & sync | Firebase Auth + Firestore | Contract / consent |
| Security & abuse prevention | Sign-in checks | Legitimate interests / legal obligation |
| Analytics & crash fixing | Analytics, Crashlytics | Legitimate interests / consent where required |
| Ads | AdMob | Consent (EEA) / legitimate interests where allowed |
| Weather | Location or city | Consent (permission) / legitimate interests |

---

## 3. Sharing

We share data only with processors needed to run the App (Google Firebase/AdMob/Play, MET Norway for weather) and with the hosts of files you download (GitHub for the Bible, Hugging Face for voice models), which receive your IP address, under their terms. We do not sell personal information. We may disclose data if required by law or to protect users’ safety and our rights.

International transfers (e.g. to Google infrastructure) may occur; providers typically use Standard Contractual Clauses or equivalent safeguards where required.

---

## 4. Retention and deletion

- **Local data:** remains until you sign out, clear app data, uninstall, or use **Reset app**. Signing out removes prayers, reflections, favorites, reading plans, history, and your profile name and picture from the device. Learning progress that has not uploaded yet stays on the device until you sign in to the same account again.
- **Cloud sync data:** retained while your account exists.
- **Delete account** (in Settings): removes your Firebase Auth user and associated cloud data we control.
- After uninstalling, [request deletion through app support](https://arpanguria68-ui.github.io/Sakshivani-Lutherans/delete-account/).
- **Analytics/crash:** retained per Firebase defaults / our project settings.

---

## 5. Your choices & rights

### All users
- Use the App without signing in for core offline features
- Deny location permission; use manual city
- Disable reminders in Settings
- Reset local data or delete account
- Remove ads via purchase
- Review this policy and the Terms in Settings → Legal

### 5.1 United States (including California CCPA/CPRA)
- Right to know categories of personal information collected
- Right to delete (subject to exceptions)
- Right to correct inaccurate information
- Right to opt out of “sale” / “sharing” — **we do not sell** your personal information; ad identifiers may be processed by Google under AdMob
- Non-discrimination for exercising privacy rights
- **COPPA:** the App is meant for people aged 13 and over. See section 6 for the limits we apply to everyone under 18, including any younger child who uses the App

To exercise rights: use in-app delete/reset or contact us via the Play Store listing / repository.

### 5.2 EEA / UK (GDPR / UK GDPR)
You may have rights to:
- Access, rectification, erasure
- Restriction or objection to processing
- Data portability
- Withdraw consent (where processing is consent-based) without affecting prior lawful processing
- Lodge a complaint with your supervisory authority

Contact us to exercise these rights. We respond within one month where required (extendable for complex requests).

### 5.3 India (DPDP Act, 2023)
As applicable, you may:
- Seek access to and correction of your personal data
- Request erasure / withdrawal of consent (subject to lawful retention needs)
- Nominate (where applicable under rules) and raise a grievance with us

We aim to address grievances within a reasonable time (generally within **30 days** where required). Contact via Play Store listing or repository issues.

---

## 6. Children’s privacy

The App is meant for people aged 13 and over. When it first opens, it asks for a date of birth. We do not save the date, only whether the user is under 18, and that stays on the device. The App does not block younger children; a younger child who uses it gets the same limits as everyone under 18.

For anyone under 18, and until the question is answered:
- no account is created and sign-in is not offered, so prayers, reflections, progress, name and photo stay on the device;
- usage analytics and crash reports are off;
- weather, location, and in-app email to support are off;
- ads are marked as child-directed, are not personalized, are limited to general-audience content, and do not use the advertising ID. Full-screen ads are not shown.

To show these ads, Google AdMob still receives technical information such as an IP address, as described in [Google’s privacy policy](https://policies.google.com/privacy). Files the App downloads share an IP address with the hosts named in section 3. Voice features work as described in section 1.7: speech is processed on the device.

Parents and guardians can remove everything stored on the device with **Reset app** in Settings or by uninstalling. If you believe a child gave us information, for example by entering a wrong date of birth, contact us and we will delete it.

---

## 7. Security

We use industry-standard providers (Firebase, HTTPS) and limit cloud data to what sync needs. No method of transmission or storage is 100% secure.

---

## 8. Play Store Data safety (summary for developers / reviewers)

Declare in Play Console approximately as follows (verify against current SDK versions):

| Data type | Collected? | Shared? | Purpose |
|-----------|------------|---------|---------|
| Email, name | Yes (if an adult signs in or sets a name) | With auth provider | Account |
| User IDs | Yes (Firebase UID) | Google Firebase | Account / sync |
| App interactions | Only if an adult turns Analytics on | Google | Analytics |
| Crash logs | Yes (adults only) | Google | App functionality |
| Device / advertising IDs | Yes (if ads shown; no advertising ID for under-18s) | Google AdMob | Advertising |
| Approximate location | Optional (adults only) | MET Norway | App functionality (weather) |
| In-app purchase history | Via Play | Google Play | App functionality |

**Data encrypted in transit:** yes (HTTPS).  
**Users can request deletion:** yes (Delete account / Reset).

---

## 9. Contact

Email [arpanguria2@gmail.com](mailto:arpanguria2@gmail.com) for feedback, privacy questions, or deletion requests. Support receives your email address, app version when supplied, and the message you choose to send. Avoid including journal entries or sign-in codes.

---

## 10. Changes

We may update this policy. The “Last updated” date will change. Continued use after changes constitutes acceptance where permitted by law; where required, we will seek fresh consent.
