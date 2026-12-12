/// Supported DigiMama languages: English, Luganda, Swahili.
enum AppLanguage {
  en('en', 'English', 'English', 'Uganda / Global'),
  lg('lg', 'Luganda', 'Oluganda', 'Uganda'),
  sw('sw', 'Swahili', 'Kiswahili', 'East Africa');

  const AppLanguage(this.code, this.englishName, this.nativeName, this.region);
  final String code;
  final String englishName;
  final String nativeName;
  final String region;

  static AppLanguage fromCode(String? code) {
    return AppLanguage.values.firstWhere(
      (l) => l.code == code,
      orElse: () => AppLanguage.en,
    );
  }
}

/// Complete, concise, scannable offline UI strings for English, Luganda, and Swahili.
class AppStrings {
  const AppStrings(this.language);
  final AppLanguage language;

  String get appName => 'DigiMama';

  // Navigation
  String get navHome => switch (language) {
        AppLanguage.en => 'Home',
        AppLanguage.lg => 'Awaka',
        AppLanguage.sw => 'Nyumbani',
      };

  String get navLearn => navConnect;

  String get navConnect => switch (language) {
        AppLanguage.en => 'Connect',
        AppLanguage.lg => 'Kwegatta',
        AppLanguage.sw => 'Ungana',
      };

  String get communityTab => switch (language) {
        AppLanguage.en => 'Community',
        AppLanguage.lg => 'Ekibiina',
        AppLanguage.sw => 'Jamii',
      };

  String get insuranceTab => switch (language) {
        AppLanguage.en => 'Insurance',
        AppLanguage.lg => 'Yinsuwa',
        AppLanguage.sw => 'Bima',
      };

  String get navJourney => switch (language) {
        AppLanguage.en => 'Journey',
        AppLanguage.lg => 'Olugendo',
        AppLanguage.sw => 'Safari',
      };

  String get navCare => switch (language) {
        AppLanguage.en => 'Care',
        AppLanguage.lg => 'Obujjanjabi',
        AppLanguage.sw => 'Huduma',
      };

  String get navProfile => switch (language) {
        AppLanguage.en => 'Profile',
        AppLanguage.lg => 'Ebikukwatako',
        AppLanguage.sw => 'Wasifu',
      };

  // Common
  String get close => switch (language) {
        AppLanguage.en => 'Close',
        AppLanguage.lg => 'Ggalawo',
        AppLanguage.sw => 'Funga',
      };

  String get done => switch (language) {
        AppLanguage.en => 'Done',
        AppLanguage.lg => 'Kiwedde',
        AppLanguage.sw => 'Imekamilika',
      };

  String get edit => switch (language) {
        AppLanguage.en => 'Edit',
        AppLanguage.lg => 'Kyusa',
        AppLanguage.sw => 'Hariri',
      };

  String get askAsha => switch (language) {
        AppLanguage.en => 'Ask Asha',
        AppLanguage.lg => 'Buuza Asha',
        AppLanguage.sw => 'Uliza Asha',
      };

  String weekLabel(int week) => switch (language) {
        AppLanguage.en => 'Week $week',
        AppLanguage.lg => 'Wiiki $week',
        AppLanguage.sw => 'Wiki $week',
      };

  // Onboarding (concise & clean)
  String get welcomeTitle => switch (language) {
        AppLanguage.en => 'Welcome to DigiMama',
        AppLanguage.lg => 'Tukwanirizza ku DigiMama',
        AppLanguage.sw => 'Karibu DigiMama',
      };

  String get welcomeTagline => switch (language) {
        AppLanguage.en => 'Your warm offline maternal companion.',
        AppLanguage.lg => 'Omuyambi wo ku lubuto awatali yintaneeti.',
        AppLanguage.sw => 'Msaidizi wako wa afya ya mama bila mtandao.',
      };

  String get getStarted => switch (language) {
        AppLanguage.en => 'Get Started',
        AppLanguage.lg => 'Tandika',
        AppLanguage.sw => 'Anza',
      };

