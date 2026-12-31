import 'package:flutter/foundation.dart';

enum AppLanguage { hi, en }

/// Centralized UI-only localization for Sakshi Vani.
/// Bible verses, Sakshi Vani / Durang Puthi song lyrics, and Catechism
/// chapter content are intentionally left untouched by this switcher.
@immutable
class AppStrings {
  const AppStrings(this.lang);

  final AppLanguage lang;

  bool get isHi => lang == AppLanguage.hi;

  String _t(String hi, String en) => isHi ? hi : en;

  // ── App & Navigation ──────────────────────────────────────────────────────
  String get appTitle => _t('साक्षी वाणी', 'Sakshi Vani');
  String get tabHome => _t('मुख्य', 'Home');
  String get tabSongs => _t('गीत', 'Songs');
  String get tabBible => _t('बाइबल', 'Bible');
  String get tabJourney => _t('यात्रा', 'Journey');
  String get switchBadge => _t('EN', 'हिंदी');
  String get searchTooltip => _t('खोजें', 'Search');
  String get settingsTooltip => _t('सेटिंग्स', 'Settings');

  // ── Greetings ─────────────────────────────────────────────────────────────
  String greetingForHour(int hour) {
    if (hour < 5) return _t('शुभ रात्रि', 'Good night');
    if (hour < 12) return _t('सुप्रभात', 'Good morning');
    if (hour < 17) return _t('नमस्ते', 'Good afternoon');
    return _t('शुभ संध्या', 'Good evening');
  }

  // ── Home ──────────────────────────────────────────────────────────────────
  String get todaysVerse => _t('आज का वचन', "Today's Verse");
  String get bibleDownloading => _t('बाइबल डेटा डाउनलोड हो रहा है…', 'Downloading Bible data…');
  String get dailyVerseError => _t('आज का वचन लोड नहीं हो सका', "Could not load today's verse");
  String get retryInBibleTab => _t('बाइबल टैब में पुनः प्रयास करें', 'Retry in Bible tab');
  String get shareStatusTooltip => _t('स्टेटस छवि साझा करें', 'Share as Status Image');
  String get favoriteTooltip => _t('पसंदीदा', 'Favorite');
  String get verseSavedMsg => _t('वचन पसंदीदा में सहेजा गया', 'Daily verse saved to favorites');
  String get readingProgress => _t('पठन प्रगति', 'Reading');
  String get devotionCompleteTitle => _t('आज की आराधना पूरी हुई', "Today's devotion is complete");
  String get devotionCompleteSub =>
      _t('कल के वचन तक शांति में विश्राम करें।', "Rest in peace until tomorrow's reading.");
  String get markPrayerTitle => _t('आज की प्रार्थना दर्ज करें', "Mark today's prayer complete");
  String markPrayerSub(int streak) => streak > 0
      ? _t('एक टैप से अपनी $streak दिन की लय जारी रखें।',
          'Continue your $streak-day rhythm with one quiet tap.')
      : _t('आज एक सरल दैनिक प्रार्थना की शुरुआत करें।',
          'Begin a gentle daily prayer record today.');
  String get prayerRecordedMsg => _t('आज की प्रार्थना दर्ज हो गई।', "Today's prayer is recorded.");
  String get startReadingPlan => _t('पठन योजना शुरू करें', 'Start a reading plan');
  String get startReadingPlanSub =>
      _t('दैनिक बाइबल पठन और प्रगति', 'Daily Bible readings with progress');
  String todaysReadingDay(int day) => _t('आज का पठन · दिन $day', "Today's reading · Day $day");
  String get sundaySetTitle => _t('रविवार आराधना संग्रह', 'Sunday Worship Set');
  String get todayWorshipSetTitle => _t('आज का आराधना संग्रह', "Today's Worship Set");
  String get sundayLabel => _t('रविवार', 'SUNDAY');
  String get weeklyLabel => _t('साप्ताहिक', 'WEEKLY');
  String get quickAccess => _t('त्वरित पहुँच', 'Quick access');
  String get songsBookTitle => _t('गीत पुस्तक', 'Hymn Book');
  String get songsBookDesc => _t('353 हिंदी + 660 मुंडारी भजन', '353 Hindi + 660 Mundari hymns');
  String get songsFooter => _t('गीत', 'Songs');
  String get actionOpen => _t('खोलें', 'Open');
  String get catechismTitle => _t('धर्मशिक्षा', 'Catechism');
  String get catechismDesc => _t('लूथरन धर्मशिक्षा और अध्ययन', 'Study pages & catechism');
  String get actionStudy => _t('पढ़ें', 'Study');
  String get plannerTitle => _t('पठन योजना', 'Reading Plan');
  String get plannerDesc => _t('बाइबल पठन योजना और लय', 'Bible reading plans & rhythm');
  String get plannerFooter => _t('योजना', 'Planner');
  String get actionPlan => _t('चुनें', 'Plan');
  String get quizTitle => _t('बाइबल प्रश्नोत्तरी', 'Bible Quiz');
  String get quizDesc => _t('पवित्र शास्त्र का अभ्यास करें', 'Test and learn scripture');
  String get quizFooter => _t('प्रश्नोत्तरी', 'Quiz');
  String get actionPlay => _t('खेलें', 'Play');
  String get journeyHeading => _t('यात्रा', 'Journey');
  String get progressUnavailable => _t('प्रगति अभी उपलब्ध नहीं है।', 'Progress unavailable right now.');
  String get savedVersesAndSongs => _t('सहेजे गए वचन व गीत', 'Saved Verses & Songs');
  String get graceDayActive => _t('अनुग्रह दिवस सक्रिय', 'Grace day active');
  String get loggedToday => _t('आज दर्ज', 'Logged today');
  String get readyForToday => _t('आज के लिए तैयार', 'Ready for today');
  String continuityTitle(int days, String label) => isHi
      ? '$days दिन की प्रार्थना · $label'
      : '$days ${days == 1 ? 'day' : 'days'} of prayer · $label';
  String continuitySub(int count, int days) => isHi
      ? '$days दर्ज दिनों में कुल $count प्रार्थनाएँ'
      : '$count total prayers across $days recorded days';
  String syncNudgeTitle(int streak) =>
      _t('$streak दिन का रिकॉर्ड सुरक्षित रखें', 'Keep your $streak-day record safe');
  String get syncNudgeSub => _t('अपनी प्रार्थनाएँ, पसंदीदा और चिंतन बैकअप करने के लिए साइन इन करें।',
      'Sign in to back up your prayers, favorites, and reflections.');
  String get signIn => _t('साइन इन', 'Sign in');
  String get dismiss => _t('बंद करें', 'Dismiss');
  String leftLabel(int n) => _t('$n शेष', '$n LEFT');
  String get doneLabel => _t('पूर्ण', 'DONE');

