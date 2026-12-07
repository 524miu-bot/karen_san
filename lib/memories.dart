import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';
import 'x_archive/x_archive.dart' show dayKey;

/// 思い出カレンダー：iPhone の写真を、撮った日のマスに小さく出す。
///
/// 写真はサーバーに送らない。iPhone の中で読むだけ（家族にも見えない）。
/// 地名も iPhone の機能（Apple の地図）で調べるので、費用はかからない。

/// 思い出カレンダーが使えるか（iPhone のアプリだけ）。
bool get memoriesSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// 端末の中の写真 1 枚。
@immutable
class MemoryPhoto {
  const MemoryPhoto({required this.id, required this.taken});

  final String id;
  final DateTime taken;
}

/// 日付ごとに分ける。それぞれの日の中は撮った順（古い順）。
Map<String, List<MemoryPhoto>> groupPhotosByDay(Iterable<MemoryPhoto> photos) {
  final byDay = <String, List<MemoryPhoto>>{};
  for (final p in photos) {
    (byDay[dayKey(p.taken)] ??= []).add(p);
  }
  for (final list in byDay.values) {
    list.sort((a, b) => a.taken.compareTo(b.taken));
  }
  return byDay;
}

/// 地名の見出し。お店や施設の名前があればそれを、なければ「市区町村＋町名」。
String? placeLabel({
  String? name,
  String? street,
  String? subLocality,
  String? locality,
  String? administrativeArea,
}) {
  String? clean(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();
  final n = clean(name);
  // 番地だけの名前（「1丁目2-3」など）は、施設の名前ではないので使わない
  final looksLikeAddress =
      n != null &&
      (n == clean(street) || RegExp(r'^[0-9０-９丁目番地号\-－ー\s]+$').hasMatch(n));
  if (n != null && !looksLikeAddress) return n;
  final area = [clean(locality), clean(subLocality)].whereType<String>().join();
  if (area.isNotEmpty) return area;
  return clean(administrativeArea);
}

/// 写真の読み方（テストでは差し替える）。
abstract class MemorySource {
  /// 許可を求めずに、いま読めるか。
  Future<bool> hasAccess();

  /// 許可を求める（最初の 1 回だけ iPhone の確認が出る）。
  Future<bool> requestAccess();

  /// iPhone の設定を開く（許可を「なし」にした人が、あとで変えるため）。
  Future<void> openSettings();

  Future<List<MemoryPhoto>> photosBetween(DateTime from, DateTime to);

  Future<Uint8List?> thumbnail(String id, int size);

  /// 撮った場所の地名（場所が残っていない写真は null）。
  Future<String?> placeName(String id, Locale locale);
}

/// 本物：iPhone の写真ライブラリ。
class DeviceMemorySource implements MemorySource {
  /// 1 か月で読む写真の上限（たくさん撮る人でも重くならないように）。
  static const maxPerRange = 3000;

  final Map<String, AssetEntity> _assets = {};

  @override
  Future<bool> hasAccess() async => (await PhotoManager.getPermissionState(
    requestOption: const PermissionRequestOption(),
  )).hasAccess;

  @override
  Future<bool> requestAccess() async =>
      (await PhotoManager.requestPermissionExtend()).hasAccess;

  @override
  Future<void> openSettings() => PhotoManager.openSetting();

  @override
  Future<List<MemoryPhoto>> photosBetween(DateTime from, DateTime to) async {
    final filter = FilterOptionGroup(
      createTimeCond: DateTimeCond(min: from, max: to),
      orders: const [OrderOption(type: OrderOptionType.createDate, asc: true)],
    );
    final count = await PhotoManager.getAssetCount(
      filterOption: filter,
      type: RequestType.image,
    );
    if (count == 0) return const [];
    final list = await PhotoManager.getAssetListRange(
      start: 0,
      end: count.clamp(1, maxPerRange),
      filterOption: filter,
      type: RequestType.image,
    );
    for (final a in list) {
      _assets[a.id] = a;
    }
    return [
      for (final a in list) MemoryPhoto(id: a.id, taken: a.createDateTime),
    ];
  }

  Future<AssetEntity?> _asset(String id) async {
    final cached = _assets[id];
    if (cached != null) return cached;
    final a = await AssetEntity.fromId(id);
    if (a != null) _assets[id] = a;
    return a;
  }

  @override
  Future<Uint8List?> thumbnail(String id, int size) async {
    final a = await _asset(id);
    return a?.thumbnailDataWithSize(ThumbnailSize.square(size), quality: 85);
  }

  @override
  Future<String?> placeName(String id, Locale locale) async {
    final a = await _asset(id);
    if (a == null) return null;
    final ll = await a.latlngAsync();
    if (ll == null || (ll.latitude == 0 && ll.longitude == 0)) return null;
    final marks = await geo.Geocoding(locale: locale)
        .placemarkFromCoordinates(ll.latitude, ll.longitude);
    if (marks.isEmpty) return null;
    final m = marks.first;
    return placeLabel(
      name: m.name,
      street: m.street,
      subLocality: m.subLocality,
      locality: m.locality,
      administrativeArea: m.administrativeArea,
    );
  }
}

/// 思い出カレンダーの状態（オン・オフと、読み込んだ写真）。
class Memories extends ChangeNotifier {
  Memories({MemorySource? source, this.supported = true})
    : _source = source ?? DeviceMemorySource();

  static final Memories instance = Memories(supported: memoriesSupported);

  static const _prefKey = 'memories.enabled';

  /// サムネイルを覚えておく枚数（多すぎるとメモリを使うため）。
  static const _thumbCacheSize = 300;

  final MemorySource _source;
  final bool supported;

  bool _loaded = false;
  bool _enabled = false;
  bool get enabled => supported && _enabled;

  final Map<String, List<MemoryPhoto>> _byDay = {};
  final Set<String> _loadedMonths = {};
  final Map<String, Future<Uint8List?>> _thumbs = {};
  final Map<String, Future<String?>> _places = {};

  /// 保存してある「オン・オフ」を読む。オンでも許可がなくなっていたらオフにする。
  Future<void> load() async {
    if (!supported || _loaded) return;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_prefKey) != true) return;
    if (!await _source.hasAccess()) return;
    _enabled = true;
    notifyListeners();
  }

  /// オンにする（許可を求める）・オフにする。オンにできたら true。
  Future<bool> setEnabled(bool on) async {
    if (!supported) return false;
    if (on && !await _source.requestAccess()) return false;
    _enabled = on;
    if (!on) {
      _byDay.clear();
      _loadedMonths.clear();
      _thumbs.clear();
      _places.clear();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, on);
    notifyListeners();
    return true;
  }

  Future<void> openSettings() => _source.openSettings();

  /// その月のマス（前後の週も含む）の写真を読み込む。何度呼んでも 1 回だけ読む。
  void ensureMonth(DateTime month) {
    if (!enabled) return;
    final key = '${month.year}-${month.month}';
    if (!_loadedMonths.add(key)) return;
    // 月のマスは前月末・翌月初めの週も出るので、少し広めに読む
    final from = DateTime(month.year, month.month, 1 - 7);
    final to = DateTime(month.year, month.month + 1, 1 + 14);
    _source
        .photosBetween(from, to)
        .then((photos) {
          if (!enabled) return;
          _byDay.addAll(groupPhotosByDay(photos));
          notifyListeners();
        })
        .catchError((Object _) {
          _loadedMonths.remove(key); // 次に開いたとき、もう一度読む
        });
  }

  /// その日の写真（撮った順）。
  List<MemoryPhoto> photosOn(DateTime day) =>
      enabled ? _byDay[dayKey(day)] ?? const [] : const [];

  Future<Uint8List?> thumbnail(String id, int size) {
    final key = '$id@$size';
    final cached = _thumbs.remove(key);
    if (cached != null) {
      _thumbs[key] = cached; // 最近使ったものを後ろへ
      return cached;
    }
    if (_thumbs.length >= _thumbCacheSize) _thumbs.remove(_thumbs.keys.first);
    return _thumbs[key] = _source
        .thumbnail(id, size)
        .catchError((Object _) => null);
  }

  /// その日に行った場所（写真の場所から。重なりは 1 つにまとめ、最大 [max] か所）。
  Future<List<String>> placesOn(
    DateTime day,
    Locale locale, {
    int max = 3,
  }) async {
    final photos = photosOn(day);
    if (photos.isEmpty) return const [];
    // 地名を調べる回数を減らすため、1 日の中から間をあけて最大 6 枚だけ調べる
    final step = (photos.length / 6).ceil().clamp(1, photos.length);
    final picks = [for (var i = 0; i < photos.length; i += step) photos[i]];
    final names = <String>[];
    for (final p in picks) {
      final name = await (_places[p.id] ??= _source
          .placeName(p.id, locale)
          .catchError((Object _) => null));
      if (name != null && !names.contains(name)) names.add(name);
      if (names.length >= max) break;
    }
    return names;
  }
}