  String get continueLabel => switch (language) {
        AppLanguage.en => 'Continue',
        AppLanguage.lg => 'Genda mu maaso',
        AppLanguage.sw => 'Endelea',
      };

  String get skipForNow => switch (language) {
        AppLanguage.en => 'Skip',
        AppLanguage.lg => 'Buuka',
        AppLanguage.sw => 'Ruka',
      };

  String get chooseLanguage => switch (language) {
        AppLanguage.en => 'Choose language',
        AppLanguage.lg => 'Londa olulimi',
        AppLanguage.sw => 'Chagua lugha',
      };

  String get chooseLanguageSub => switch (language) {
        AppLanguage.en => 'Switch anytime in Profile.',
        AppLanguage.lg => 'Oyinza okukyusa ekiseera kyonna.',
        AppLanguage.sw => 'Badilisha wakati wowote.',
      };

  String get yourStageTitle => switch (language) {
        AppLanguage.en => 'Your stage',
        AppLanguage.lg => 'Oli wa kati?',
        AppLanguage.sw => 'Hatua yako',
      };

  String get stagePregnant => switch (language) {
        AppLanguage.en => 'Pregnant',
        AppLanguage.lg => 'Ndi mulwadde',
        AppLanguage.sw => 'Mjamzito',
      };

  String get stagePostpartum => switch (language) {
        AppLanguage.en => 'New Mom',
        AppLanguage.lg => 'Nzaalira ddala',
        AppLanguage.sw => 'Mama Mpya',
      };

  String get stageBabyCare => switch (language) {
        AppLanguage.en => 'Baby Care',
        AppLanguage.lg => 'Nkuza omwana',
        AppLanguage.sw => 'Malezi ya Mtoto',
      };

  String get stageHealthInfo => switch (language) {
        AppLanguage.en => 'Health Info',
        AppLanguage.lg => 'Amagezi',
        AppLanguage.sw => 'Elimu ya Afya',
      };

  String get personalizeTitle => switch (language) {
        AppLanguage.en => 'About you',
        AppLanguage.lg => 'Ebikukwatako',
        AppLanguage.sw => 'Kuhusu wewe',
      };

  String get preferredNameHint => switch (language) {
        AppLanguage.en => 'Your name (e.g. Sarah)',
        AppLanguage.lg => 'Erinnya lyo (ng. Sarah)',
        AppLanguage.sw => 'Jina lako (mf. Sarah)',
      };

  String get dueDateLabel => switch (language) {
        AppLanguage.en => 'Estimated due date',
        AppLanguage.lg => 'Ennaku z\'okuzaala',
        AppLanguage.sw => 'Tarehe ya kujifungua',
      };

  String get voiceSetupTitle => switch (language) {
        AppLanguage.en => 'Voice & comfort',
        AppLanguage.lg => 'Eddoboozi',
        AppLanguage.sw => 'Sauti na faraja',
      };

  String get voiceChatLabel => switch (language) {
        AppLanguage.en => 'Voice chat with Asha',
        AppLanguage.lg => 'Okwogera ne Asha',
        AppLanguage.sw => 'Ongea na Asha',
      };

  String get readAloudLabel => switch (language) {
        AppLanguage.en => 'Read tips aloud',
        AppLanguage.lg => 'Soma amagezi mu ddoboozi',
        AppLanguage.sw => 'Soma ushauri kwa sauti',
      };

  String get remindersLabel => switch (language) {
        AppLanguage.en => 'Visit reminders',
        AppLanguage.lg => 'Okujjukiza eddwaliro',
        AppLanguage.sw => 'Vikumbusho vya kliniki',
      };

  String readyTitle(String name) => switch (language) {
        AppLanguage.en => 'You\'re ready, $name!',
        AppLanguage.lg => 'Oli mwetegefu, $name!',
        AppLanguage.sw => 'Uko tayari, $name!',
      };

  String get openDashboard => switch (language) {
        AppLanguage.en => 'Open DigiMama',
        AppLanguage.lg => 'Ggulawo DigiMama',
        AppLanguage.sw => 'Fungua DigiMama',
      };