  // ── Journey ───────────────────────────────────────────────────────────────
  String daysOfPrayerLabel(int streak) =>
      isHi ? 'दिन की प्रार्थना' : (streak == 1 ? 'day of prayer' : 'days of prayer');
  String get oneMonthSteady => _t('1 माह निरंतर', '1 month steady');
  String get twoWeeksSteady => _t('2 सप्ताह निरंतर', '2 weeks steady');
  String get oneWeekSteady => _t('1 सप्ताह निरंतर', '1 week steady');
  String get buildingRhythm => _t('लय बन रही है', 'Building rhythm');
  String get logTodayToContinue => _t('जारी रखने हेतु आज दर्ज करें', 'Log today to continue');
  String get beginToday => _t('आज शुरू करें', 'Begin today');
  String get addPrayer => _t('प्रार्थना जोड़ें', 'Add Prayer');
  String get addReflection => _t('चिंतन जोड़ें', 'Add Reflection');
  String get wrappedBannerTitle => _t('आपकी आध्यात्मिक झलक', 'Your Devotional Wrapped');
  String get wrappedBannerSub => _t(
      'व्हाट्सऐप स्टेटस के लिए 3 साझा करने योग्य कार्ड',
      '3 shareable story cards for WhatsApp Status');
  String get sectionTimeAndBreaks => _t('समय और विश्राम', 'TIME & BREAKS');
  String get sectionThisMonth => _t('इस महीने', 'THIS MONTH');
  String get sectionLast7Days => _t('पिछले 7 दिन', 'LAST 7 DAYS');
  String get sectionRecentActivity => _t('हाल की गतिविधि', 'RECENT ACTIVITY');
  String get exportLabel => _t('निर्यात', 'Export');
  String get searchJournalHint =>
      _t('प्रार्थना और चिंतन खोजें…', 'Search prayers & reflections…');
  String get timeAndRhythm => _t('समय और लय', 'Time & Rhythm');
  String get totalSpent => _t('कुल समय', 'Total spent');
  String get avgSession => _t('औसत सत्र', 'Avg session');
  String get todayLabel => _t('आज', 'Today');
  String get breaks30d => _t('विश्राम (30 दिन)', 'Breaks (30d)');
  String restDaysValue(int n) => _t('$n दिन', '$n rest days');
  String get thisWeek => _t('इस सप्ताह', 'this week');
  String get goalMet => _t('लक्ष्य पूर्ण', 'goal met');
  String toGoDuration(String dur) => _t('$dur शेष', '$dur to go');
  String get last30Days => _t('पिछले 30 दिन', 'Last 30 Days');
  String activeOf30(int n) => _t('$n/30 दिन सक्रिय', '$n/30 active');
  String get longestRun => _t('सबसे लंबी लय', 'Longest run');
  String get breaksLabel => _t('विश्राम', 'Breaks');
  String get recoveredLabel => _t('पुनः आरंभ', 'Recovered');
  String get restNote => _t(
      'विश्राम लय का हिस्सा है — एक दिन का अवकाश आपकी निरंतरता बनाए रखता है।',
      'Rest is part of the rhythm — single-day breaks keep your streak whole.');
  String get timeOfDayTitle => _t('दिन का समय', 'Time of Day');
  String get morning => _t('सुबह', 'Morning');
  String get afternoon => _t('दोपहर', 'Afternoon');
  String get evening => _t('शाम', 'Evening');
  String get night => _t('रात', 'Night');
  String get statPrayers => _t('प्रार्थनाएँ', 'Prayers');
  String get statBibleChapters => _t('बाइबल अध्याय', 'Bible Chapters');
  String get statPlanDays => _t('योजना दिवस', 'Plan Days');
  String get statReflections => _t('चिंतन', 'Reflections');
  String totalSuffix(int n) => _t('$n कुल', '$n total');
  String recentSuffix(int n) => _t('$n हाल में', '$n recent');
  String get dailyActivity => _t('दैनिक गतिविधि', 'Daily Activity');
  String get legendPray => _t('प्रार्थना', 'Pray');
  String get legendJournal => _t('चिंतन', 'Journal');
  String get noActivityYet => _t(
      'अभी कोई गतिविधि नहीं।\nअपना व्यक्तिगत अभिलेख शुरू करने के लिए प्रार्थना या चिंतन दर्ज करें।',
      'No activity yet.\nLog a prayer or reflection to start your personal archive.');
  String noMatchFor(String q) => _t('“$q” के लिए कोई प्रविष्टि नहीं मिली।', 'No entries match "$q".');
  String get yesterday => _t('कल', 'Yesterday');
  String daysAgo(int d) => _t('$d दिन पहले', '$d days ago');
  String get cancel => _t('रद्द करें', 'Cancel');
  String get save => _t('सहेजें', 'Save');
  String get todayPrayerDialogTitle => _t('आज की प्रार्थना दर्ज करें', 'Today Prayer Log');
  String get prayerCountLabel => _t('प्रार्थना संख्या', 'Prayer count');
  String get notesLabel => _t('नोट्स', 'Notes');
  String get newReflectionTitle => _t('नया चिंतन', 'New Reflection');
  String get editReflectionTitle => _t('चिंतन संपादित करें', 'Edit Reflection');
  String get verseRefLabel => _t('वचन संदर्भ', 'Verse reference');
  String get reflectionTextLabel => _t('चिंतन लिखें', 'Reflection text');
  String get privateReflectionLabel => _t('निजी चिंतन', 'Private reflection');
  String get noExportData =>
      _t('निर्यात करने के लिए अभी कोई प्रार्थना या चिंतन नहीं है।',
          'No prayers or reflections to export yet.');

