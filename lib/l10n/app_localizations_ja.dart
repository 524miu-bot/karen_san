// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'カレンさん';

  @override
  String get loginGoogle => 'Google でログイン';

  @override
  String get loginLine => 'LINEでログイン';

  @override
  String get loginOr => 'または';

  @override
  String get email => 'メールアドレス';

  @override
  String get password => 'パスワード';

  @override
  String get emailRequired => 'メールアドレスを入力してください。';

  @override
  String get passwordMin => '6 文字以上で入力してください';

  @override
  String get signUp => '新規登録';

  @override
  String get logIn => 'ログイン';

  @override
  String get haveAccount => 'アカウントをお持ちの方はこちら（ログイン）';

  @override
  String get firstTime => 'はじめての方はこちら（新規登録）';

  @override
  String get forgotPassword => 'パスワードを忘れた方';

  @override
  String get passwordResetSent => 'パスワード再設定メールを送信しました。';

  @override
  String loginFailed(String detail) {
    return 'ログインできませんでした（$detail）。';
  }

  @override
  String get authInvalidEmail => 'メールアドレスの形式が正しくありません。';

  @override
  String get authWrongCredentials => 'メールアドレスまたはパスワードが違います。';

  @override
  String get authEmailInUse => 'このメールアドレスはすでに登録されています。';

  @override
  String get authWeakPassword => 'パスワードは 6 文字以上にしてください。';

  @override
  String get authCancelled => 'ログインがキャンセルされました。';

  @override
  String get authTooMany => '試行回数が多すぎます。しばらくしてからお試しください。';

  @override
  String authError(String code) {
    return 'エラーが発生しました（$code）。';
  }

  @override
  String get lineCancelled => 'LINE ログインがキャンセルされました。';

  @override
  String lineFailed(String code) {
    return 'LINE ログインに失敗しました（$code）。';
  }

  @override
  String get lineStateMismatch => 'LINE ログインの確認に失敗しました（state）。もう一度お試しください。';

  @override
  String get logout => 'ログアウト';

  @override
  String loadFailed(String error) {
    return '読み込めませんでした：$error';
  }

  @override
  String eventsLoadFailed(String error) {
    return '予定を読み込めませんでした：$error';
  }

  @override
  String get cancel => 'キャンセル';

  @override
  String get save => '保存';

  @override
  String get add => '追加';

  @override
  String get delete => '削除';

  @override
  String get copy => 'コピー';

  @override
  String saveFailed(String error) {
    return '保存できませんでした：$error';
  }

  @override
  String deleteFailed(String error) {
    return '削除できませんでした：$error';
  }

  @override
  String errorGeneric(String error) {
    return 'エラーが発生しました：$error';
  }

  @override
  String get setupTitle => 'はじめに';

  @override
  String get setupIntro => '予定を共有するグループを作るか、家族から届いた招待コードで参加してください。';

  @override
  String get yourName => 'あなたの表示名';

  @override
  String get yourNameHelp => '予定に「誰が登録したか」として表示されます';

  @override
  String get yourNameRequired => 'あなたの表示名を入力してください。';

  @override
  String get createNew => '新しく作る';

  @override
  String get groupName => 'グループ名';

  @override
  String get groupNameRequired => 'グループ名を入力してください。';

  @override
  String get defaultGroupName => 'わが家';

  @override
  String get createGroup => 'グループを作る';

  @override
  String get joinWithCode => '招待コードで参加する';

  @override
  String get inviteCodeField => '招待コード（8 文字）';

  @override
  String get join => '参加する';

  @override
  String get inviteNotFound => '招待コードが見つかりません。';

  @override
  String get addEvent => '予定を追加';

  @override
  String get editEvent => '予定を編集';

  @override
  String get noEvents => '予定はありません';

  @override
  String xPostsOfDay(int count) {
    return '𝕏 この日の投稿（$count）';
  }

  @override
  String get oshiPostsOfDay => '推しのこの日の投稿';

  @override
  String get viewOnX => 'X で見る';

  @override
  String get hideXPosts => 'X の投稿を隠す';

  @override
  String get showXPosts => 'X の投稿を表示';

  @override
  String get membersTooltip => 'メンバー・予定者';

  @override
  String get allDay => '終日';

  @override
  String get noText => '（本文なし）';

  @override
  String get hasImage => '画像あり';

  @override
  String get xKindPost => '投稿';

  @override
  String get xKindReply => '返信';

  @override
  String get xKindRepost => 'リポスト';

  @override
  String get xKindLike => 'いいね';

  @override
  String get titleRequired => 'タイトルを入力してください。';

  @override
  String get endBeforeStart => '終了は開始より後にしてください。';

  @override
  String get deleteEventTitle => 'この予定を削除しますか？';

  @override
  String get deleteEventBody => '家族全員のカレンダーから消えます。';

  @override
  String get eventTitle => 'タイトル';

  @override
  String get whoseEvent => '誰の予定？';

  @override
  String get addPerson => '予定者を追加';

  @override
  String get start => '開始';

  @override
  String get end => '終了';

  @override
  String get memo => 'メモ';

  @override
  String addedBy(String name) {
    return '登録した人：$name';
  }

  @override
  String get everyone => 'みんな';

  @override
  String get formerMember => '（いなくなった人）';

  @override
  String get defaultMemberName => 'メンバー';

  @override
  String get name => '名前';

  @override
  String get color => '色';

  @override
  String get nameRequired => '名前を入力してください';

  @override
  String get editPerson => '予定者を編集';

  @override
  String get yourNameAndColor => 'あなたの名前と色';

  @override
  String deletePersonTitle(String name) {
    return '「$name」を削除しますか？';
  }

  @override
  String get deletePersonBody => 'この人の予定は消えずに残り、「（いなくなった人）」と表示されます。';

  @override
  String get members => 'メンバー';

  @override
  String get loggedInMembers => 'ログインしているメンバー';

  @override
  String get you => 'あなた';

  @override
  String get peopleSection => '予定者（ログインしない人）';

  @override
  String get peopleHelp => 'お子さんなど、アプリを使わない人の予定も色分けして登録できます。グループの誰でも追加・編集できます。';

  @override
  String get xDiarySection => 'あなたの X の投稿（日記）';

  @override
  String get xImportTitle => 'X の投稿を取り込む';

  @override
  String get xImportSubtitle => '日付を押すと、その日の投稿やいいねを読めます。あなただけが見られます。';

  @override
  String get oshiRegister => '推しの X を登録';

  @override
  String get oshiRegisterSubtitle => '日付を押すと、推しのその日の投稿を X で開けます。';

  @override
  String get inviteCode => '招待コード';

  @override
  String get inviteHelp => '家族にこのコードを伝えると、ログインして同じカレンダーに参加できます。';

  @override
  String get inviteCopied => '招待コードをコピーしました';

  @override
  String get accountSection => 'アカウント';

  @override
  String get deleteAccount => 'アカウントを削除';

  @override
  String get deleteAccountSubtitle => 'あなたのデータを削除して、ログアウトします。';

  @override
  String get deleting => '削除しています…';

  @override
  String get deleteAccountTitle => 'アカウントを削除しますか？';

  @override
  String get deleteAccountBody =>
      '次のものが削除され、元に戻せません。\n・あなたのアカウント\n・取り込んだ X の投稿と、推しの登録\n・グループのメンバーからあなたの名前と色\n\nグループにほかのメンバーがいる場合、予定は家族のために残り、「登録した人」からあなたの名前が消えます。あなたが最後の 1 人なら、グループと予定もすべて削除されます。\n\nLINE でログインしていた場合、LINE アプリの「設定 → アカウント → 連動アプリ」からカレンさんとの連動も解除できます。';

  @override
  String get deleteConfirmWord => '削除';

  @override
  String get deleteConfirmLabel => '確認のため「削除」と入力してください';

  @override
  String get deleteAccountButton => '削除する';

  @override
  String get xImportReading => 'ファイルを読んでいます…';

  @override
  String get xImportNotFound =>
      '投稿のファイルが見つかりませんでした。X からダウンロードした ZIP ファイル、または中の data フォルダにある tweets.js・like.js を選んでください。';

  @override
  String get xImportSaving => '保存しています…';

  @override
  String xImportSavingProgress(int done, int total) {
    return '保存しています…（$done / $total 日）';
  }

  @override
  String xImportDone(int tweets, int likes) {
    return '取り込みました：投稿 $tweets 件、いいね $likes 件';
  }

  @override
  String xImportFailed(String error) {
    return '取り込めませんでした：$error';
  }

  @override
  String get xDeleteAllTitle => '取り込んだ X の投稿をすべて削除しますか？';

  @override
  String get xDeleteAllBody => 'カレンさんに保存した分だけが消えます。X の投稿そのものは消えません。';

  @override
  String get deleted => '削除しました';

  @override
  String get xImportIntro =>
      '自分の投稿と「いいね」した投稿を取り込むと、カレンダーの日付を押したときにその日の投稿を日記のように読めます。';

  @override
  String get xImportNotes =>
      '・取り込んだ投稿は、あなただけが見られます（家族には見えません）。\n・「いいね」した投稿は、いいねした日ではなく元の投稿の日付に表示されます。\n・同じアーカイブを何度取り込んでも重複しません。新しい投稿は、ときどきアーカイブを取り直して取り込んでください。';

  @override
  String get xImportStep1 => '1. X でアーカイブを依頼する';

  @override
  String get xImportStep1Body =>
      'X のアプリかサイトで「設定とプライバシー」→「アカウント」→「データのアーカイブをダウンロード」を開き、パスワードを入れて依頼します。準備ができるまで 1 日以上かかることがあり、できたら X から通知が届きます。';

  @override
  String get xImportStep2 => '2. ダウンロードした ZIP を選ぶ';

  @override
  String get xImportStep2Body =>
      'iPhone では「ファイル」アプリに保存された ZIP をそのまま選べます。うまくいかないときは、ファイルアプリで ZIP を開いて展開し、中の data フォルダにある tweets.js と like.js を選んでください。';

  @override
  String get xImportPick => 'ファイルを選んで取り込む';

  @override
  String get xImportedCounting => '取り込み済み：確認中…';

  @override
  String xImportedDays(int days) {
    return '取り込み済み：$days 日分';
  }

  @override
  String get deleteAll => 'すべて削除';

  @override
  String get oshiTitle => '推しの X';

  @override
  String get oshiAdd => '推しを追加';

  @override
  String get oshiEdit => '推しを編集';

  @override
  String get oshiIntro =>
      '登録した人ごとに、カレンダーの日付を押したとき「この日の投稿を X で見る」ボタンが出ます。押すと X が開き、その人がその日に投稿したものだけが表示されます。\n・登録した内容はあなただけが見られます。\n・X にログインしていないと、検索結果が見られないことがあります。';

  @override
  String get oshiEmpty => 'まだ登録されていません';

  @override
  String get oshiHandleInvalid => 'X のユーザー名（@ のあとの英数字）か、プロフィールの URL を入れてください';

  @override
  String get oshiHandle => 'X のユーザー名';

  @override
  String get oshiHandleHint => '@username または URL';

  @override
  String get oshiDisplayName => '表示名（なくても OK）';

  @override
  String get oshiHandleHelp =>
      'X で推しのページを開き、右下の「＋」（メッセージ）を押すと出るユーザー名をコピーして貼れます。プロフィールや投稿のリンクを貼っても OK。';

  @override
  String get oshiDotTitle => '投稿がある日に点を付ける';

  @override
  String oshiDotHelp(int max) {
    return '★を付けた推しは、投稿がある日にカレンダーへ小さな点が付きます（$max 人まで）。毎朝、前の日の分が反映されます。';
  }

  @override
  String get oshiDotPremiumOnly => '点を付けるのは有料版の機能です。';

  @override
  String oshiDotLimit(int max) {
    return '★を付けられるのは $max 人までです。ほかの推しの★を外してから付けてください。';
  }

  @override
  String get oshiDotChecking => '最近の投稿を調べています…';

  @override
  String get oshiDotLater => 'いまは調べられませんでした。明日の朝に反映されます。';

  @override
  String get oshiPostedThisDay => 'この日は投稿あり';

  @override
  String get premiumTitle => 'カレンさん 有料版';

  @override
  String get premiumSubtitle => '推しの点・AI 読み取りの回数アップ';

  @override
  String get premiumWhat => '有料版でできること';

  @override
  String get premiumFeatures =>
      '・推しの投稿がある日に、カレンダーへ点を付ける（3人まで）\n・写真や文章から予定を読む AI：月200回（無料版は月5回）\n・「正確に読む」：月10回';

  @override
  String premiumIsActive(String date) {
    return '有料版です（$date まで。自動で更新されます）';
  }

  @override
  String get premiumTester => '有料版です（テスト用）';

  @override
  String get premiumFree => 'いまは無料版です';

  @override
  String premiumBuy(String price) {
    return '月 $price で始める';
  }

  @override
  String get premiumLoading => '読み込み中…';

  @override
  String get premiumRestore => '購入を復元';

  @override
  String get premiumManage => 'サブスクリプションの管理・解約';

  @override
  String get premiumTerms =>
      'お支払いは Apple ID に請求されます。1か月ごとに自動で更新され、期間が終わる24時間前までに解約しないと、次の1か月分が請求されます。解約は iPhone の「設定」→ 自分の名前 →「サブスクリプション」からできます。';

  @override
  String get premiumTermsLink => '利用規約（EULA）';

  @override
  String get premiumPrivacyLink => 'プライバシーポリシー';

  @override
  String get premiumIosOnly =>
      '有料版は、iPhone のカレンさんアプリから始められます。始めたあとは、同じアカウントでログインすれば、Web 版でも有料版の機能が使えます。';

  @override
  String get premiumThanks => 'ありがとうございます！有料版になりました。';

  @override
  String get premiumRestoreNone => '復元できる購入が見つかりませんでした。';

  @override
  String get premiumFailed => '購入できませんでした。もう一度お試しください。';

  @override
  String get premiumNotReady => 'いまは App Store につながりません';

  @override
  String get premiumAbout => '有料版について';

  @override
  String get rangeSeparator => '〜';

  @override
  String get customColor => '好きな色';

  @override
  String get colorPreview => '予定の見え方';

  @override
  String get hue => '色合い';

  @override
  String get brightness => '明るさ';

  @override
  String get select => '決定';

  @override
  String get unlockReason => 'カレンさんのロックを解除';

  @override
  String get unlock => 'ロックを解除';

  @override
  String get appLock => 'Face ID / Touch ID でロック';

  @override
  String get appLockHelp => 'アプリを開くときに、Face ID・Touch ID または端末のパスコードで本人確認をします。';

  @override
  String get viewAll => 'すべて';

  @override
  String get family => '家庭';

  @override
  String get work => '仕事';

  @override
  String get routineLabel => '毎週のルーティーン';

  @override
  String skipThisDay(String date) {
    return '$date だけ休みにする';
  }

  @override
  String get editRoutine => 'ルーティーンを編集';

  @override
  String get addRoutine => 'ルーティーンを追加';

  @override
  String get routinesTitle => '1 週間のルーティーン';

  @override
  String get routinesHelp =>
      '学校や仕事の時間など、毎週決まっている予定を登録すると、カレンダーに自動で表示されます。毎回入力しなくて大丈夫です。';

  @override
  String get skipHolidaysShort => '祝日はお休み';

  @override
  String get weekdaysRequired => '曜日を 1 つ以上選んでください。';

  @override
  String get deleteRoutineTitle => 'このルーティーンを削除しますか？';

  @override
  String get deleteRoutineBody => 'カレンダーの毎週の表示から消えます。';

  @override
  String get repeatOn => '繰り返す曜日';

  @override
  String get weekdaysOnly => '平日';

  @override
  String get skipHolidays => '祝日はお休み';

  @override
  String get skipHolidaysHelp => '祝日・振替休日には表示しません（学校の予定などに）。';

  @override
  String get skippedDays => '休みにした日（× で元に戻す）';

  @override
  String get workOnlyYou => '仕事の予定（あなただけが見られます）';

  @override
  String get todoTitle => '今週の TODO';

  @override
  String get todoHintWork => '今週中にやる仕事';

  @override
  String get todoHintFamily => '今週中にやる家のこと';

  @override
  String get todoEmpty => 'まだありません。今週中にやることを追加しましょう。';

  @override
  String get todoCarried => '先週から';

  @override
  String get todoThisWeek => '今週';

  @override
  String todoFromWeek(String week) {
    return '$week の週から';
  }

  @override
  String get tabCalendar => 'カレンダー';

  @override
  String get tabRoutine => 'ルーティーン';

  @override
  String get tabTodo => 'TODO';

  @override
  String get tabSettings => '設定';

  @override
  String get editCalendars => 'カレンダーと種類の設定';

  @override
  String get today => '今日';

  @override
  String get addCategory => '種類を追加';

  @override
  String get editCategory => '種類を編集';

  @override
  String get categoryName => '種類の名前';

  @override
  String get categoryNameHint => '好きな名前（例：部活、塾、推し活）';

  @override
  String get categoryShared => '家族と共有';

  @override
  String get categoryPrivate => '自分だけ';

  @override
  String get categorySharedHelp => 'グループの全員がこの種類の予定を見られます（子どもの習い事などに）。';

  @override
  String get categoryPrivateHelp => 'この種類の予定は自分だけが見られます（仕事などに）。';

  @override
  String deleteCategoryTitle(String name) {
    return '「$name」を削除しますか？';
  }

  @override
  String get deleteCategoryBody => 'この種類の予定は消えません。「家庭」または「仕事」として表示されます。';

  @override
  String get calendarSettingsTitle => 'カレンダーと種類の設定';

  @override
  String get viewsSection => '表示するカレンダー';

  @override
  String get viewsHelp =>
      '「学校＋習い事」「習い事＋家庭」のように、種類を組み合わせたカレンダーを作れます。カレンダーの画面で左右にスワイプすると切り替わります。この設定は自分だけのものです。';

  @override
  String get viewAllHelp => 'すべての種類';

  @override
  String get moveUp => '上へ';

  @override
  String get addView => 'カレンダーを追加';

  @override
  String get editView => 'カレンダーを編集';

  @override
  String get categoriesSection => '予定の種類';

  @override
  String get categoriesHelp => '予定ごとに種類を選びます。学校や習い事など、自分で種類を追加できます。';

  @override
  String get viewNeedsCategory => '種類を 1 つ以上選んでください。';

  @override
  String get viewPickCategories => 'このカレンダーに出す種類';

  @override
  String get viewName => 'カレンダーの名前';

  @override
  String get categoryLabel => '種類';

  @override
  String get addCalendarShort => '追加';

  @override
  String get addCalendarHelp => '好きな名前のカレンダーを追加';

  @override
  String get repeatHow => '繰り返し';

  @override
  String get repeatWeekly => '毎週';

  @override
  String get repeatBiweekly => '隔週';

  @override
  String get repeatMonthlyDate => '毎月（日付）';

  @override
  String get repeatMonthlyWeekday => '毎月（曜日）';

  @override
  String get repeatBiweeklyFrom => '始まりの週';

  @override
  String get repeatMonthlyFrom => '基準にする日';

  @override
  String get repeatMonthlySection => '毎月';

  @override
  String everyMonthDay(int day) {
    return '毎月 $day 日';
  }

  @override
  String everyMonthNthWeekday(int nth, String weekday) {
    return '毎月 第 $nth $weekday';
  }

  @override
  String get location => '場所';

  @override
  String get locationHint => '集合場所・住所・地図で探せる名前';

  @override
  String get openInMaps => '地図で開く';

  @override
  String get googleMaps => 'Google マップ';

  @override
  String get appleMaps => 'Apple のマップ';

  @override
  String get bulkTitle => 'まとめて追加';

  @override
  String get bulkHelp =>
      'LINE やメール、学校のお知らせの文章を、そのまま貼り付けてください。「読み取る」を押すと AI が予定にします（AI の回数を 1 回使います）。登録する前に内容を確認できます。\n「2026-11-01 09:00-12:00 | 練習 | 体育館」の形で書いた分は、回数を使わずに読みます。';

  @override
  String get bulkHint =>
      '例：\n11月の練習のお知らせです。\n3日(日) 9時〜12時 市民体育館\n14日(土) 運動会のため休み\n水筒を忘れずに！';

  @override
  String get bulkRead => '読み取る';

  @override
  String get bulkNothing => '予定が見つかりませんでした。';

  @override
  String bulkBadLines(String lines) {
    return '$lines 行目が読めませんでした。日付と時間の書き方を確認してください。';
  }

  @override
  String bulkPreview(int count) {
    return '$count 件の予定があります。登録しないものはチェックを外してください。';
  }

  @override
  String bulkSave(int count) {
    return '$count 件を登録する';
  }

  @override
  String bulkSaved(int count) {
    return '$count 件の予定をカレンダーに登録しました。';
  }

  @override
  String bulkSaveFailed(int count, String error) {
    return '$count 件登録したところで止まりました：$error';
  }

  @override
  String get aiTitle => '写真・PDF から読み取る（AI）';

  @override
  String get aiHelp =>
      '予定表やプリントの写真を選び、読み取りたいところを書いて「読み取る」を押すと、AI が予定を読み取ります。登録する前に内容を確認できます。';

  @override
  String get aiStart => '読み取る';

  @override
  String get aiHintLabel => 'どこを読み取る？（空欄なら全部）';

  @override
  String get aiHintExample =>
      '例：2年1組の予定だけ\n例：自分の名前の行だけ（名前を書く）\n例：早番は 8:00〜17:00 で入れて';

  @override
  String get aiCamera => '写真を撮る';

  @override
  String get aiGallery => '写真を選ぶ';

  @override
  String get aiFile => 'PDF を選ぶ';

  @override
  String get aiReading => 'AI が読み取っています（30 秒〜1 分ほど）…';

  @override
  String get aiFailed => '読み取れませんでした。写真を撮り直すか、時間をおいてお試しください。';

  @override
  String get aiComment => 'AI からのひとこと';

  @override
  String aiLeftFree(int left, int limit) {
    return '今月の残り：あと $left 回（無料版は月 $limit 回まで）';
  }

  @override
  String aiLeftPremium(int left) {
    return '今月の残り：あと $left 回（有料版）';
  }

  @override
  String get aiPrecise => '正確に読む';

  @override
  String aiPreciseHelp(int left) {
    return '手書きの訂正が多い表や、細かい勤務表に。今月あと $left 回';
  }

  @override
  String get aiUsedUp => '今月の無料の読み取りを使い切りました。来月になると、また使えます。';

  @override
  String get aiPreciseUsedUp => '今月の「正確に読む」を使い切りました。オフにすると、普通の読み取りが使えます。';

  @override
  String get bulkTarget => 'どのカレンダーに入れる？';

  @override
  String bulkTargetSummary(String target) {
    return '入れる先：$target';
  }

  @override
  String get importUndoNow => 'いま登録した予定を取り消す';

  @override
  String get importBackToCalendar => 'カレンダーに戻る';

  @override
  String get importUndone => '取り消しました。カレンダーから消えました。';

  @override
  String importUndoFailed(String error) {
    return '取り消せませんでした：$error';
  }

  @override
  String get importHistoryTitle => 'まとめて追加の履歴';

  @override
  String get importHistorySubtitle => '写真や文字でまとめて入れた予定を、あとからまとめて取り消せます';

  @override
  String get importHistoryHelp =>
      '写真や文字でまとめて追加した予定です。思っていたのと違ったら「取り消す」で、その回の予定をまとめて消せます。';

  @override
  String get importHistoryEmpty => 'まだありません。';

  @override
  String importCount(int count) {
    return '$count 件';
  }

  @override
  String importAddedAt(String when) {
    return '$when に追加';
  }

  @override
  String get importUndo => '取り消す';

  @override
  String importUndoTitle(int count) {
    return '$count 件の予定を取り消しますか？';
  }

  @override
  String get importUndoBody =>
      'この回に追加した予定を、カレンダーからまとめて消します。あとで直した予定も消えます。元には戻せません。';

  @override
  String get tutorialOpen => '使い方を見る';

  @override
  String get tutorialSkip => 'スキップ';

  @override
  String get tutorialBack => '戻る';

  @override
  String get tutorialNext => '次へ';

  @override
  String get tutorialStart => 'はじめる';

  @override
  String get close => '閉じる';

  @override
  String get tutorialWelcomeTitle => 'カレンさんへようこそ';

  @override
  String get tutorialWelcomeBody =>
      '家族みんなの予定を、\nひとつのカレンダーで。\nいそがしい毎日を、\nカレンさんがお手伝いします。';

  @override
  String get tutorialAddTitle => '予定を入れる';

  @override
  String get tutorialAddBody =>
      'カレンダーの右下の ＋ で\n予定を追加します。\n「誰の予定？」を選ぶと、\n人ごとの色で見分けられます。';

  @override
  String get tutorialPhotoTitle => '写真で一気に入れる';

  @override
  String get tutorialPhotoBody =>
      '上の 📷 で、予定表や\n学校のプリントを撮ると、\nAI が予定を読み取ります。\n登録する前に確認できて、\n違ったら「取り消す」で\nまとめて消せます。';

  @override
  String get tutorialCalendarsTitle => '家族の予定と\n自分だけの予定';

  @override
  String get tutorialCalendarsBody =>
      '「家族」の予定は、\n家族みんなに見えます。\n「仕事」など 🔒 が付いた\nカレンダーの予定は、\n自分にしか見えません。';

  @override
  String get tutorialRoutineTitle => 'ルーティーンと TODO';

  @override
  String get tutorialRoutineBody =>
      '毎週の習い事やゴミの日は\n「ルーティーン」に入れると、\n毎週カレンダーに出ます。\nやることは「TODO」に\nメモできます。';

  @override
  String get tutorialInviteTitle => '家族を招待する';

  @override
  String get tutorialInviteBody =>
      '「設定」の招待コードを\n家族に伝えると、\n同じカレンダーを一緒に使えます。\n\nこの説明は「設定」の\n「使い方を見る」から\nいつでも見られます。';

  @override
  String get memoriesTitle => '思い出カレンダー';

  @override
  String get memoriesSubtitle => '撮った写真を、その日のマスに小さく出します。写真は iPhone の外に出ません。';

  @override
  String memoriesOfDay(int count) {
    return 'この日の写真（$count枚）';
  }

  @override
  String get memoriesRecord => '思い出として予定に残す';

  @override
  String memoriesWentTo(String place) {
    return '$placeに行った';
  }

  @override
  String get memoriesDenied => '写真を見る許可がありません。iPhone の設定で「写真」を許可してください。';

  @override
  String get memoriesOpenSettings => '設定を開く';

  @override
  String get memoriesTurnOn => 'オンにする';

  @override
  String get memoriesNoPlace => '撮った場所は記録されていません';

  @override
  String get memoriesShowPhotos => '写真で見る';

  @override
  String get memoriesShowEvents => '予定で見る';

  @override
  String get memoriesPhotoModeOn => '写真で見ています。指でつまむと元に戻ります。';
}