  String get offlineFirstBadge => switch (language) {
        AppLanguage.en => 'Works offline',
        AppLanguage.lg => 'Ekola awatali yintaneeti',
        AppLanguage.sw => 'Bila mtandao',
      };

  // Home Dashboard
  String greeting(String name) => switch (language) {
        AppLanguage.en => 'Hello, $name',
        AppLanguage.lg => 'Oli otya, $name',
        AppLanguage.sw => 'Habari, $name',
      };

  String get babyGrowthOverview => switch (language) {
        AppLanguage.en => 'Baby growth\nOverview',
        AppLanguage.lg => 'Enkula y\'omwana\nMu bufunze',
        AppLanguage.sw => 'Ukuaji wa mtoto\nMuhtasari',
      };

  String get timeframeMonth => switch (language) {
        AppLanguage.en => 'Month',
        AppLanguage.lg => 'Omwezi',
        AppLanguage.sw => 'Mwezi',
      };

  String get timeframeWeek => switch (language) {
        AppLanguage.en => 'Week',
        AppLanguage.lg => 'Wiiki',
        AppLanguage.sw => 'Wiki',
      };

  String get timeframeTrimester => switch (language) {
        AppLanguage.en => 'Trimester',
        AppLanguage.lg => 'Ekitundu',
        AppLanguage.sw => 'Muhula',
      };

  String get remaining => switch (language) {
        AppLanguage.en => 'Remaining',
        AppLanguage.lg => 'Ebisigadde',
        AppLanguage.sw => 'Zilizobaki',
      };

  String get completed => switch (language) {
        AppLanguage.en => 'Completed',
        AppLanguage.lg => 'Eziweddeko',
        AppLanguage.sw => 'Zilizokamilika',
      };

  String get weeks => switch (language) {
        AppLanguage.en => 'Weeks',
        AppLanguage.lg => 'Wiiki',
        AppLanguage.sw => 'Wiki',
      };

  String get days => switch (language) {
        AppLanguage.en => 'Days',
        AppLanguage.lg => 'Ennaku',
        AppLanguage.sw => 'Siku',
      };

  String get aiSmartInsights => switch (language) {
        AppLanguage.en => 'AI Smart\nPregnancy Insights',
        AppLanguage.lg => 'Amagezi ga Asha\nKu lubuto lwo',
        AppLanguage.sw => 'Ushauri wa Asha\nWa Ujauzito',
      };

  String get aiHealthAssistant => switch (language) {
        AppLanguage.en => 'Asha Health\nCompanion',
        AppLanguage.lg => 'Asha Omuyambi\nW\'obulamu',
        AppLanguage.sw => 'Asha Msaidizi\nWa Afya',
      };

  String get babyGrowthTracker => switch (language) {
        AppLanguage.en => 'Baby Growth\nTracker',
        AppLanguage.lg => 'Enkula\nY\'omwana',
        AppLanguage.sw => 'Ufuatiliaji\nWa Mtoto',
      };

  // Asha Companion
  String get meetAsha => switch (language) {
        AppLanguage.en => 'Meet Asha',
        AppLanguage.lg => 'Sisisinkana Asha',
        AppLanguage.sw => 'Kutana na Asha',
      };

  String get yourCompanion => switch (language) {
        AppLanguage.en => 'Your companion',
        AppLanguage.lg => 'Omuyambi wo',
        AppLanguage.sw => 'Msaidizi wako',
      };

  String get askAnything => switch (language) {
        AppLanguage.en => 'Ask anything about your pregnancy..',
        AppLanguage.lg => 'Buuza ekintu kyonna ku lubuto lwo..',
        AppLanguage.sw => 'Uliza chochote kuhusu ujauzito wako..',
      };

  String get ashaSubtitle => switch (language) {
        AppLanguage.en => 'Growth, wellbeing & reaching care',
        AppLanguage.lg => 'Enkula, obulamu n\'okutuuka ku ddwaliro',
        AppLanguage.sw => 'Ukuaji, afya na kufikia huduma',
      };

  String get typeHere => switch (language) {
        AppLanguage.en => 'Type here...',
        AppLanguage.lg => 'Wandiika wano...',
        AppLanguage.sw => 'Andika hapa...',
      };