  // ── Settings ──────────────────────────────────────────────────────────────
  String get settingsTitle => _t('सेटिंग्स', 'Settings');
  String get appLanguageTitle => _t('ऐप भाषा', 'App Language');
  String get appLanguageDesc => _t(
      'केवल ऐप का इंटरफ़ेस बदलता है। बाइबल, भजन और धर्मशिक्षा की सामग्री नहीं बदलती।',
      'Changes UI labels only. Bible, hymn lyrics, and catechism content stay as written.');
  String get appearanceTitle => _t('दिखावट', 'Appearance');
  String get themeSystem => _t('सिस्टम', 'System');
  String get themeLight => _t('उजला', 'Light');
  String get themeDark => _t('गहरा', 'Dark');
  String get dailyReminderTitle => _t('दैनिक अनुस्मारक', 'Daily Reminder');
  String get offlineVoiceTitle => _t('ऑफ़लाइन ध्वनि खोज (TinyASR)', 'Offline Voice Search (TinyASR)');
  String get accountTitle => _t('खाता', 'Account');
  String get verseBackgroundTitle => _t('वचन पृष्ठभूमि', 'Verse Background');
  String get verseBackgroundDesc => _t(
      'आज के वचन के पीछे का चित्र। ऑटो आपके क्रम में चित्र बदलता है; मैन्युअल एक चित्र स्थिर रखता है।',
      "The photo behind today's verse. Auto rotates through your arranged order like a screensaver; Manual keeps one fixed photo.");
  String get modeAuto => _t('ऑटो', 'Auto');
  String get modeManual => _t('मैन्युअल', 'Manual');
  String changesEveryHours(int h) => _t('हर $h घंटे में बदलें', 'Changes every ${h}h');
  String get dragToReorder => _t('क्रम बदलने के लिए खींचें', 'Drag to arrange rotation order');
  String get churchCourtesyTitle => _t('चर्च शिष्टाचार मोड', 'Church Courtesy Mode');
  String get enableCourtesyPrompts => _t('शिष्टाचार सूचनाएँ चालू करें', 'Enable courtesy prompts');
  String get enableCourtesyPromptsSub => _t('आराधना के समय मौन या कम आवाज़ का सुझाव दें।', 'Suggest silent/low-volume during worship time.');
  String courtesyVolumeLevel(int pct) => _t('शिष्टाचार आवाज़ स्तर $pct%', 'Courtesy volume level $pct%');
  String get lowerNow => _t('अभी कम करें', 'Lower now');
  String get restore => _t('पुनर्स्थापित करें', 'Restore');
  String get dndSettings => _t('शांत (DND) सेटिंग्स', 'DND settings');
  String get dailyReminderToggleTitle => _t('दैनिक वचन व पठन अनुस्मारक', 'Daily verse & reading reminder');
  String get dailyReminderToggleSub => _t('प्रतिदिन ऐप खोलने का सौम्य संदेश।', 'A gentle nudge to open the app each day.');
  String get reminderTimeLabel => _t('अनुस्मारक समय', 'Reminder time');
  String get ttsTitle => _t('वाचन आवाज़ (TTS)', 'Read-aloud voice (TTS)');
  String get ttsDesc => _t(
      'आवाज़ इंजन चुनें। “ऑटो” प्रत्येक भाषा के लिए सर्वश्रेष्ठ इंजन चुनता है और हिंदी के लिए Google TTS का उपयोग करता है।',
      'Choose the speech engine. “Auto” uses the best installed engine per language and falls back to Google TTS for languages your default engine can’t speak (e.g. Hindi).');
  String get ttsAutoTitle => _t('ऑटो (अनुशंसित)', 'Auto (recommended)');
  String get ttsAutoSub => _t('प्रत्येक भाषा के लिए सर्वश्रेष्ठ इंजन', 'Best engine per language');
  String get ttsDetecting => _t('स्थापित इंजन खोजे जा रहे हैं…', 'Detecting installed engines…');
  String get ttsNoHindiWarning => _t(
      'किसी भी स्थापित इंजन में हिंदी आवाज़ नहीं है। सेटिंग्स → Text-to-speech (Google TTS) से जोड़ें।',
      'No installed engine has a Hindi voice. Install it in Settings → General management → Text-to-speech (Google TTS).');
  String get ttsDefaultSuffix => _t('· डिफ़ॉल्ट', '· default');
  String ttsEngineSub(bool hi, bool en, int count) => _t(
      'हिंदी ${hi ? "✓" : "✗"}  ·  अंग्रेज़ी ${en ? "✓" : "✗"}  ·  $count भाषाएँ',
      'Hindi ${hi ? "✓" : "✗"}  ·  English ${en ? "✓" : "✗"}  ·  $count languages');
  String get offlineVoiceDesc => _t(
      'Apache-2.0 · ~68 MB ऑफ़लाइन हिंदी व अंग्रेज़ी ध्वनि पहचान, ऑटो भाषा पहचान, Silero VAD और शब्द समय-चिह्न के साथ।',
      'Apache-2.0 · ~68 MB on-device Hindi & English speech recognition with auto language detection, Silero VAD, and word timestamps. Runs offline on ARM64 phones and x86_64 emulators.');
  String downloadingPct(int pct) => _t('डाउनलोड हो रहा है… $pct%', 'Downloading… $pct%');
  String get downloadedReadyOffline => _t('डाउनलोड पूर्ण · ऑफ़लाइन तैयार', 'Downloaded & ready offline');
  String get removeLabel => _t('हटाएँ', 'Remove');
  String get downloadTinyAsrBtn => _t('TinyASR डाउनलोड करें (~68 MB)', 'Download TinyASR (~68 MB)');
  String get voiceRemovedMsg => _t('ऑफ़लाइन ध्वनि मॉडल हटाए गए।', 'Offline voice models removed.');
  String get signInForSync => _t('सिंक के लिए साइन इन करें', 'Sign in for sync');
  String get signOut => _t('साइन आउट', 'Sign out');
  String waitingToSync(int n) => _t('$n आइटम सिंक की प्रतीक्षा में', '$n item(s) waiting to sync');
  String get retryingLabel => _t('पुनः प्रयास…', 'Retrying...');
  String get retryFailedSyncs => _t('असफल सिंक पुनः प्रयास करें', 'Retry failed syncs');
  String get failedSyncsRetriedMsg => _t('असफल सिंक पुनः कतार में रखे गए।', 'Failed sync items queued and retried.');
  String failedSyncsStillFailedMsg(int n) =>
      _t('$n आइटम अभी भी असफल हैं। वे सुरक्षित रखे गए हैं।', '$n item(s) still failed. We will keep them safe.');
  String get retrySyncErrorMsg => _t('अभी सिंक पुनः प्रयास नहीं हो सका।', 'Could not retry sync items right now.');
  String get legalTitle => _t('कानूनी जानकारी', 'Legal');
  String get privacyPolicyTitle => _t('गोपनीयता नीति', 'Privacy policy');
  String get legalSubPrivacy => _t('हिंदी / EN · भारत, EU व US डेटा अधिकार', 'EN / हिंदी · US · EU · India data rights');
  String get termsTitle => _t('नियम व शर्तें', 'Terms & Conditions');
  String get legalSubTerms => _t('हिंदी / EN · ऐप उपयोग व क्षेत्रीय नियम', 'EN / हिंदी · App use & regional terms');
  String get openWebsiteTitle => _t('वेबसाइट खोलें', 'Open website');
  String get openWebsiteSub => _t('GitHub Pages पर गोपनीयता व नियम', 'Privacy & terms on GitHub Pages');
  String get dangerZoneTitle => _t('सावधानी क्षेत्र', 'Danger zone');
  String get dangerZoneDesc => _t(
      'रीसेट केवल इस फ़ोन का डेटा हटाता है। खाता हटाना आपके खाते और सारा डेटा स्थायी रूप से हटा देता है।',
      'Reset clears this device only. Delete removes your account and all data everywhere — permanently.');
  String get resetAppBtn => _t('ऐप रीसेट करें', 'Reset app');
  String get deleteAccountBtn => _t('खाता हटाएँ', 'Delete account');
  String get resetAppDialogTitle => _t('ऐप रीसेट करें?', 'Reset app?');
  String get resetGuestDialogBody => _t(
      'आप साइन इन नहीं हैं, इसलिए आपकी प्रार्थना लय, पसंदीदा और चिंतन केवल इस फ़ोन पर हैं। रीसेट करने से वे स्थायी रूप से हट जाएँगे।',
      "You're not signed in, so your prayer streak, favorites, and reflections exist only on this device. Resetting deletes them permanently — there is no cloud backup to recover from.");
  String get resetSignedInDialogBody => _t(
      'साइन आउट होकर इस फ़ोन के चिंतन, पसंदीदा और प्रगति साफ़ करता है। साइन इन करने पर क्लाउड डेटा सुरक्षित रहेगा।',
      "Signs out and clears reflections, favorites, and progress on this device, then shows onboarding again. If you're signed in, your cloud data is not touched — sign back in to get it back.");
  String get signInFirstBtn => _t('पहले साइन इन करें', 'Sign in first');
  String get resetAnywayBtn => _t('फिर भी रीसेट करें', 'Reset anyway');
  String get resetConfirmBtn => _t('रीसेट करें', 'Reset');
  String get deleteAccountDialogTitle => _t('खाता हटाएँ?', 'Delete account?');
  String get deleteAccountDialogBody => _t(
      'यह आपके चिंतन, पसंदीदा और प्रगति को इस फ़ोन और क्लाउड दोनों से स्थायी रूप से हटा देगा। इसे वापस नहीं किया जा सकता।',
      'This permanently deletes your reflections, favorites, and progress — on this device and in the cloud. This cannot be undone.');
  String get deletePasswordHint => _t('पासवर्ड (केवल ईमेल साइन-इन होने पर)', 'Password (only if you signed in with email)');
  String get deletePermanentlyBtn => _t('स्थायी रूप से हटाएँ', 'Delete permanently');
  String get deleteAccountFailedMsg => _t('खाता हटाया नहीं जा सका।', 'Could not delete account.');
  String authSignedInAs(String who) => _t('$who के रूप में साइन इन', 'Signed in as $who');
  String get authAnonymous => _t('अनाम उपयोगकर्ता (अस्थायी क्लाउड)', 'Anonymous user (cloud temporary)');
  String get authLocalGuest => _t('स्थानीय अतिथि मोड (ऑफ़लाइन प्रथम)', 'Local guest mode (offline first)');
  String get authLoading => _t('खाता लोड हो रहा है…', 'Loading account...');
  String get authErrorFallback => _t('प्रमाणीकरण त्रुटि', 'Authentication error');
  String get supporterCardTitle => _t('विज्ञापन हटाएँ / समर्थक', 'Remove Ads / Supporter');
  String get supporterActiveMsg => _t(
      'इस फ़ोन पर विज्ञापन बंद हैं और आप शेयर कार्ड फ़ुटर छिपा सकते हैं। साक्षी वाणी का समर्थन करने के लिए धन्यवाद!',
      'Ads are off on this device and you can hide the share-card footer. Thank you for supporting Sakshi Vani!');
  String get supporterPitch => _t(
      'बैनर व क्विज़ विज्ञापन बंद करें, शेयर कार्ड फ़ुटर हटाने का विकल्प पाएँ, और साक्षी वाणी का समर्थन करें।',
      'Turn off banner and quiz-completion ads, unlock the option to remove the share-card footer, and support Sakshi Vani.');
  String get loadingLabel => _t('लोड हो रहा है…', 'Loading…');
  String removeAdsPriceBtn(String price) => _t('विज्ञापन हटाएँ ($price)', 'Remove Ads ($price)');
  String get restorePurchasesBtn => _t('खरीदारी पुनर्स्थापित करें', 'Restore purchases');
  String get detailsAndLegalBtn => _t('विवरण व नियम', 'Details & legal');

