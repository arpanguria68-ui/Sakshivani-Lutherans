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

  // ── Bible / Songs / Catechism / Search / Planner / Favorites chrome ──────
  String get bibleReaderHeading => _t('बाइबल पठन', 'Bible Reader');
  String get bibleReaderSubtitle => _t('ऑफ़लाइन हिंदी + अंग्रेज़ी पठन', 'Offline Hindi + English with share support');
  String get songsSubtitle => _t('शीर्षक, पंक्ति या रोमन हिंदी से खोजें', 'Smart search — title, lyric, or romanised Hindi');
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
}