  String get ashaDisclaimer => switch (language) {
        AppLanguage.en => 'General guidance only — not medical advice.',
        AppLanguage.lg => 'Obulagirizi obw\'awamu bwokka — si musawo.',
        AppLanguage.sw => 'Mwongozo wa jumla tu — si ushauri wa daktari.',
      };

  // Insights & Learning
  String get aiInsights => switch (language) {
        AppLanguage.en => 'AI Insights',
        AppLanguage.lg => 'Amagezi',
        AppLanguage.sw => 'Ushauri',
      };

  String get aiPregnancyInsights => switch (language) {
        AppLanguage.en => 'AI Pregnancy\nInsights',
        AppLanguage.lg => 'Amagezi\nKu Lubuto',
        AppLanguage.sw => 'Ushauri wa\nUjauzito',
      };

  String get learningJourney => switch (language) {
        AppLanguage.en => 'Lessons',
        AppLanguage.lg => 'Amasomo',
        AppLanguage.sw => 'Masomo',
      };

  String get nutritionTab => switch (language) {
        AppLanguage.en => 'Nutrition',
        AppLanguage.lg => 'Emmere',
        AppLanguage.sw => 'Lishe',
      };

  String get growthTab => switch (language) {
        AppLanguage.en => 'Growth',
        AppLanguage.lg => 'Enkula',
        AppLanguage.sw => 'Ukuaji',
      };

  // Care Journey
  String get yourCareJourney => switch (language) {
        AppLanguage.en => 'Your care\njourney',
        AppLanguage.lg => 'Olugendo lwo\nlw\'obujjanjabi',
        AppLanguage.sw => 'Safari yako\nya huduma',
      };

  String get corePrinciple => switch (language) {
        AppLanguage.en => 'We help you reach care.',
        AppLanguage.lg => 'Tukuyamba okutuuka ku bujjanjabi.',
        AppLanguage.sw => 'Tunakusaidia kufikia huduma.',
      };

  String get antenatalProgress => switch (language) {
        AppLanguage.en => 'Antenatal Progress',
        AppLanguage.lg => 'Olugendo lw\'olubuto',
        AppLanguage.sw => 'Maendeleo ya Kliniki',
      };

  String get needTransportTitle => switch (language) {
        AppLanguage.en => 'Need help getting to clinic?',
        AppLanguage.lg => 'Weetaaga obuyambi okutuuka ku ddwaliro?',
        AppLanguage.sw => 'Unahitaji usafiri kwenda kliniki?',
      };

  String get transportSupportBtn => switch (language) {
        AppLanguage.en => 'Transport help',
        AppLanguage.lg => 'Obuyambi bw\'entambula',
        AppLanguage.sw => 'Usaidizi wa usafiri',
      };

  String get contactCareTeamBtn => switch (language) {
        AppLanguage.en => 'Care team',
        AppLanguage.lg => 'Abasawo',
        AppLanguage.sw => 'Timu ya afya',
      };

  // Care / Providers
  String get verifiedCare => switch (language) {
        AppLanguage.en => 'VERIFIED CARE',
        AppLanguage.lg => 'OBUJJANJABI OBW\'ESIGIKA',
        AppLanguage.sw => 'HUDUMA ZILIZOTHIBITISHWA',
      };

  String get findCareYouCanTrust => switch (language) {
        AppLanguage.en => 'Find care\nyou can trust',
        AppLanguage.lg => 'Zuula abasawo\nb\'oyinza okwesiga',
        AppLanguage.sw => 'Pata huduma\nunayoweza kuamini',
      };

  String get searchProvidersHint => switch (language) {
        AppLanguage.en => 'Search midwife or clinic',
        AppLanguage.lg => 'Noonya omuzaalisa oba ddwaliro',
        AppLanguage.sw => 'Tafuta mkunga au kliniki',
      };

  String get requestVisit => switch (language) {
        AppLanguage.en => 'Request visit',
        AppLanguage.lg => 'Saba okukyala',
        AppLanguage.sw => 'Omba miadi',
      };