  // ── Bible / Songs / Catechism / Search / Planner / Favorites chrome ──────
  String get bibleReaderHeading => _t('बाइबल पठन', 'Bible Reader');
  String get bibleReaderSubtitle => _t('ऑफ़लाइन हिंदी + अंग्रेज़ी पठन', 'Offline Hindi + English with share support');
  String get continueReading => _t('पठन जारी रखें', 'Continue reading');
  String get recentLabel => _t('हाल के', 'Recent');
  String get noMatchingVerses => _t('कोई मेल खाने वाला वचन नहीं मिला।', 'No matching verses found.');
  String get verseCopiedMsg => _t('वचन कॉपी किया गया', 'Verse copied');
  String get verseFavoriteUpdatedMsg => _t('वचन पसंदीदा अपडेट हुआ', 'Verse favorite updated');
  String get downloadingBibleOnce => _t('बाइबल डेटा डाउनलोड हो रहा है (एक बार, ~40 MB)…', 'Downloading Bible data (one-time, ~40 MB)…');
  String get loadingBible => _t('बाइबल लोड हो रही है…', 'Loading Bible…');
  String get retryDownloadBtn => _t('पुनः डाउनलोड करें', 'Retry download');
  String get bookLabel => _t('पुस्तक', 'Book');
  String get chapterLabel => _t('अध्याय', 'Chapter');
  String get openReaderBtn => _t('रीडर खोलें', 'Open reader');
  String get readAloudBtn => _t('पढ़कर सुनाएँ', 'Read aloud');
  String get pauseBtn => _t('रोकें', 'Pause');
  String get copyBtn => _t('कॉपी', 'Copy');
  String get shareBtn => _t('साझा करें', 'Share');
  String get readingSettingsTooltip => _t('पठन सेटिंग्स', 'Reading settings');
  String get versesActionsTooltip => _t('वचन (कॉपी, साझा, पसंदीदा)', 'Verses (copy, share, favorite)');
  String chapterRecordedMsg(String title) =>
      _t('$title आज की आराधना में दर्ज हुआ।', "$title recorded in today's devotion.");
  String get songsSubtitle => _t('शीर्षक, पंक्ति या रोमन हिंदी से खोजें', 'Smart search — title, lyric, or romanised Hindi');
  String get songsSearchHint => _t('गीत खोजें… (जैसे yeeshu, prabhu, आराधना)', 'Search songs… (e.g. yeeshu, prabhu, आराधना)');
  String get voiceSearchSongsTooltip => _t('बोलकर गीत खोजें', 'Voice search songs');
  String get voiceSearchVersesTooltip => _t('बोलकर वचन खोजें', 'Voice search verses');
  String get noSongsAvailable => _t('कोई गीत उपलब्ध नहीं है।', 'No songs available.');
  String noSongMatches(String q) => _t(
      '“$q” के लिए कोई गीत नहीं मिला।\nकोई अन्य शब्द या वर्तनी आज़माएँ।',
      'No matches for “$q”.\nTry a different word or spelling.');
  String geetTitle(int id) => _t('गीत $id', 'Geet $id');
  String get songFavoriteUpdatedMsg => _t('गीत पसंदीदा अपडेट हुआ', 'Song favorite updated');
  String get songNotFoundMsg => _t('गीत नहीं मिला।', 'Song not found.');
  String get savedHymnLabel => _t('सहेजा गया गीत', 'Saved hymn');
  String get savedVerseLabel => _t('सहेजा गया वचन', 'Saved verse');
  String get shareAsImageTooltip => _t('छवि के रूप में साझा करें', 'Share as image');
  String get removeFavoriteTooltip => _t('पसंदीदा हटाएँ', 'Remove favorite');
  String get catechismSearchHint => _t('धर्मशिक्षा खोजें…', 'Search catechism…');
  String get catechismSubtitle =>
      _t('लूथर की छोटी धर्मशिक्षा · संक्षिप्त झलक के लिए टैप करें',
          "Luther's Small Catechism · Tap to preview");
  String catechismChaptersCount(int shown, int total) => isHi
      ? (shown == total ? '$total अध्याय' : '$shown / $total अध्याय')
      : (shown == total ? '$total chapters' : '$shown of $total chapters');
  String get catechismReadChapter => _t('अध्याय पढ़ें', 'Read chapter');
  String get catechismCollapse => _t('समेतें', 'Collapse');
  String get catechismClearSearch => _t('खोज साफ़ करें', 'Clear search');
  String get catechismVoiceTooltip => _t('बोलकर धर्मशिक्षा खोजें', 'Voice search catechism');
  String catechismNoMatch(String q) =>
      _t('“$q” से मेल खाने वाला कोई अध्याय नहीं मिला।', 'No catechism chapters match "$q".');
  String get catechismPrevious => _t('पिछला', 'Previous');
  String get catechismNext => _t('अगला', 'Next');
  String get catechismLoadError => _t('धर्मशिक्षा लोड नहीं हो सकी', 'Could not load catechism');
  String get catechismStudyTitle => _t('धर्मशिक्षा अध्ययन', 'Catechism Study');
  String get catechismExpandHint => _t('अध्याय की झलक देखने के लिए खोलें', 'Show chapter preview');
  String get catechismCollapseHint => _t('अध्याय की झलक बंद करें', 'Hide chapter preview');
  String get globalSearchTitle => _t('संपूर्ण खोज', 'Global Search');
  String get globalSearchHint => _t('खोजें या बोलें: "भजन 23", "गीत 12", "कृपा"…', 'Ask or search: "Psalm 23", "Geet 12", "grace"…');
  String get favoritesTitle => _t('सहेजे गए पसंदीदा', 'Saved Favorites');
  String get filterAll => _t('सभी', 'All');
  String get noSavedYet => _t('अभी कोई पसंदीदा नहीं है', 'No saved items yet');
  String get noSavedSub => _t('सहेजने के लिए किसी भी वचन या गीत पर दिल का आइकन दबाएँ।',
      'Tap the heart on any daily verse, Bible verse, or hymn to keep it here.');
  String get chooseReadingPlan => _t('पठन योजना चुनें', 'Choose a reading plan');
  String get readingPlanSub => _t('प्रगति ट्रैकिंग के साथ दैनिक बाइबल पठन', 'Daily Bible readings with progress tracking');
  String get changeLabel => _t('बदलें', 'Change');
  String get progressLabel => _t('प्रगति', 'Progress');
  String get comingUpLabel => _t('आगामी', 'Coming up');
  String get activityLabel => _t('गतिविधि', 'Activity');
  String get completeLabel => _t('पूर्ण', 'Complete');
  String daysToGo(int n) => isHi ? '$n दिन शेष' : '$n ${n == 1 ? 'day' : 'days'} to go';
  String get todaysReadingDone => _t('आज का पठन पूर्ण हो गया।', "Today's reading is complete.");
  String get stopBtn => _t('ऑडियो रोकें', 'Stop audio');
  String get saveOrShareVerse => _t('वचन सहेजें या साझा करें', 'Save or share a verse');
  String get statusImageLabel => _t('स्टेटस छवि', 'Status Image');
  String get previousChapterTooltip => _t('पिछला अध्याय', 'Previous chapter');
  String get nextChapterTooltip => _t('अगला अध्याय', 'Next chapter');
  String get shareChapterTooltip => _t('अध्याय साझा करें', 'Share chapter');
  String get markReadLabel => _t('पढ़ा हुआ चिह्नित करें', 'Mark read');
  String get markedReadLabel => _t('पढ़ा गया', 'Read');