/// 写真の小さな四角（読み込み中は薄い灰色）。
class MemoryThumb extends StatelessWidget {
  const MemoryThumb({
    super.key,
    required this.memories,
    required this.photo,
    required this.size,
    this.radius = 4,
    this.pixels,
  });

  final Memories memories;
  final MemoryPhoto photo;

  /// 一辺の大きさ。null なら入れ物いっぱいに広げる（そのときは [pixels] が要る）。
  final double? size;
  final double radius;

  /// 読み込む画像の大きさ（省略時は画面の大きさに合わせる）。
  final int? pixels;

  @override
  Widget build(BuildContext context) {
    final px =
        pixels ??
        ((size ?? 64) * MediaQuery.devicePixelRatioOf(context)).ceil();
    final placeholder = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: FutureBuilder<Uint8List?>(
          future: memories.thumbnail(photo.id, px),
          builder: (context, snap) => snap.data == null
              ? ColoredBox(color: placeholder)
              : Image.memory(
                  snap.data!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
        ),
      ),
    );
  }
}

/// 日付を押したときの「この日の写真」。オフの人には、オンにする案内を出す。
class MemorySection extends StatefulWidget {
  const MemorySection({
    super.key,
    required this.memories,
    required this.day,
    required this.onRecord,
  });

  final Memories memories;
  final DateTime day;