  String get viewProfile => switch (language) {
        AppLanguage.en => 'View profile',
        AppLanguage.lg => 'Laba ebimukwatako',
        AppLanguage.sw => 'Tazama wasifu',
      };

  // Profile & Mama Support
  String get languageSection => switch (language) {
        AppLanguage.en => 'LANGUAGE',
        AppLanguage.lg => 'OLULIMI',
        AppLanguage.sw => 'LUGHA',
      };

  String get voicePacksBtn => switch (language) {
        AppLanguage.en => 'Offline Voice Packs',
        AppLanguage.lg => 'Amaloboozi ga Offline',
        AppLanguage.sw => 'Vifurushi vya Sauti',
      };

  String get mamaSupportTitle => switch (language) {
        AppLanguage.en => 'Mama Support',
        AppLanguage.lg => 'Obuyambi bwa Maama',
        AppLanguage.sw => 'Msaada wa Mama',
      };

  String get chwCardTitle => switch (language) {
        AppLanguage.en => 'Health Worker',
        AppLanguage.lg => 'Musawo w\'Ekyalo',
        AppLanguage.sw => 'Mhudumu wa Afya',
      };

  String get transportCardTitle => switch (language) {
        AppLanguage.en => 'Clinic Transport',
        AppLanguage.lg => 'Entambula',
        AppLanguage.sw => 'Usafiri wa Kliniki',
      };

  String get requestPrivateHelp => switch (language) {
        AppLanguage.en => 'Request private help',
        AppLanguage.lg => 'Saba obuyambi mu kyama',
        AppLanguage.sw => 'Omba msaada wa siri',
      };

  String get saveRequestBtn => switch (language) {
        AppLanguage.en => 'Save Request',
        AppLanguage.lg => 'Tereka Okusaba',
        AppLanguage.sw => 'Hifadhi Ombi',
      };

  String get privacySection => switch (language) {
        AppLanguage.en => 'PRIVACY & DATA',
        AppLanguage.lg => 'OBUKUUZI',
        AppLanguage.sw => 'FARAGHA NA DATA',
      };

  // Urgent Banner (concise & clear)
  String get urgentTitle => switch (language) {
        AppLanguage.en => 'Urgent warning signs?',
        AppLanguage.lg => 'Obubonero obw\'akabi?',
        AppLanguage.sw => 'Dalili za hatari?',
      };

  String get urgentBody => switch (language) {
        AppLanguage.en =>
          'Heavy bleeding, severe headache, fever, fits, or less baby movement: go to the nearest hospital immediately.',
        AppLanguage.lg =>
          'Omusaayi mungi, omutwe oguluma nnyo, omusujja, oba omwana okulekera okusamba: genda mangu mu ddwaliro.',
        AppLanguage.sw =>
          'Damu nyingi, maumivu makali ya kichwa, homa, au mtoto kutocheza: nenda hospitali haraka.',
      };

  // Home Dashboard localized copy
  String trimesterFullLabel(int trimester) => switch (language) {
        AppLanguage.en => switch (trimester) {
            1 => '1st Trimester',
            2 => '2nd Trimester',
            _ => '3rd Trimester',
          },
        AppLanguage.lg => switch (trimester) {
            1 => 'Ekitundu 1',
            2 => 'Ekitundu 2',
            _ => 'Ekitundu 3',
          },
        AppLanguage.sw => switch (trimester) {
            1 => 'Muhula wa 1',
            2 => 'Muhula wa 2',
            _ => 'Muhula wa 3',
          },
      };

  String weeksLeftLabel(int remainingWeeks) => switch (language) {
        AppLanguage.en => '$remainingWeeks weeks left',
        AppLanguage.lg => 'Wiiki $remainingWeeks zisigadde',
        AppLanguage.sw => 'Wiki $remainingWeeks zimebaki',
      };

