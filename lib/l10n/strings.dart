// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'strings_bn.dart';
import 'strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings)!;
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
  ];

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @services.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get services;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @guest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get guest;

  /// No description provided for @continueGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get continueGuest;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Government services, within reach.'**
  String get tagline;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to NirdeshLink'**
  String get welcome;

  /// No description provided for @intro.
  ///
  /// In en, this message translates to:
  /// **'Find a service, check official guidance, or ask a question in your own words.'**
  String get intro;

  /// No description provided for @disclaimer.
  ///
  /// In en, this message translates to:
  /// **'NirdeshLink AI is an independent information and guidance platform. It is not a government authority. Always confirm important requirements with the responsible official department.'**
  String get disclaimer;

  /// No description provided for @discover.
  ///
  /// In en, this message translates to:
  /// **'Find your service'**
  String get discover;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'How can we help today?'**
  String get greeting;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search by service or keyword'**
  String get search;

  /// No description provided for @browse.
  ///
  /// In en, this message translates to:
  /// **'Browse services'**
  String get browse;

  /// No description provided for @popular.
  ///
  /// In en, this message translates to:
  /// **'Popular services'**
  String get popular;

  /// No description provided for @voiceAction.
  ///
  /// In en, this message translates to:
  /// **'Talk to Nirdesh'**
  String get voiceAction;

  /// No description provided for @voiceIntro.
  ///
  /// In en, this message translates to:
  /// **'Describe your situation in your own words.'**
  String get voiceIntro;

  /// No description provided for @ask.
  ///
  /// In en, this message translates to:
  /// **'Ask Nirdesh AI'**
  String get ask;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No matching services. Try another word.'**
  String get noResults;

  /// No description provided for @preparing.
  ///
  /// In en, this message translates to:
  /// **'Information being prepared'**
  String get preparing;

  /// No description provided for @noEvidence.
  ///
  /// In en, this message translates to:
  /// **'Reviewed information for this section is not available yet.'**
  String get noEvidence;

  /// No description provided for @official.
  ///
  /// In en, this message translates to:
  /// **'Official portal'**
  String get official;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// No description provided for @documents.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get documents;

  /// No description provided for @fees.
  ///
  /// In en, this message translates to:
  /// **'Fees'**
  String get fees;

  /// No description provided for @eligibility.
  ///
  /// In en, this message translates to:
  /// **'Eligibility'**
  String get eligibility;

  /// No description provided for @collection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get collection;

  /// No description provided for @videos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get videos;

  /// No description provided for @faq.
  ///
  /// In en, this message translates to:
  /// **'FAQs'**
  String get faq;

  /// No description provided for @reviewed.
  ///
  /// In en, this message translates to:
  /// **'Reviewed'**
  String get reviewed;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save guide'**
  String get save;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @clearSaved.
  ///
  /// In en, this message translates to:
  /// **'Clear saved items'**
  String get clearSaved;

  /// No description provided for @emptySaved.
  ///
  /// In en, this message translates to:
  /// **'Your saved guides and videos will appear here.'**
  String get emptySaved;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get terms;

  /// No description provided for @sensitive.
  ///
  /// In en, this message translates to:
  /// **'Keep identity numbers, passwords and one-time codes out of chat and recordings.'**
  String get sensitive;

  /// No description provided for @privacyInfo.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks and settings stay on this device. Chat is held in memory for this session. Sending a question or recording sends it to the configured processing service.'**
  String get privacyInfo;

  /// No description provided for @largeText.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get largeText;

  /// No description provided for @playback.
  ///
  /// In en, this message translates to:
  /// **'Show spoken answer controls'**
  String get playback;

  /// No description provided for @clearChat.
  ///
  /// In en, this message translates to:
  /// **'Clear conversation'**
  String get clearChat;

  /// No description provided for @updates.
  ///
  /// In en, this message translates to:
  /// **'Service updates'**
  String get updates;

  /// No description provided for @noUpdates.
  ///
  /// In en, this message translates to:
  /// **'No reviewed updates yet.'**
  String get noUpdates;

  /// No description provided for @inAppUpdates.
  ///
  /// In en, this message translates to:
  /// **'Show updates on Home'**
  String get inAppUpdates;

  /// No description provided for @noVideos.
  ///
  /// In en, this message translates to:
  /// **'Reviewed tutorials will appear here.'**
  String get noVideos;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Live information is unavailable. You can still browse the directory.'**
  String get offline;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @question.
  ///
  /// In en, this message translates to:
  /// **'Type your question'**
  String get question;

  /// No description provided for @suggest.
  ///
  /// In en, this message translates to:
  /// **'Where do I start?'**
  String get suggest;

  /// No description provided for @suggestPassport.
  ///
  /// In en, this message translates to:
  /// **'Where do I start my passport application?'**
  String get suggestPassport;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @text.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get text;

  /// No description provided for @voice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voice;

  /// No description provided for @micConsent.
  ///
  /// In en, this message translates to:
  /// **'Allow a recording for transcription? Audio will be sent to the configured speech provider when you finish. Cancel to discard it.'**
  String get micConsent;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get allow;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @record.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get record;

  /// No description provided for @recording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get recording;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @transcribing.
  ///
  /// In en, this message translates to:
  /// **'Transcribing…'**
  String get transcribing;

  /// No description provided for @transcript.
  ///
  /// In en, this message translates to:
  /// **'Review and edit transcript'**
  String get transcript;

  /// No description provided for @denied.
  ///
  /// In en, this message translates to:
  /// **'Microphone unavailable. Check device permissions or type a question.'**
  String get denied;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Service unavailable. Please try again.'**
  String get unavailable;

  /// No description provided for @thinking.
  ///
  /// In en, this message translates to:
  /// **'Finding guidance…'**
  String get thinking;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @learn.
  ///
  /// In en, this message translates to:
  /// **'Nirdesh Learn'**
  String get learn;

  /// No description provided for @officialVideo.
  ///
  /// In en, this message translates to:
  /// **'Official channel'**
  String get officialVideo;

  /// No description provided for @independentVideo.
  ///
  /// In en, this message translates to:
  /// **'Independent tutorial'**
  String get independentVideo;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About NirdeshLink AI'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @demo.
  ///
  /// In en, this message translates to:
  /// **'Local development assistant'**
  String get demo;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Source verified'**
  String get verified;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get selectLanguage;

  /// No description provided for @guestLibrary.
  ///
  /// In en, this message translates to:
  /// **'Guest library'**
  String get guestLibrary;

  /// No description provided for @context.
  ///
  /// In en, this message translates to:
  /// **'Service context'**
  String get context;

  /// No description provided for @guide.
  ///
  /// In en, this message translates to:
  /// **'Service guide'**
  String get guide;

  /// No description provided for @answerNotice.
  ///
  /// In en, this message translates to:
  /// **'AI guidance is not an official decision.'**
  String get answerNotice;

  /// No description provided for @latest.
  ///
  /// In en, this message translates to:
  /// **'Recently reviewed'**
  String get latest;

  /// No description provided for @confirmClear.
  ///
  /// In en, this message translates to:
  /// **'Remove all items from this device?'**
  String get confirmClear;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settings;

  /// No description provided for @sources.
  ///
  /// In en, this message translates to:
  /// **'Official sources'**
  String get sources;

  /// No description provided for @welcomeChat.
  ///
  /// In en, this message translates to:
  /// **'What would you like help with?'**
  String get welcomeChat;

  /// No description provided for @repeatVoice.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get repeatVoice;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @browseIntro.
  ///
  /// In en, this message translates to:
  /// **'Explore identity, travel, land and other services.'**
  String get browseIntro;

  /// No description provided for @speakTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you need'**
  String get speakTitle;

  /// No description provided for @ready.
  ///
  /// In en, this message translates to:
  /// **'Ready to listen'**
  String get ready;

  /// No description provided for @noService.
  ///
  /// In en, this message translates to:
  /// **'Service not found'**
  String get noService;

  /// No description provided for @speechTrial.
  ///
  /// In en, this message translates to:
  /// **'Local speech trial · Check the transcript carefully, especially for Bangla or mixed speech.'**
  String get speechTrial;

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Recording requires a connected speech service. You can still type a question.'**
  String get voiceUnavailable;

  /// No description provided for @chatCleared.
  ///
  /// In en, this message translates to:
  /// **'Conversation cleared'**
  String get chatCleared;

  /// No description provided for @stepsCount.
  ///
  /// In en, this message translates to:
  /// **'steps'**
  String get stepsCount;

  /// No description provided for @stepLabel.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get stepLabel;

  /// No description provided for @visualGuide.
  ///
  /// In en, this message translates to:
  /// **'Step by step with screenshots'**
  String get visualGuide;

  /// No description provided for @noVisual.
  ///
  /// In en, this message translates to:
  /// **'A screenshot guide is not available for this service yet.'**
  String get noVisual;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @capturedOn.
  ///
  /// In en, this message translates to:
  /// **'Screenshot taken from the official site'**
  String get capturedOn;

  /// No description provided for @screenshotNote.
  ///
  /// In en, this message translates to:
  /// **'Official sites change. If your screen differs, follow the official page.'**
  String get screenshotNote;

  /// No description provided for @openPage.
  ///
  /// In en, this message translates to:
  /// **'Open official page'**
  String get openPage;

  /// No description provided for @zoomHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the picture to enlarge it.'**
  String get zoomHint;

  /// No description provided for @suggestNid.
  ///
  /// In en, this message translates to:
  /// **'What documents do I need to correct my NID?'**
  String get suggestNid;

  /// No description provided for @suggestLand.
  ///
  /// In en, this message translates to:
  /// **'How long does land mutation take?'**
  String get suggestLand;

  /// No description provided for @noSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech was heard. Check the microphone and try again.'**
  String get noSpeech;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return StringsBn();
    case 'en':
      return StringsEn();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