  // ── Weather ───────────────────────────────────────────────────────────────
  String get weatherUnavailable => _t('मौसम उपलब्ध नहीं', 'Weather unavailable');
  String get weatherLocationDenied =>
      _t('लोकेशन अनुमति अस्वीकृत — शहर चुनने के लिए टैप करें', 'Location denied — tap to set a city');
  String get weatherLocationOff =>
      _t('लोकेशन बंद है — शहर चुनने के लिए टैप करें', 'Location is off — tap to set a city');
  String get weatherTapSetCity => _t('शहर चुनने के लिए टैप करें', 'Tap to set a city');
  String get weatherSetCityTitle => _t('अपना शहर चुनें', 'Set your city');
  String get weatherCityHint => _t('जैसे राँची', 'e.g. Ranchi');
  String get weatherSetBtn => _t('सेट करें', 'Set');
  String get weatherChangeCityTooltip => _t('शहर बदलें', 'Change city');

  // ── Onboarding ────────────────────────────────────────────────────────────
  String get skipBtn => _t('छोड़ें', 'Skip');
  String get readyLabel => _t('तैयार!', 'Ready!');
  String stepsToGo(int n) => _t('$n चरण शेष', '$n to go');
  String get backBtn => _t('पीछे', 'Back');
  String get continueBtn => _t('आगे बढ़ें', 'Continue');
  String get openingLabel => _t('खुल रहा है…', 'Opening…');
  String get openSakshiVaniBtn => _t('साक्षी वाणी खोलें', 'Open Sakshi Vani');
  String get onboardingQuestion => _t('आज आप कहाँ से शुरुआत करना चाहते हैं?', 'Where would you like to begin today?');
  String get optionalReminderEyebrow => _t('वैकल्पिक अनुस्मारक', 'OPTIONAL REMINDER');
  String get onboardingReminderQuestion => _t('क्या दैनिक पठन के लिए शांत घंटी सेट करें?', 'Set a quiet bell for daily reading?');
  String get noRemindersOption => _t('अभी नहीं — कोई अनुस्मारक नहीं', 'Not now — no reminders');
  String get onboardingNoRemindersBubble =>
      _t('कोई अनुस्मारक नहीं — जब मन शांति खोजे, तब आएँ।', 'No reminders — come whenever your heart seeks peace.');
  String get onboardingReadyBubble =>
      _t('आपका शांत स्थान तैयार है। स्वागत है!', 'Your quiet space is ready. Welcome home!');
  String get onboardingMorningLabel => _t('सुबह', 'Morning');
  String get onboardingMiddayLabel => _t('दोपहर', 'Midday');
  String get onboardingEveningLabel => _t('शाम', 'Evening');
  String get onboardingMorningBubble => _t('मैं सुबह 6:30 बजे सौम्य घंटी बजाऊँगा।', 'I will ring a soft morning bell at 6:30 AM.');
  String get onboardingMiddayBubble => _t('दोपहर 12:30 बजे एक शांत विराम।', 'A peaceful midday pause at 12:30 PM.');
  String get onboardingEveningBubble => _t('रात 8:00 बजे एक शांत चिंतन।', 'A calm evening reflection at 8:00 PM.');
  String get onboardingFocusScriptureBubble => _t('आइए हर सुबह एक शांत वचन के साथ शुरू करें।', 'Let us begin each morning with a quiet verse.');
  String get onboardingFocusHymnalBubble => _t('साक्षी वाणी और दुरंग पुथी भजन, ऑफ़लाइन तैयार।', 'Sakshi Vani & Durang Puthi hymns, ready offline.');
  String get onboardingFocusPlannerBubble => _t('छोटे दैनिक कदम — एक विश्राम दिन भी अनुग्रह है।', 'Small daily steps — one rest day is always grace.');
  String get onboardingFocusScriptureSub => _t('दैनिक वचन और प्रार्थना', 'Daily Scripture & Prayer');
  String get onboardingFocusHymnalSub => _t('हिंदी और मुंडारी गीत पुस्तक', 'Hindi & Mundari Hymnal');
  String get onboardingFocusPlannerSub => _t('निर्देशित पठन योजना', 'Guided Reading Plan');