  String babySizeLabel(int week) {
    if (language == AppLanguage.lg) {
      if (week <= 8) return 'Enkula y\'ekijanjaalo';
      if (week <= 12) return 'Enkula y\'enniimu';
      if (week <= 16) return 'Enkula ya ovakedo';
      if (week <= 20) return 'Enkula y\'ekivuuvu';
      if (week <= 24) return 'Enkula y\'ekisooli';
      if (week <= 28) return 'Enkula y\'ebiringanya';
      if (week <= 32) return 'Enkula y\'ensujju';
      if (week <= 36) return 'Enkula y\'eppaapaali';
      return 'Enkula y\'owuuta';
    }
    if (language == AppLanguage.sw) {
      if (week <= 8) return 'Ukubwa wa haragwe';
      if (week <= 12) return 'Ukubwa wa ndimu';
      if (week <= 16) return 'Ukubwa wa parachichi';
      if (week <= 20) return 'Ukubwa wa ndizi';
      if (week <= 24) return 'Ukubwa wa hindi';
      if (week <= 28) return 'Ukubwa wa bilinganya';
      if (week <= 32) return 'Ukubwa wa boga';
      if (week <= 36) return 'Ukubwa wa papai';
      return 'Ukubwa wa tikiti maji';
    }
    if (week <= 8) return 'Size of a bean';
    if (week <= 12) return 'Size of a lime';
    if (week <= 16) return 'Size of an avocado';
    if (week <= 20) return 'Size of a sweet banana';
    if (week <= 24) return 'Size of an ear of maize';
    if (week <= 28) return 'Size of an eggplant';
    if (week <= 32) return 'Size of a squash';
    if (week <= 36) return 'Size of a papaya';
    return 'Size of a watermelon';
  }

  String get crushingItLine1 => switch (language) {
        AppLanguage.en => 'You\'re',
        AppLanguage.lg => 'Okola',
        AppLanguage.sw => 'Unafanya',
      };

  String get crushingItLine2 => switch (language) {
        AppLanguage.en => 'crushing it',
        AppLanguage.lg => 'bulungi nnyo',
        AppLanguage.sw => 'vizuri sana',
      };

  String get crushingItSubtitle => switch (language) {
        AppLanguage.en => 'Your baby is growing\nhealthy and strong.',
        AppLanguage.lg => 'Omwana wo akula\nbulungi era nga mugumu.',
        AppLanguage.sw => 'Mtoto wako anakua\nmwenye afya na nguvu.',
      };

  String get viewDetail => switch (language) {
        AppLanguage.en => 'View Detail',
        AppLanguage.lg => 'Laba Ebisingawo',
        AppLanguage.sw => 'Tazama Maelezo',
      };

  String get tapAshaToTalk => switch (language) {
        AppLanguage.en => 'Tap Asha to talk',
        AppLanguage.lg => 'Koona ku Asha mwogere',
        AppLanguage.sw => 'Gusa Asha kuzungumza',
      };

  String get mindDumpLabel => switch (language) {
        AppLanguage.en => 'Mind Dump',
        AppLanguage.lg => 'Wummuza Obwongo',
        AppLanguage.sw => 'Tua Mawazo',
      };

  String updatesFor(String name) => switch (language) {
        AppLanguage.en => 'Updates for $name',
        AppLanguage.lg => 'Ebipya bya $name',
        AppLanguage.sw => 'Taarifa za $name',
      };

  // Pregnancy week & due date (chosen on the home screen)
  String get howFarAlongTitle => switch (language) {
    AppLanguage.en => 'How far along are you?',
    AppLanguage.lg => 'Olubuto lwo lwa wiiki mmeka?',
    AppLanguage.sw => 'Una mimba ya wiki ngapi?',
  };

  String get howFarAlongPrompt => switch (language) {
    AppLanguage.en =>
      'Tell Asha so she can estimate when your baby will arrive',
    AppLanguage.lg => 'Buulira Asha akubalirire omwana wo lw\'anajja',
    AppLanguage.sw => 'Mwambie Asha akadirie mtoto wako atazaliwa lini',
  };

  String dueAround(String date) => switch (language) {
    AppLanguage.en => 'Due around $date',
    AppLanguage.lg => 'Ojja kuzaala nga $date',
    AppLanguage.sw => 'Utajifungua karibu $date',
  };