  /// 「思い出として予定に残す」：最初に見つかった場所と、その日の写真。
  final void Function(String? place, List<MemoryPhoto> photos) onRecord;

  @override
  State<MemorySection> createState() => _MemorySectionState();
}

class _MemorySectionState extends State<MemorySection> {
  Future<List<String>>? _places;
  int _placesFor = -1;

  Future<void> _turnOn() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final ok = await widget.memories.setEnabled(true);
    if (ok) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.memoriesDenied),
        action: SnackBarAction(
          label: l10n.memoriesOpenSettings,
          onPressed: widget.memories.openSettings,
        ),
      ),
    );
  }

  void _showLarge(MemoryPhoto photo) {
    showDialog<void>(
      context: context,
      builder: (c) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: GestureDetector(
          onTap: () => Navigator.pop(c),
          child: InteractiveViewer(
            child: AspectRatio(
              aspectRatio: 1,
              child: MemoryThumb(
                memories: widget.memories,
                photo: photo,
                size: 600,
                radius: 0,
                pixels: 1200,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: widget.memories,
      builder: (context, _) {
        final m = widget.memories;
        if (!m.enabled) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.memoriesTitle),
                subtitle: Text(l10n.memoriesSubtitle),
                trailing: TextButton(
                  onPressed: _turnOn,
                  child: Text(l10n.memoriesTurnOn),
                ),
              ),
            ],
          );
        }
        final photos = m.photosOn(widget.day);
        if (photos.isEmpty) return const SizedBox.shrink();
        if (_placesFor != photos.length) {
          _placesFor = photos.length;
          _places = m.placesOn(widget.day, Localizations.localeOf(context));
        }
        final theme = Theme.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Text(
                l10n.memoriesOfDay(photos.length),
                style: theme.textTheme.titleSmall,
              ),
            ),
            FutureBuilder<List<String>>(
              future: _places,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox(height: 20);
                }
                final places = snap.data ?? const <String>[];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.place_outlined,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          places.isEmpty
                              ? l10n.memoriesNoPlace
                              : places.join('・'),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => _showLarge(photos[i]),
                  child: MemoryThumb(
                    memories: m,
                    photo: photos[i],
                    size: 72,
                    radius: 6,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FutureBuilder<List<String>>(
                  future: _places,
                  builder: (context, snap) => OutlinedButton.icon(
                    onPressed: () => widget.onRecord(
                      (snap.data ?? const <String>[]).firstOrNull,
                      photos,
                    ),
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: Text(l10n.memoriesRecord),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