  String backgroundName(String assetPath) {
    final String key = assetPath.split('/').last.replaceAll(RegExp(r'\.(png|webp|jpg)$'), '').toLowerCase();
    if (!isHi) {
      return key.split('_').map((String w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
    }
    return switch (key) {
      'spring' => 'वसंत',
      'autumn' => 'पतझड़',
      'full_moon' => 'पूर्णिमा',
      'green_hills' => 'हरी पहाड़ियाँ',
      'gel_church' || 'gel_church_full_view' => 'जीईएल चर्च',
      'gel_church_sunset' => 'जीईएल चर्च सूर्यास्त',
      'monsoon' => 'मानसून',
      'obsidian' => 'गहरा पत्थर',
      'parchment' => 'चर्मपत्र',
      'waterfall' => 'झरना',
      'sunrise' => 'सूर्योदय',
      'sunset' => 'सूर्यास्त',
      'dawn' => 'प्रभात',
      'pasture' => 'चरागाह',
      'morning_mist' => 'सुबह की धुंध',
      'olive_grove' => 'जैतून वन',
      'river' => 'नदी',
      'forest' => 'वन',
      'mountain' => 'पर्वत',
      _ => key.split('_').map((String w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' '),
    };
  }

  // ── Worship Courtesy dialog (Home) ────────────────────────────────────────
  String get worshipCourtesyTitle => _t('आराधना शिष्टाचार', 'Worship Courtesy');
  String get worshipCourtesyBody => _t(
      'आराधना सभा चल रही हो सकती है। क्या आप चाहते हैं कि साक्षी वाणी मीडिया की आवाज़ कम कर दे?',
      'Service may be in progress. Would you like Sakshi Vani to lower media volume?');
  String get notNowBtn => _t('अभी नहीं', 'Not now');
  String get openDndSettingsBtn => _t('शांत (DND) सेटिंग्स खोलें', 'Open DND settings');
  String get lowerVolumeBtn => _t('आवाज़ कम करें', 'Lower volume');

  // ── Planner extras ────────────────────────────────────────────────────────
  String planDaysCount(int n) => _t('$n दिन', '$n days');
  String planProgressDays(int done, int total) =>
      _t('$done / $total दिन', '$done / $total days');
  String get planCompleteNote => _t(
      'योजना पूर्ण हुई। जब आप तैयार हों, तब नई पठन योजना चुनें।',
      'Plan complete. Choose a new reading plan whenever you are ready.');
  String todayDayTitle(int dayNum) => _t('आज · दिन $dayNum', 'Today · Day $dayNum');
  String dayLabel(int dayNum) => _t('दिन $dayNum', 'Day $dayNum');
  String get couldNotLoadActivity =>
      _t('गतिविधि लोड नहीं हो सकी।', 'Could not load activity.');
  String get openBibleTooltip => _t('बाइबल खोलें', 'Open Bible');

  // ── Quiz ──────────────────────────────────────────────────────────────────
  String get bibleQuizTitle => _t('बाइबल प्रश्नोत्तरी', 'Bible Quiz');
  String get noQuizQuestions =>
      _t('कोई प्रश्नोत्तरी प्रश्न उपलब्ध नहीं हैं।', 'No quiz questions available.');
  String get quizCompleteTitle => _t('प्रश्नोत्तरी पूर्ण', 'Quiz Complete');
  String quizScoreLabel(int score, int total) =>
      _t('अंक: $score / $total', 'Score: $score / $total');
  String get playAgainBtn => _t('फिर से खेलें', 'Play Again');
  String questionCounter(int current, int total) =>
      _t('प्रश्न $current/$total', 'Question $current/$total');
  String get explanationLabel => _t('व्याख्या', 'Explanation');
  String get finishBtn => _t('समाप्त करें', 'Finish');
  String get nextQuestionBtn => _t('अगला प्रश्न', 'Next Question');

  // ── Global Search extras ──────────────────────────────────────────────────
  String get voiceCommandSearchTooltip =>
      _t('बोलकर आदेश दें या खोजें (TinyASR)', 'Voice command or search (TinyASR)');
  String directJumpLabel(String raw) =>
      _t('“$raw” से सीधा जाएँ', 'Direct jump from “$raw”');
  String get globalSearchEmptyPrompt => _t(
      'गीत (हिंदी/मुंडारी), बाइबल (हिंदी/अंग्रेज़ी), और धर्मशिक्षा खोजने के लिए टाइप करें या माइक दबाएँ — या बोलें “भजन 23” या “गीत 12”।',
      'Type or tap the mic to search songs (HI/Mundari), Bible (HI/EN), and catechism — or say commands like “Psalm 23” or “Geet 12”.');
  String get searchSectionSongs => _t('गीत', 'Songs');
  String get searchSectionBible => _t('बाइबल', 'Bible');
  String get searchSectionCatechism => _t('धर्मशिक्षा', 'Catechism');

  // ── Catechism / Journey / Learn extras ────────────────────────────────────
  String get chapterNotFoundMsg => _t('अध्याय नहीं मिला।', 'Chapter not found.');
  String get editReflectionTooltip => _t('चिंतन संपादित करें', 'Edit reflection');
  String get listenTooltip => _t('सुनें', 'Listen');

  // ── Reader Settings Sheet ─────────────────────────────────────────────────
  String get textSizeLabel => _t('अक्षर आकार', 'Text size');
  String get lineSpacingLabel => _t('पंक्ति अंतराल', 'Line spacing');
  String get letterSpacingLabel => _t('अक्षर अंतराल', 'Letter spacing');
  String get wordSpacingLabel => _t('शब्द अंतराल', 'Word spacing');
  String get fontLabel => _t('फ़ॉन्ट', 'Font');
  String get fontSerif => _t('सेरिफ़', 'Serif');
  String get fontSans => _t('सैंस', 'Sans');
  String get alignmentLabel => _t('संरेखण', 'Alignment');
  String get readingThemeLabel => _t('पठन थीम', 'Reading theme');
  String get themeApp => _t('ऐप', 'App');
  String get themeSepia => _t('सेपिया', 'Sepia');
  String get themeEink => _t('ई-इंक', 'E-ink');
  String get pageModeTitle => _t('पृष्ठ मोड (पलटने के लिए टैप करें)', 'Page mode (tap to turn)');
  String get pageModeSub =>
      _t('कागज़ जैसा पृष्ठ पठन; ई-इंक के लिए उपयुक्त', 'Paper-like paginated reading; ideal with E-ink');
  String get pageFlipTitle => _t('पृष्ठ पलटने का एनीमेशन', 'Page-flip animation');
  String get pageFlipSub => _t('3D पृष्ठ मोड़ (साधारण स्लाइड की जगह)', '3D page turn (vs. plain slide)');
  String get paperTextureTitle => _t('कागज़ की बनावट', 'Paper texture');
  String get paperTextureSub => _t('पठन सतह पर हल्का दानेदार अहसास', 'Subtle grain on the reading surface');
  String get pageTurnSoundTitle => _t('पृष्ठ पलटने की ध्वनि व स्पर्श', 'Page-turn sound & haptics');
  String get pageTurnSoundSub =>
      _t('पृष्ठ पलटते समय हल्की सरसराहट और कंपन', 'A soft rustle + tap when turning pages');
  String get readAloudSpeedLabel => _t('पठन गति', 'Read-aloud speed');

  // ── Voice Search (TinyASR) dialogs & feedback ─────────────────────────────
  String get voiceDefaultTooltip => _t('ऑफ़लाइन ध्वनि खोज (TinyASR)', 'Offline voice search (TinyASR)');
  String get voiceStopTooltip => _t('रोकें और लिखें', 'Stop and transcribe');
  String get voiceDownloadTitle =>
      _t('ऑफ़लाइन ध्वनि पैक डाउनलोड करें?', 'Download offline voice packs?');
  String get voiceDownloadBody => _t(
      'TinyASR (Apache-2.0, ~68 MB) हिंदी और अंग्रेज़ी बोली को बिना इंटरनेट आपके फ़ोन पर ही पहचानता है। एक बार डाउनलोड करें?',
      'TinyASR (Apache-2.0, ~68 MB) runs completely offline on your device for Hindi & English speech-to-text with automatic language detection and word timestamps. Download once?');
  String get voiceDownloadBtn => _t('डाउनलोड करें', 'Download');
  String get voiceDownloadingTitle => _t('TinyASR डाउनलोड हो रहा है…', 'Downloading TinyASR…');
  String get voiceNoSpeechMsg =>
      _t('कोई आवाज़ सुनाई नहीं दी। कृपया फिर से प्रयास करें।', 'No speech detected. Try again.');
  String get voiceMicPermissionMsg =>
      _t('ध्वनि खोज के लिए माइक्रोफ़ोन अनुमति आवश्यक है।', 'Microphone permission is required for voice search.');
  String get voiceRuntimeUnavailableMsg => _t(
      'ऑफ़लाइन TinyASR सुविधा Android (ARM64 व x86_64) पर उपलब्ध है।',
      'Offline TinyASR voice runtime is available on Android (ARM64 & x86_64).');
}