  String get changeLabel => switch (language) {
    AppLanguage.en => 'Change',
    AppLanguage.lg => 'Kyusa',
    AppLanguage.sw => 'Badilisha',
  };

  String get saveLabel => switch (language) {
    AppLanguage.en => 'Save',
    AppLanguage.lg => 'Tereka',
    AppLanguage.sw => 'Hifadhi',
  };

  String get thisWeekLabel => switch (language) {
    AppLanguage.en => 'This week',
    AppLanguage.lg => 'Wiiki eno',
    AppLanguage.sw => 'Wiki hii',
  };

  String get seeAll => switch (language) {
    AppLanguage.en => 'See all',
    AppLanguage.lg => 'Laba byonna',
    AppLanguage.sw => 'Ona zote',
  };

  String get optionWeeksPregnant => switch (language) {
    AppLanguage.en => 'Weeks',
    AppLanguage.lg => 'Wiiki',
    AppLanguage.sw => 'Wiki',
  };

  String get estimateNote => switch (language) {
    AppLanguage.en =>
      'This is an estimate. A scan at your health facility can confirm it.',
    AppLanguage.lg =>
      'Kino kiteeberezo. Sikaani ku ddwaliro esobola okukikakasa.',
    AppLanguage.sw =>
      'Haya ni makadirio. Skani kwenye kituo cha afya inaweza kuthibitisha.',
  };

  String get optionMonthsPregnant => switch (language) {
    AppLanguage.en => 'Months',
    AppLanguage.lg => 'Emyezi',
    AppLanguage.sw => 'Miezi',
  };

  String weeksCount(int n) => switch (language) {
    AppLanguage.en => n == 1 ? '1 week' : '$n weeks',
    AppLanguage.lg => 'Wiiki $n',
    AppLanguage.sw => 'Wiki $n',
  };

  String monthsCount(int n) => switch (language) {
    AppLanguage.en => n == 1 ? '1 month' : '$n months',
    AppLanguage.lg => n == 1 ? 'Omwezi 1' : 'Emyezi $n',
    AppLanguage.sw => n == 1 ? 'Mwezi 1' : 'Miezi $n',
  };

  String get pregnantLabel => switch (language) {
    AppLanguage.en => 'pregnant',
    AppLanguage.lg => 'olubuto',
    AppLanguage.sw => 'mjamzito',
  };

  String get savedWeekTitle => switch (language) {
    AppLanguage.en => 'Saved! Asha will follow your pregnancy week by week.',
    AppLanguage.lg =>
      'Kitereddwa! Asha ajja kugoberera olubuto lwo buli wiiki.',
    AppLanguage.sw => 'Imehifadhiwa! Asha atafuatilia ujauzito wako kila wiki.',
  };

  String get seeWhatToDo => switch (language) {
    AppLanguage.en => 'See what to do & eat this week',
    AppLanguage.lg => 'Laba by\'okola n\'by\'olya wiiki eno',
    AppLanguage.sw => 'Ona cha kufanya na kula wiki hii',
  };

  String get backToHome => switch (language) {
    AppLanguage.en => 'Back to home',
    AppLanguage.lg => 'Ddayo awaka',
    AppLanguage.sw => 'Rudi nyumbani',
  };

  String get whatToDo => switch (language) {
    AppLanguage.en => 'What to do',
    AppLanguage.lg => 'By\'okola',
    AppLanguage.sw => 'Cha kufanya',
  };

  String get whatToEat => switch (language) {
    AppLanguage.en => 'What to eat',
    AppLanguage.lg => 'By\'olya',
    AppLanguage.sw => 'Cha kula',
  };

  String get imPregnant => switch (language) {
    AppLanguage.en => 'I\'m pregnant',
    AppLanguage.lg => 'Ndi lubuto',
    AppLanguage.sw => 'Nina mimba',
  };

  String get babyIsBorn => switch (language) {
    AppLanguage.en => 'My baby is born',
    AppLanguage.lg => 'Omwana azaaliddwa',
    AppLanguage.sw => 'Mtoto amezaliwa',
  };

