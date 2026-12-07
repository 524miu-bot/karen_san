// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Karen-san';

  @override
  String get loginGoogle => 'Sign in with Google';

  @override
  String get loginLine => 'Log in with LINE';

  @override
  String get loginOr => 'or';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get emailRequired => 'Please enter your email address.';

  @override
  String get passwordMin => 'Use at least 6 characters';

  @override
  String get signUp => 'Sign up';

  @override
  String get logIn => 'Log in';

  @override
  String get haveAccount => 'Already have an account? Log in';

  @override
  String get firstTime => 'New here? Sign up';

  @override
  String get forgotPassword => 'Forgot your password?';

  @override
  String get passwordResetSent => 'We sent you a password reset email.';

  @override
  String loginFailed(String detail) {
    return 'Couldn\'t sign in ($detail).';
  }

  @override
  String get authInvalidEmail => 'That email address doesn\'t look right.';

  @override
  String get authWrongCredentials => 'Wrong email address or password.';

  @override
  String get authEmailInUse => 'This email address is already registered.';

  @override
  String get authWeakPassword => 'Use a password of at least 6 characters.';

  @override
  String get authCancelled => 'Sign-in was cancelled.';

  @override
  String get authTooMany => 'Too many attempts. Please try again later.';

  @override
  String authError(String code) {
    return 'Something went wrong ($code).';
  }

  @override
  String get lineCancelled => 'LINE login was cancelled.';

  @override
  String lineFailed(String code) {
    return 'LINE login failed ($code).';
  }

  @override
  String get lineStateMismatch =>
      'We couldn\'t verify the LINE login. Please try again.';

  @override
  String get logout => 'Log out';

  @override
  String loadFailed(String error) {
    return 'Couldn\'t load: $error';
  }

  @override
  String eventsLoadFailed(String error) {
    return 'Couldn\'t load events: $error';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get add => 'Add';

  @override
  String get delete => 'Delete';

  @override
  String get copy => 'Copy';

  @override
  String saveFailed(String error) {
    return 'Couldn\'t save: $error';
  }

  @override
  String deleteFailed(String error) {
    return 'Couldn\'t delete: $error';
  }

  @override
  String errorGeneric(String error) {
    return 'Something went wrong: $error';
  }

  @override
  String get setupTitle => 'Getting started';

  @override
  String get setupIntro =>
      'Create a group to share your calendar, or join one with an invite code from your family.';

  @override
  String get yourName => 'Your display name';

  @override
  String get yourNameHelp => 'Shown as \"added by\" on events';

  @override
  String get yourNameRequired => 'Please enter your display name.';

  @override
  String get createNew => 'Create a new group';

  @override
  String get groupName => 'Group name';

  @override
  String get groupNameRequired => 'Please enter a group name.';

  @override
  String get defaultGroupName => 'Our family';

  @override
  String get createGroup => 'Create group';

  @override
  String get joinWithCode => 'Join with an invite code';

  @override
  String get inviteCodeField => 'Invite code (8 characters)';

  @override
  String get join => 'Join';

  @override
  String get inviteNotFound => 'We couldn\'t find that invite code.';

  @override
  String get addEvent => 'Add event';

  @override
  String get editEvent => 'Edit event';

  @override
  String get noEvents => 'No events';

  @override
  String xPostsOfDay(int count) {
    return '𝕏 Posts on this day ($count)';
  }

  @override
  String get oshiPostsOfDay => 'Their posts on this day';

  @override
  String get viewOnX => 'View on X';

  @override
  String get hideXPosts => 'Hide X posts';

  @override
  String get showXPosts => 'Show X posts';

  @override
  String get membersTooltip => 'Members & people';

  @override
  String get allDay => 'All day';

  @override
  String get noText => '(no text)';

  @override
  String get hasImage => 'has image';

  @override
  String get xKindPost => 'Post';

  @override
  String get xKindReply => 'Reply';

  @override
  String get xKindRepost => 'Repost';

  @override
  String get xKindLike => 'Like';

  @override
  String get titleRequired => 'Please enter a title.';

  @override
  String get endBeforeStart => 'The end must be after the start.';

  @override
  String get deleteEventTitle => 'Delete this event?';

  @override
  String get deleteEventBody =>
      'It will disappear from everyone\'s calendar in the group.';

  @override
  String get eventTitle => 'Title';

  @override
  String get whoseEvent => 'Whose event?';

  @override
  String get addPerson => 'Add a person';

  @override
  String get start => 'Start';

  @override
  String get end => 'End';

  @override
  String get memo => 'Notes';

  @override
  String addedBy(String name) {
    return 'Added by: $name';
  }

  @override
  String get everyone => 'Everyone';

  @override
  String get formerMember => '(no longer here)';

  @override
  String get defaultMemberName => 'Member';

  @override
  String get name => 'Name';

  @override
  String get color => 'Color';

  @override
  String get nameRequired => 'Please enter a name';

  @override
  String get editPerson => 'Edit person';

  @override
  String get yourNameAndColor => 'Your name and color';

  @override
  String deletePersonTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deletePersonBody =>
      'Their events stay and are shown as \"(no longer here)\".';

  @override
  String get members => 'Members';

  @override
  String get loggedInMembers => 'Members who sign in';

  @override
  String get you => 'You';

  @override
  String get peopleSection => 'People (who don\'t sign in)';

  @override
  String get peopleHelp =>
      'Add events for people who don\'t use the app, like children, each with their own color. Anyone in the group can add or edit them.';

  @override
  String get xDiarySection => 'Your X posts (diary)';

  @override
  String get xImportTitle => 'Import your X posts';

  @override
  String get xImportSubtitle =>
      'Tap a day to read your posts and likes from that day. Only you can see them.';

  @override
  String get oshiRegister => 'Add accounts to follow';

  @override
  String get oshiRegisterSubtitle =>
      'Tap a day to open that day\'s posts by people you follow on X.';

  @override
  String get inviteCode => 'Invite code';

  @override
  String get inviteHelp =>
      'Share this code with your family so they can sign in and join this calendar.';

  @override
  String get inviteCopied => 'Invite code copied';

  @override
  String get accountSection => 'Account';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountSubtitle => 'Delete your data and log out.';

  @override
  String get deleting => 'Deleting…';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountBody =>
      'The following will be deleted and can\'t be restored:\n• Your account\n• Imported X posts and the accounts you follow\n• Your name and color in the group\'s member list\n\nIf other members remain in your group, events stay for your family and your name is removed from \"added by\". If you are the last member, the group and all of its events are deleted too.\n\nIf you signed in with LINE, you can also disconnect Karen-san in the LINE app under Settings → Account → Authorized apps.';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String get deleteConfirmLabel => 'Type \"DELETE\" to confirm';

  @override
  String get deleteAccountButton => 'Delete';

  @override
  String get xImportReading => 'Reading the file…';

  @override
  String get xImportNotFound =>
      'We couldn\'t find the posts in that file. Choose the ZIP you downloaded from X, or tweets.js and like.js from its data folder.';

  @override
  String get xImportSaving => 'Saving…';

  @override
  String xImportSavingProgress(int done, int total) {
    return 'Saving… ($done / $total days)';
  }

  @override
  String xImportDone(int tweets, int likes) {
    return 'Imported $tweets posts and $likes likes';
  }

  @override
  String xImportFailed(String error) {
    return 'Couldn\'t import: $error';
  }

  @override
  String get xDeleteAllTitle => 'Delete all imported X posts?';

  @override
  String get xDeleteAllBody =>
      'Only the copies saved in Karen-san are deleted. Your posts on X are not affected.';

  @override
  String get deleted => 'Deleted';

  @override
  String get xImportIntro =>
      'Import your own posts and the posts you liked, then tap a day on the calendar to read that day\'s posts like a diary.';

  @override
  String get xImportNotes =>
      '• Only you can see imported posts (your family can\'t).\n• Liked posts appear on the date they were originally posted, not the date you liked them.\n• Importing the same archive again won\'t create duplicates. To add newer posts, download a fresh archive from time to time.';

  @override
  String get xImportStep1 => '1. Request your archive on X';

  @override
  String get xImportStep1Body =>
      'In the X app or website, open Settings and privacy → Your account → Download an archive of your data, enter your password, and request it. It can take a day or more; X will notify you when it\'s ready.';

  @override
  String get xImportStep2 => '2. Choose the downloaded ZIP';

  @override
  String get xImportStep2Body =>
      'On iPhone you can pick the ZIP straight from the Files app. If that doesn\'t work, open the ZIP in Files to extract it and choose tweets.js and like.js from the data folder.';

  @override
  String get xImportPick => 'Choose a file to import';

  @override
  String get xImportedCounting => 'Imported: checking…';

  @override
  String xImportedDays(int days) {
    return 'Imported: $days days';
  }

  @override
  String get deleteAll => 'Delete all';

  @override
  String get oshiTitle => 'Accounts to follow on X';

  @override
  String get oshiAdd => 'Add account';

  @override
  String get oshiEdit => 'Edit account';

  @override
  String get oshiIntro =>
      'For each account here, tapping a day on the calendar shows a \"View on X\" button. It opens X with only the posts that account made on that day.\n• Only you can see this list.\n• You may need to be signed in to X to see search results.';

  @override
  String get oshiEmpty => 'Nothing added yet';

  @override
  String get oshiHandleInvalid =>
      'Enter an X username (the letters after @) or a profile URL';

  @override
  String get oshiHandle => 'X username';

  @override
  String get oshiHandleHint => '@username or URL';

  @override
  String get oshiDisplayName => 'Display name (optional)';

  @override
  String get oshiHandleHelp =>
      'Open their profile on X and copy the username, or paste a link to their profile or a post.';

  @override
  String get oshiDotTitle => 'Mark days with posts';

  @override
  String oshiDotHelp(int max) {
    return 'Starred accounts get a small dot on days they posted (up to $max). Updated every morning with the previous day.';
  }

  @override
  String get oshiDotPremiumOnly => 'Dots are a premium feature.';

  @override
  String oshiDotLimit(int max) {
    return 'You can star up to $max accounts. Unstar another one first.';
  }

  @override
  String get oshiDotChecking => 'Checking recent posts…';

  @override
  String get oshiDotLater =>
      'Couldn\'t check right now. It will update tomorrow morning.';

  @override
  String get oshiPostedThisDay => 'Posted on this day';

  @override
  String get premiumTitle => 'Karen-san Premium';

  @override
  String get premiumSubtitle => 'Oshi dots and more AI reads';

  @override
  String get premiumWhat => 'What you get';

  @override
  String get premiumFeatures =>
      '• Dots on days your starred oshi posted (up to 3)\n• AI that reads events from photos and text: 200 per month (free: 5)\n• \"Read carefully\": 10 per month';

  @override
  String premiumIsActive(String date) {
    return 'Premium (until $date, renews automatically)';
  }

  @override
  String get premiumTester => 'Premium (tester)';

  @override
  String get premiumFree => 'You\'re on the free plan';

  @override
  String premiumBuy(String price) {
    return 'Start for $price / month';
  }

  @override
  String get premiumLoading => 'Loading…';

  @override
  String get premiumRestore => 'Restore purchases';

  @override
  String get premiumManage => 'Manage or cancel subscription';

  @override
  String get premiumTerms =>
      'Payment is charged to your Apple ID. The subscription renews monthly unless canceled at least 24 hours before the end of the current period. You can cancel in iPhone Settings → your name → Subscriptions.';

  @override
  String get premiumTermsLink => 'Terms of Use (EULA)';

  @override
  String get premiumPrivacyLink => 'Privacy Policy';

  @override
  String get premiumIosOnly =>
      'Premium can be started from the Karen-san iPhone app. After that, premium features also work on the web when you sign in with the same account.';

  @override
  String get premiumThanks => 'Thank you! You\'re now on Premium.';

  @override
  String get premiumRestoreNone => 'No purchases to restore were found.';

  @override
  String get premiumFailed =>
      'The purchase didn\'t go through. Please try again.';

  @override
  String get premiumNotReady => 'Can\'t reach the App Store right now';

  @override
  String get premiumAbout => 'About Premium';

  @override
  String get rangeSeparator => ' – ';

  @override
  String get customColor => 'Custom color';

  @override
  String get colorPreview => 'Sample event';

  @override
  String get hue => 'Hue';

  @override
  String get brightness => 'Brightness';

  @override
  String get select => 'Select';

  @override
  String get unlockReason => 'Unlock Karen-san';

  @override
  String get unlock => 'Unlock';

  @override
  String get appLock => 'Lock with Face ID / Touch ID';

  @override
  String get appLockHelp =>
      'Ask for Face ID, Touch ID, or your passcode when opening the app.';

  @override
  String get viewAll => 'All';

  @override
  String get family => 'Family';

  @override
  String get work => 'Work';

  @override
  String get routineLabel => 'Weekly routine';

  @override
  String skipThisDay(String date) {
    return 'Skip only on $date';
  }

  @override
  String get editRoutine => 'Edit routine';

  @override
  String get addRoutine => 'Add routine';

  @override
  String get routinesTitle => 'Weekly routine';

  @override
  String get routinesHelp =>
      'Add things that happen every week, like school or work hours. They appear on the calendar automatically, so you don\'t need to enter them each time.';

  @override
  String get skipHolidaysShort => 'Off on holidays';

  @override
  String get weekdaysRequired => 'Choose at least one day of the week.';

  @override
  String get deleteRoutineTitle => 'Delete this routine?';

  @override
  String get deleteRoutineBody =>
      'It will disappear from every week on the calendar.';

  @override
  String get repeatOn => 'Repeat on';

  @override
  String get weekdaysOnly => 'Weekdays';

  @override
  String get skipHolidays => 'Off on public holidays';

  @override
  String get skipHolidaysHelp =>
      'Not shown on Japanese public holidays and substitute holidays (good for school).';

  @override
  String get skippedDays => 'Skipped days (tap × to restore)';

  @override
  String get workOnlyYou => 'Work event — only you can see it';

  @override
  String get todoTitle => 'This week\'s to-dos';

  @override
  String get todoHintWork => 'Work to-do for this week';

  @override
  String get todoHintFamily => 'Family to-do for this week';

  @override
  String get todoEmpty =>
      'Nothing to do yet. Add what you need to get done this week.';

  @override
  String get todoCarried => 'From earlier weeks';

  @override
  String get todoThisWeek => 'This week';

  @override
  String todoFromWeek(String week) {
    return 'From the week of $week';
  }

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabRoutine => 'Routine';

  @override
  String get tabTodo => 'To-do';

  @override
  String get tabSettings => 'Settings';

  @override
  String get editCalendars => 'Calendars & categories';

  @override
  String get today => 'Today';

  @override
  String get addCategory => 'Add category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get categoryName => 'Category name';

  @override
  String get categoryNameHint =>
      'Any name you like (e.g. Club, Cram school, Fandom)';

  @override
  String get categoryShared => 'Shared with family';

  @override
  String get categoryPrivate => 'Only me';

  @override
  String get categorySharedHelp =>
      'Everyone in the group can see these events (good for kids\' activities).';

  @override
  String get categoryPrivateHelp =>
      'Only you can see these events (like work).';

  @override
  String deleteCategoryTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deleteCategoryBody =>
      'Events in this category are not deleted. They will show as Family or Work.';

  @override
  String get calendarSettingsTitle => 'Calendars & categories';

  @override
  String get viewsSection => 'Calendars to show';

  @override
  String get viewsHelp =>
      'Make calendars that combine categories, like \"School + Lessons\" or \"Lessons + Family\". Swipe left and right on the calendar to switch. These are your own settings.';

  @override
  String get viewAllHelp => 'Every category';

  @override
  String get moveUp => 'Move up';

  @override
  String get addView => 'Add calendar';

  @override
  String get editView => 'Edit calendar';

  @override
  String get categoriesSection => 'Categories';

  @override
  String get categoriesHelp =>
      'Choose a category for each event. Add your own, like School or Lessons.';

  @override
  String get viewNeedsCategory => 'Choose at least one category.';

  @override
  String get viewPickCategories => 'Categories to show in this calendar';

  @override
  String get viewName => 'Calendar name';

  @override
  String get categoryLabel => 'Category';

  @override
  String get addCalendarShort => 'Add';

  @override
  String get addCalendarHelp => 'Add a calendar with any name you like';

  @override
  String get repeatHow => 'Repeat';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatBiweekly => 'Every 2 weeks';

  @override
  String get repeatMonthlyDate => 'Monthly (date)';

  @override
  String get repeatMonthlyWeekday => 'Monthly (weekday)';

  @override
  String get repeatBiweeklyFrom => 'Starting week';

  @override
  String get repeatMonthlyFrom => 'Based on this date';

  @override
  String get repeatMonthlySection => 'Monthly';

  @override
  String everyMonthDay(int day) {
    return 'Every month on day $day';
  }

  @override
  String everyMonthNthWeekday(int nth, String weekday) {
    return 'Every month on $weekday #$nth';
  }

  @override
  String get location => 'Place';

  @override
  String get locationHint =>
      'Meeting place, address, or a name to search on the map';

  @override
  String get openInMaps => 'Open in maps';

  @override
  String get googleMaps => 'Google Maps';

  @override
  String get appleMaps => 'Apple Maps';

  @override
  String get bulkTitle => 'Add events in bulk';

  @override
  String get bulkHelp =>
      'Paste a message from LINE, email or a school notice as it is. Tap \"Read\" and AI turns it into events (uses 1 AI read). You can check them before adding.\nLines written like \"2026-11-01 09:00-12:00 | Practice | Gym\" are read without using AI.';

  @override
  String get bulkHint =>
      'Example:\nPractice schedule for November.\nSun 3rd 9am-12pm at the gym\nSat 14th no practice (sports day)\nBring a water bottle!';

  @override
  String get bulkRead => 'Read';

  @override
  String get bulkNothing => 'No events found.';

  @override
  String bulkBadLines(String lines) {
    return 'Could not read line $lines. Check the date and time format.';
  }

  @override
  String bulkPreview(int count) {
    return '$count events found. Uncheck any you don\'t want.';
  }

  @override
  String bulkSave(int count) {
    return 'Add $count events';
  }

  @override
  String bulkSaved(int count) {
    return 'Added $count events to the calendar.';
  }

  @override
  String bulkSaveFailed(int count, String error) {
    return 'Added $count events, then stopped: $error';
  }

  @override
  String get aiTitle => 'Read from a photo or PDF (AI)';

  @override
  String get aiHelp =>
      'Choose a photo of a schedule or notice, say which part you want, and tap Read. You can check the events before adding.';

  @override
  String get aiStart => 'Read';

  @override
  String get aiHintLabel => 'Which part should be read? (blank = everything)';

  @override
  String get aiHintExample =>
      'e.g. Only Class 2-1\ne.g. Only the row with my name (write the name)\ne.g. Early shift is 8:00–17:00';

  @override
  String get aiCamera => 'Take a photo';

  @override
  String get aiGallery => 'Choose a photo';

  @override
  String get aiFile => 'Choose a PDF';

  @override
  String get aiReading => 'AI is reading it (30 seconds to a minute)…';

  @override
  String get aiFailed =>
      'Couldn\'t read it. Please retake the photo or try again later.';

  @override
  String get aiComment => 'Note from the AI';

  @override
  String aiLeftFree(int left, int limit) {
    return 'This month: $left left (free plan: $limit per month)';
  }

  @override
  String aiLeftPremium(int left) {
    return 'This month: $left left (premium)';
  }

  @override
  String get aiPrecise => 'Read precisely';

  @override
  String aiPreciseHelp(int left) {
    return 'For tables with handwritten corrections or detailed shift rosters. $left left this month';
  }

  @override
  String get aiUsedUp =>
      'You\'ve used all free reads this month. They reset next month.';

  @override
  String get aiPreciseUsedUp =>
      'You\'ve used all precise reads this month. Turn it off to use a normal read.';

  @override
  String get bulkTarget => 'Which calendar?';

  @override
  String bulkTargetSummary(String target) {
    return 'Adding to: $target';
  }

  @override
  String get importUndoNow => 'Undo what I just added';

  @override
  String get importBackToCalendar => 'Back to calendar';

  @override
  String get importUndone =>
      'Undone. The events were removed from the calendar.';

  @override
  String importUndoFailed(String error) {
    return 'Couldn\'t undo: $error';
  }

  @override
  String get importHistoryTitle => 'Bulk add history';

  @override
  String get importHistorySubtitle =>
      'Undo events you added from a photo or text, all at once';

  @override
  String get importHistoryHelp =>
      'Events you added in bulk from a photo or text. If they\'re not what you expected, tap \"Undo\" to remove that batch.';

  @override
  String get importHistoryEmpty => 'Nothing yet.';

  @override
  String importCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String importAddedAt(String when) {
    return 'Added $when';
  }

  @override
  String get importUndo => 'Undo';

  @override
  String importUndoTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return 'Undo $_temp0?';
  }

  @override
  String get importUndoBody =>
      'All events added in this batch will be removed from the calendar, including any you edited later. This can\'t be reversed.';

  @override
  String get tutorialOpen => 'How to use';

  @override
  String get tutorialSkip => 'Skip';

  @override
  String get tutorialBack => 'Back';

  @override
  String get tutorialNext => 'Next';

  @override
  String get tutorialStart => 'Get started';

  @override
  String get close => 'Close';

  @override
  String get tutorialWelcomeTitle => 'Welcome to Karen-san';

  @override
  String get tutorialWelcomeBody =>
      'Your whole family\'s plans in one calendar.\nKaren-san is here to help with your busy days.';

  @override
  String get tutorialAddTitle => 'Add events';

  @override
  String get tutorialAddBody =>
      'Tap + at the bottom right of the calendar to add an event.\nChoose whose event it is and each person gets their own color.';

  @override
  String get tutorialPhotoTitle => 'Add many at once from a photo';

  @override
  String get tutorialPhotoBody =>
      'Tap 📷 at the top to photograph a schedule or school notice, and AI reads the events.\nYou check them before adding, and can undo the whole batch if it\'s not what you expected.';

  @override
  String get tutorialCalendarsTitle => 'Family events and private events';

  @override
  String get tutorialCalendarsBody =>
      '\"Family\" events are visible to everyone in the family.\nEvents in calendars marked 🔒, like \"Work\", are visible only to you.';

  @override
  String get tutorialRoutineTitle => 'Routines and to-dos';

  @override
  String get tutorialRoutineBody =>
      'Put weekly lessons or trash days in \"Routine\" and they show up on the calendar every week.\nJot down things to do in \"TODO\".';

  @override
  String get tutorialInviteTitle => 'Invite your family';

  @override
  String get tutorialInviteBody =>
      'Share the invite code in \"Settings\" and your family can use the same calendar.\nYou can see this guide anytime from \"How to use\" in Settings.';

  @override
  String get memoriesTitle => 'Memory calendar';

  @override
  String get memoriesSubtitle =>
      'Shows a small photo on each day you took pictures. Your photos never leave your iPhone.';

  @override
  String memoriesOfDay(int count) {
    return 'Photos from this day ($count)';
  }

  @override
  String get memoriesRecord => 'Save as a memory';

  @override
  String memoriesWentTo(String place) {
    return 'Went to $place';
  }

  @override
  String get memoriesDenied =>
      'Photo access is off. Allow Photos for this app in iPhone Settings.';

  @override
  String get memoriesOpenSettings => 'Open Settings';

  @override
  String get memoriesTurnOn => 'Turn on';

  @override
  String get memoriesNoPlace => 'No location saved for these photos';

  @override
  String get memoriesShowPhotos => 'Show photos';

  @override
  String get memoriesShowEvents => 'Show events';

  @override
  String get memoriesPhotoModeOn => 'Showing photos. Pinch in to go back.';
}
