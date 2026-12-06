import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karen_san/l10n/app_localizations.dart';
import 'package:karen_san/memories.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeSource implements MemorySource {
  FakeSource({
    this.allow = true,
    this.photos = const [],
    this.places = const {},
  });

  bool allow;
  final List<MemoryPhoto> photos;
  final Map<String, String?> places;
  int rangeCalls = 0;
  int placeCalls = 0;
  bool settingsOpened = false;

  @override
  Future<bool> hasAccess() async => allow;

  @override
  Future<bool> requestAccess() async => allow;

  @override
  Future<void> openSettings() async => settingsOpened = true;

  @override
  Future<List<MemoryPhoto>> photosBetween(DateTime from, DateTime to) async {
    rangeCalls++;
    return [
      for (final p in photos)
        if (!p.taken.isBefore(from) && p.taken.isBefore(to)) p,
    ];
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) async => null;

  @override
  Future<String?> placeName(String id, Locale locale) async {
    placeCalls++;
    return places[id];
  }
}

MemoryPhoto photo(String id, DateTime t) => MemoryPhoto(id: id, taken: t);

Widget app(Widget child) => MaterialApp(
  locale: const Locale('ja'),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('写真を日付ごとに分け、撮った順に並べる', () {
    final byDay = groupPhotosByDay([
      photo('b', DateTime(2026, 12, 6, 15)),
      photo('a', DateTime(2026, 12, 6, 9)),
      photo('c', DateTime(2026, 12, 7, 10)),
    ]);
    expect(byDay.keys, unorderedEquals(['2026-12-06', '2026-12-07']));
    expect(byDay['2026-12-06']!.map((p) => p.id), ['a', 'b']);
  });

  test('地名は施設の名前を優先し、番地だけなら市区町村にする', () {
    expect(
      placeLabel(name: 'みどり公園', locality: '緑市', subLocality: '本町'),
      'みどり公園',
    );
    expect(
      placeLabel(
        name: '1丁目2-3',
        street: '1丁目2-3',
        locality: '緑市',
        subLocality: '本町',
      ),
      '緑市本町',
    );
    expect(placeLabel(name: '', administrativeArea: '東京都'), '東京都');
    expect(placeLabel(), isNull);
  });

  test('オンにすると月の写真を 1 回だけ読み、オフにすると消える', () async {
    final src = FakeSource(photos: [photo('a', DateTime(2026, 12, 6, 10))]);
    final m = Memories(source: src);
    expect(m.photosOn(DateTime(2026, 12, 6)), isEmpty);
    m.ensureMonth(DateTime(2026, 12)); // オフのときは読まない
    expect(src.rangeCalls, 0);

    expect(await m.setEnabled(true), isTrue);
    m.ensureMonth(DateTime(2026, 12));
    m.ensureMonth(DateTime(2026, 12));
    await settle();
    expect(src.rangeCalls, 1);
    expect(m.photosOn(DateTime(2026, 12, 6)).single.id, 'a');

    await m.setEnabled(false);
    expect(m.photosOn(DateTime(2026, 12, 6)), isEmpty);
  });

  test('許可されなければオンにならない。前回オンでも許可がなければオフ', () async {
    final src = FakeSource(allow: false);
    final m = Memories(source: src);
    expect(await m.setEnabled(true), isFalse);
    expect(m.enabled, isFalse);

    SharedPreferences.setMockInitialValues({'memories.enabled': true});
    final again = Memories(source: FakeSource(allow: false));
    await again.load();
    expect(again.enabled, isFalse);
    final ok = Memories(source: FakeSource());
    await ok.load();
    expect(ok.enabled, isTrue);
  });

  test('iPhone 以外では使えない', () async {
    final m = Memories(source: FakeSource(), supported: false);
    expect(await m.setEnabled(true), isFalse);
    expect(m.enabled, isFalse);
  });

  test('その日の場所は重なりをまとめ、地名を調べるのは何枚かだけ', () async {
    final day = DateTime(2026, 12, 6);
    final photos = [
      for (var i = 0; i < 30; i++) photo('p$i', DateTime(2026, 12, 6, 8, i)),
    ];
    final src = FakeSource(
      photos: photos,
      places: {for (var i = 0; i < 30; i++) 'p$i': i < 15 ? 'みどり公園' : '駅前カフェ'},
    );
    final m = Memories(source: src);
    await m.setEnabled(true);
    m.ensureMonth(DateTime(2026, 12));
    await settle();
    final places = await m.placesOn(day, const Locale('ja'));
    expect(places, ['みどり公園', '駅前カフェ']);
    expect(src.placeCalls, lessThanOrEqualTo(6));
    // 2 回目は覚えている分を使う
    final before = src.placeCalls;
    await m.placesOn(day, const Locale('ja'));
    expect(src.placeCalls, before);
  });

  testWidgets('オフの人には「オンにする」を出し、許可がなければ設定へ案内する', (tester) async {
    final src = FakeSource(allow: false);
    final m = Memories(source: src);
    await tester.pumpWidget(
      app(
        MemorySection(
          memories: m,
          day: DateTime(2026, 12, 6),
          onRecord: (_, _) {},
        ),
      ),
    );
    expect(find.text('思い出カレンダー'), findsOneWidget);
    await tester.tap(find.text('オンにする'));
    await tester.pumpAndSettle();
    expect(find.textContaining('写真を見る許可がありません'), findsOneWidget);
    await tester.tap(find.text('設定を開く'));
    expect(src.settingsOpened, isTrue);
  });

  testWidgets('その日の写真の枚数と場所を出し、予定に残せる', (tester) async {
    final day = DateTime(2026, 12, 6);
    final src = FakeSource(
      photos: [
        photo('a', DateTime(2026, 12, 6, 10)),
        photo('b', DateTime(2026, 12, 6, 14)),
      ],
      places: {'a': 'みどり公園', 'b': 'みどり公園'},
    );
    final m = Memories(source: src);
    await m.setEnabled(true);
    m.ensureMonth(DateTime(2026, 12));
    await tester.runAsync(settle);

    String? gotPlace;
    List<MemoryPhoto>? gotPhotos;
    await tester.pumpWidget(
      app(
        MemorySection(
          memories: m,
          day: day,
          onRecord: (place, photos) {
            gotPlace = place;
            gotPhotos = photos;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('この日の写真（2枚）'), findsOneWidget);
    expect(find.text('みどり公園'), findsOneWidget);
    await tester.tap(find.text('思い出として予定に残す'));
    expect(gotPlace, 'みどり公園');
    expect(gotPhotos!.map((p) => p.id), ['a', 'b']);
  });

  testWidgets('写真がない日は何も出さない', (tester) async {
    final m = Memories(source: FakeSource());
    await m.setEnabled(true);
    await tester.pumpWidget(
      app(
        MemorySection(
          memories: m,
          day: DateTime(2026, 12, 6),
          onRecord: (_, _) {},
        ),
      ),
    );
    expect(find.byType(Divider), findsNothing);
  });
}