  String get howOldIsBaby => switch (language) {
    AppLanguage.en => 'How old is your baby?',
    AppLanguage.lg => 'Omwana wo awezezza bbanga ki?',
    AppLanguage.sw => 'Mtoto wako ana umri gani?',
  };

  String get oldLabel => switch (language) {
    AppLanguage.en => 'old',
    AppLanguage.lg => 'obukulu',
    AppLanguage.sw => 'umri',
  };

  String get babyBirthdayLabel => switch (language) {
    AppLanguage.en => 'Baby\'s birthday (about)',
    AppLanguage.lg => 'Olunaku omwana lwe yazaalibwa (nga)',
    AppLanguage.sw => 'Siku ya kuzaliwa ya mtoto (takriban)',
  };

  String babyAge(int weeks) => switch (language) {
    AppLanguage.en => weeks < 1
        ? 'Baby is under 1 week old'
        : 'Baby is ${weeks == 1 ? '1 week' : '$weeks weeks'} old',
    AppLanguage.lg => 'Omwana wa wiiki $weeks',
    AppLanguage.sw => 'Mtoto ana wiki $weeks',
  };

  String get firstYearNote => switch (language) {
    AppLanguage.en => 'Asha guides you until your baby\'s first birthday',
    AppLanguage.lg => 'Asha akulung\'amya okutuusa omwana lw\'aweza omwaka',
    AppLanguage.sw => 'Asha atakuongoza hadi mtoto atimize mwaka mmoja',
  };

  String get savedBabyTitle => switch (language) {
    AppLanguage.en => 'Saved! Asha will follow you and your baby week by week.',
    AppLanguage.lg => 'Kitereddwa! Asha ajja kubagoberera ggwe n\'omwana buli wiiki.',
    AppLanguage.sw => 'Imehifadhiwa! Asha atakufuatilia wewe na mtoto kila wiki.',
  };

  String get homeTitlePostpartum => switch (language) {
    AppLanguage.en => 'Your recovery\n& baby',
    AppLanguage.lg => 'Okuwona kwo\nn\'omwana',
    AppLanguage.sw => 'Kupona kwako\nna mtoto',
  };

  String get homeTitleBabyCare => switch (language) {
    AppLanguage.en => 'Your baby\'s\nfirst year',
    AppLanguage.lg => 'Omwaka ogusooka\ngw\'omwana',
    AppLanguage.sw => 'Mwaka wa kwanza\nwa mtoto',
  };

  String get homeTitleHealth => switch (language) {
    AppLanguage.en => 'Your health\nguide',
    AppLanguage.lg => 'Obulamu\nbwo',
    AppLanguage.sw => 'Mwongozo wa\nafya yako',
  };

  String get babyLabel => switch (language) {
    AppLanguage.en => 'Baby',
    AppLanguage.lg => 'Omwana',
    AppLanguage.sw => 'Mtoto',
  };

  String get weeksOld => switch (language) {
    AppLanguage.en => 'weeks old',
    AppLanguage.lg => 'wiiki',
    AppLanguage.sw => 'wiki',
  };

  String get nextCheckLabel => switch (language) {
    AppLanguage.en => 'Next check',
    AppLanguage.lg => 'Okukeberwa',
    AppLanguage.sw => 'Ukaguzi ujao',
  };

  String get inDaysLabel => switch (language) {
    AppLanguage.en => 'in days',
    AppLanguage.lg => 'mu nnaku',
    AppLanguage.sw => 'kwa siku',
  };

  String get healthBarTitle => switch (language) {
    AppLanguage.en => 'Pregnant or have a baby?',
    AppLanguage.lg => 'Oli lubuto oba olina omwana?',
    AppLanguage.sw => 'Una mimba au una mtoto?',
  };

  String get healthBarSubtitle => switch (language) {
    AppLanguage.en => 'Tell Asha to get week-by-week guidance',
    AppLanguage.lg => 'Buulira Asha akulung\'amye buli wiiki',
    AppLanguage.sw => 'Mwambie Asha upate mwongozo kila wiki',
  };
}
