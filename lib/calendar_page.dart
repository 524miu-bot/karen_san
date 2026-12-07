import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'bulk_import.dart';
import 'calendar_settings_page.dart';
import 'categories.dart';
import 'event_editor_page.dart';
import 'planner.dart';
import 'routine_page.dart';
import 'streams.dart';
import 'l10n.dart';
import 'maps.dart';
import 'memories.dart';
import 'pinch_detector.dart';
import 'models.dart';
import 'oshi.dart';
import 'oshi_page.dart' show oshiDotColorMap;
import 'repository.dart';
import 'x_archive/x_archive.dart';

const _sundayColor = Color(0xFFD32F2F);
const _saturdayColor = Color(0xFF1976D2);

/// 曜日の見出し用（日曜は赤、土曜は青）。
Color? _weekdayColor(DateTime day) => switch (day.weekday) {
  DateTime.sunday => _sundayColor,
  DateTime.saturday => _saturdayColor,
  _ => null,
};

/// 日付の色。祝日・休日は曜日にかかわらず赤。
Color? _dayColor(DateTime day, {required bool isHoliday}) =>
    isHoliday ? _sundayColor : _weekdayColor(day);

/// 1 日の中での並び順：複数日・終日の予定を上に、時間指定は開始順。
int _compareEvents(CalendarEvent a, CalendarEvent b) {
  int rank(CalendarEvent e) =>
      e.end.difference(e.start) > const Duration(days: 1)
      ? 0
      : (e.allDay ? 1 : 2);
  final r = rank(a).compareTo(rank(b));
  if (r != 0) return r;
  final s = a.start.compareTo(b.start);
  if (s != 0) return s;
  return (a.id ?? '').compareTo(b.id ?? '');
}

/// 予定の色。家族で共有する予定は誰の予定かで、自分だけの予定は種類の色で色分けする。
Color eventColor(
  Family family,
  CalendarEvent e, [
  Map<String, Category> categories = const {},
]) {
  if (e.kind == CalendarKind.family) return family.colorOf(e.owner);
  return categories[categoryOf(e)]?.displayColor ?? workColor;
}

/// 画面の下の方（マスや一覧）に予定の種類を渡す。
class CategoryScope extends InheritedWidget {
  const CategoryScope({
    super.key,
    required this.categories,
    required super.child,
  });

  final Map<String, Category> categories;

  static Map<String, Category> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CategoryScope>()?.categories ??
      const {};

  @override
  bool updateShouldNotify(CategoryScope old) => old.categories != categories;
}

/// 縦スクロールの月のページ番号の基準（この番号が今月）。
const monthPagerCenter = 1200;

/// 家庭（家族で共有）と仕事（本人だけ）をまとめて表示するカレンダー。
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, required this.user, required this.familyId});

  final User user;
  final String familyId;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime _focusedDay = _today();
  late DateTime _selectedDay = _today();
  late Stream<List<CalendarEvent>> _eventsStream = _streamFor(_focusedDay);
  late final Stream<Family> _familyStream = Repository.instance.watchFamily(
    widget.familyId,
  );
  List<CalendarEvent> _events = const [];

  /// 左右のスワイプで切り替える表示カレンダー（すべて・家庭・バスケ＋空手 など）。
  int _viewIndex = 0;
  late final PageController _viewPager = PageController();
  late final DateTime _thisMonth = DateTime(_today().year, _today().month);

  /// 自分だけの種類と、自分で作った表示カレンダー。
  late final StreamSubscription<
    ({Map<String, Category> categories, List<CalendarViewDef>? views})
  >
  _settingsSub = Repository.instance
      .watchMyCalendarSettings(widget.user.uid)
      .listen(
        (s) => setState(() {
          _myCategories = s.categories;
          _savedViews = s.views;
        }),
        onError: (_) {},
      );
  Map<String, Category> _myCategories = const {};
  List<CalendarViewDef>? _savedViews;

  List<CalendarViewDef> _views(BuildContext context) {
    final l10n = context.l10n;
    final saved = _savedViews;
    return saved == null
        ? defaultViews(
            allName: l10n.viewAll,
            familyName: l10n.family,
            workName: l10n.work,
          )
        : withAllFirst(saved, allName: l10n.viewAll);
  }

  CalendarViewDef _currentView(BuildContext context) {
    final views = _views(context);
    return views[_viewIndex.clamp(0, views.length - 1)];
  }

  List<Category> _categories(BuildContext context, Family family) =>
      mergeCategories(
        familyName: context.l10n.family,
        workName: context.l10n.work,
        shared: family.categories,
        private: _myCategories,
      );

  late final Place _place = Place(
    familyId: widget.familyId,
    uid: widget.user.uid,
  );

  bool _isVisible(CalendarEvent e) => _currentView(context).shows(e);

  /// 取り込んだ X の投稿（本人のものだけ）。
  late Stream<Map<String, List<XPost>>> _xStream = _xStreamFor(
    DateTime(_focusedDay.year, _focusedDay.month - 1, 1),
    days: 100,
  );
  Map<String, List<XPost>> _xPosts = const {};
  bool _showX = true;

  /// 写真の表示（ピンチアウトで入り、ピンチインで戻る）。思い出カレンダーがオンのときだけ。
  bool _photoModeOn = false;
  bool get _photoMode => _photoModeOn && _memories.enabled;

  /// ピンチアウトの途中の拡大（1〜[_maxZoom]）。マスが大きくなり、隠れていた予定の文字が出る。
  /// 指を離すと元に戻る。[_maxZoom] を超えたら写真の表示に切り替わる。
  static const _maxZoom = 1.35;
  double _zoom = 1;
  Offset _zoomFocal = const Offset(0.5, 0.5);

  /// 2 本の指で触っている間は、スワイプでページが動かないようにする。
  bool _pinching = false;

  void _onZoom(double ratio, Offset focal) {
    final zoom = _photoMode ? 1.0 : ratio.clamp(1.0, _maxZoom);
    if (_pinching && zoom == _zoom && focal == _zoomFocal) return;
    setState(() {
      _pinching = true;
      _zoom = zoom;
      _zoomFocal = focal;
    });
  }

  void _onZoomEnd() => setState(() {
    _pinching = false;
    _zoom = 1;
  });

  void _setPhotoMode(bool on, {bool byPinch = false}) {
    if (on == _photoMode || (on && !_memories.enabled)) return;
    setState(() => _photoModeOn = on);
    if (byPinch && on) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.memoriesPhotoModeOn),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  /// 推し（本人だけの設定）。日付を押したときに X 検索のボタンを出す。
  late final StreamSubscription<List<Oshi>> _oshiSub = Repository.instance
      .watchOshi(widget.user.uid)
      .listen((list) {
        setState(() => _oshi = list);
        _watchOshiDays(list);
      }, onError: (_) {});
  List<Oshi> _oshi = const [];

  /// ★の推しが投稿した日（ユーザー名の小文字 → 日付）。
  final Map<String, Set<String>> _oshiDays = {};
  final Map<String, StreamSubscription<Set<String>>> _oshiDaySubs = {};

  void _watchOshiDays(List<Oshi> list) {
    final want = oshiDotColorMap(list).keys.toSet();
    for (final h in _oshiDaySubs.keys.toList()) {
      if (want.contains(h)) continue;
      _oshiDaySubs.remove(h)?.cancel();
      _oshiDays.remove(h);
    }
    for (final h in want) {
      _oshiDaySubs[h] ??= Repository.instance
          .watchOshiPostDays(h)
          .listen(
            (days) => setState(() => _oshiDays[h] = days),
            onError: (_) {},
          );
    }
  }

  /// その日に投稿した★の推しの色。
  List<Color> _oshiDotsOn(DateTime d) {
    final key = dayKey(d);
    return [
      for (final e in oshiDotColorMap(_oshi).entries)
        if (_oshiDays[e.key]?.contains(key) ?? false) e.value,
    ];
  }

  /// 思い出カレンダー（iPhone の写真）。
  final Memories _memories = Memories.instance;

  void _onMemories() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _oshiSub; // 読み込みを始める
    _settingsSub;
    _memories.addListener(_onMemories);
    _memories.load();
  }

  @override
  void dispose() {
    _memories.removeListener(_onMemories);
    _oshiSub.cancel();
    for (final sub in _oshiDaySubs.values) {
      sub.cancel();
    }
    _settingsSub.cancel();
    _viewPager.dispose();
    super.dispose();
  }

  Stream<Map<String, List<XPost>>> _xStreamFor(
    DateTime from, {
    required int days,
  }) {
    return Repository.instance.watchXPosts(
      widget.user.uid,
      from: from,
      to: DateTime(from.year, from.month, from.day + days),
    );
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// 表示月の前後 1 か月分を読み込む（月をまたぐ予定も表示するため）。
  /// 家庭・仕事の予定と、家庭・仕事のルーティーンをまとめる。
  Stream<List<CalendarEvent>> _streamFor(DateTime month) {
    final from = DateTime(month.year, month.month - 1, 1);
    final to = DateTime(month.year, month.month + 2, 1);
    final repo = Repository.instance;
    Stream<List<CalendarEvent>> routines(CalendarKind kind) => repo
        .watchRoutines(_place, kind)
        .map((rs) => routineOccurrences(rs, from, to));
    return combineLatestLists([
      repo.watchEvents(_place, CalendarKind.family, from: from, to: to),
      repo.watchEvents(_place, CalendarKind.work, from: from, to: to),
      routines(CalendarKind.family),
      routines(CalendarKind.work),
    ]);
  }

  void _onPageChanged(DateTime focusedDay) {
    setState(() {
      _focusedDay = focusedDay;
      _eventsStream = _streamFor(focusedDay);
      _xStream = _xStreamFor(
        DateTime(focusedDay.year, focusedDay.month - 1, 1),
        days: 100,
      );
    });
  }

  void _openEditor(Family family, {CalendarEvent? event, DateTime? day}) {
    if (event != null && event.isRoutine) {
      _showRoutineActions(family, event);
      return;
    }
    // 種類が 1 つだけの表示カレンダーなら、新しい予定もその種類にする
    final only = _currentView(context).categoryIds;
    final initial = only != null && only.length == 1
        ? _categories(
            context,
            family,
          ).where((c) => c.id == only.first).firstOrNull
        : null;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventEditorPage(
          family: family,
          initialDay: day ?? _selectedDay,
          event: event,
          initialCategoryId: initial?.id ?? Category.familyId,
          initialKind: initial?.kind ?? CalendarKind.family,
        ),
      ),
    );
  }

  /// 日付をタップしたときに、その日の予定を下から表示する。
  void _showDay(Family family, DateTime day) {
    final categories = {for (final c in _categories(context, family)) c.id: c};
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 720),
      builder: (sheetContext) => CategoryScope(
        categories: categories,
        child: StreamBuilder<List<CalendarEvent>>(
          stream: _streamFor(day),
          initialData: _events,
          builder: (context, snap) {
            final dayEvents =
                (snap.data ?? const <CalendarEvent>[])
                    .where((e) => _isVisible(e) && e.occursOn(day))
                    .toList()
                  ..sort(_compareEvents);
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.6,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat.MMMEd(context.localeName)
                                    .format(day),
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: _dayColor(
                                        day,
                                        isHoliday:
                                            localizedHolidayName(
                                              context,
                                              day,
                                            ) !=
                                            null,
                                      ),
                                    ),
                              ),
                              if (localizedHolidayName(context, day)
                                  case final name?)
                                Text(
                                  name,
                                  style: const TextStyle(color: _sundayColor),
                                ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _openEditor(family, day: day);
                          },
                          icon: const Icon(Icons.add),
                          label: Text(context.l10n.addEvent),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: StreamBuilder<Map<String, List<XPost>>>(
                      stream: _xStreamFor(day, days: 1),
                      initialData: {
                        dayKey(day): _xPosts[dayKey(day)] ?? const [],
                      },
                      builder: (context, xSnap) {
                        final dayPosts = xSnap.data?[dayKey(day)];
                        final posts = _showX && dayPosts != null
                            ? dayPosts
                            : const <XPost>[];
                        return ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(bottom: 24),
                          children: [
                            if (dayEvents.isEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  16,
                                  20,
                                  24,
                                ),
                                child: Text(context.l10n.noEvents),
                              ),
                            for (final e in dayEvents)
                              _EventTile(
                                event: e,
                                family: family,
                                onTap: () {
                                  Navigator.pop(sheetContext);
                                  _openEditor(family, event: e);
                                },
                              ),
                            if (_memories.supported)
                              MemorySection(
                                memories: _memories,
                                day: day,
                                onRecord: (place, photos) {
                                  Navigator.pop(sheetContext);
                                  _recordMemory(family, day, place, photos);
                                },
                              ),
                            if (posts.isNotEmpty) ...[
                              const Divider(),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  4,
                                  20,
                                  4,
                                ),
                                child: Text(
                                  context.l10n.xPostsOfDay(posts.length),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              for (final p in posts) _XPostTile(post: p),
                            ],
                            if (_oshi.isNotEmpty) ...[
                              const Divider(),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  4,
                                  20,
                                  4,
                                ),
                                child: Text(
                                  context.l10n.oshiPostsOfDay,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              for (final o in _oshi)
                                ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  leading: Icon(
                                    Icons.favorite_outline,
                                    color: oshiDotColorMap(
                                      _oshi,
                                    )[o.handle.toLowerCase()],
                                  ),
                                  title: Text(o.label),
                                  subtitle: Text(
                                    (_oshiDays[o.handle.toLowerCase()]
                                                ?.contains(dayKey(day)) ??
                                            false)
                                        ? '${context.l10n.oshiPostedThisDay}・${context.l10n.viewOnX}'
                                        : context.l10n.viewOnX,
                                  ),
                                  trailing: const Icon(
                                    Icons.open_in_new,
                                    size: 16,
                                  ),
                                  onTap: () => launchUrl(
                                    o.searchUrl(day),
                                    mode: LaunchMode.externalApplication,
                                  ),
                                ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// 写真から「〇〇に行った」の予定を作る（時間は最初と最後の写真）。
  void _recordMemory(
    Family family,
    DateTime day,
    String? place,
    List<MemoryPhoto> photos,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventEditorPage(
          family: family,
          initialDay: day,
          initialTitle: place == null ? '' : context.l10n.memoriesWentTo(place),
          initialLocation: place ?? '',
          initialStart: photos.isEmpty ? null : photos.first.taken,
          initialEnd: photos.isEmpty ? null : photos.last.taken,
        ),
      ),
    );
  }

  /// ルーティーンの予定を押したとき：その日だけ休みにするか、ルーティーンを編集する。
  Future<void> _showRoutineActions(Family family, CalendarEvent event) async {
    final routine = await Repository.instance.getRoutine(
      _place,
      event.kind,
      event.routineId!,
    );
    if (routine == null || !mounted) return;
    final day = DateTime(event.start.year, event.start.month, event.start.day);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.repeat),
              title: Text(routine.title),
              subtitle: Text(context.l10n.routineLabel),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.event_busy_outlined),
              title: Text(
                context.l10n.skipThisDay(
                  DateFormat.MMMEd(context.localeName).format(day),
                ),
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                await Repository.instance.skipRoutineOn(_place, routine, day);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(context.l10n.editRoutine),
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RoutineEditorPage(
                      family: family,
                      place: _place,
                      routine: routine,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Family>(
      stream: _familyStream,
      builder: (context, familySnap) {
        final family = familySnap.data;
        return StreamBuilder<Map<String, List<XPost>>>(
          stream: _xStream,
          builder: (context, xSnap) {
            // 取り込みがない・読めないときは空として扱う（予定の表示には影響させない）
            _xPosts = xSnap.data ?? const {};
            return _buildScaffold(family, familySnap);
          },
        );
      },
    );
  }

  Widget _buildScaffold(Family? family, AsyncSnapshot<Family> familySnap) {
    return Scaffold(
      appBar: AppBar(
        title: Text(family?.name ?? context.l10n.appTitle),
        actions: [
          if (family != null)
            IconButton(
              tooltip: context.l10n.aiCamera,
              icon: const Icon(Icons.photo_camera_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BulkImportPage(
                    family: family,
                    place: _place,
                    startWithCamera: true,
                  ),
                ),
              ),
            ),
          if (family != null)
            IconButton(
              tooltip: context.l10n.bulkTitle,
              icon: const Icon(Icons.playlist_add),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BulkImportPage(family: family, place: _place),
                ),
              ),
            ),
          if (_memories.enabled)
            IconButton(
              tooltip: _photoMode
                  ? context.l10n.memoriesShowEvents
                  : context.l10n.memoriesShowPhotos,
              isSelected: _photoMode,
              onPressed: () => _setPhotoMode(!_photoMode),
              icon: const Icon(Icons.photo_library_outlined),
              selectedIcon: const Icon(Icons.photo_library),
            ),
          if (_xPosts.isNotEmpty)
            IconButton(
              tooltip: _showX
                  ? context.l10n.hideXPosts
                  : context.l10n.showXPosts,
              isSelected: _showX,
              onPressed: () => setState(() => _showX = !_showX),
              icon: Text(
                '𝕏',
                style: TextStyle(
                  fontSize: 18,
                  color: _showX ? null : Theme.of(context).disabledColor,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: family == null
          ? null
          : FloatingActionButton(
              tooltip: context.l10n.addEvent,
              onPressed: () => _openEditor(family),
              child: const Icon(Icons.add),
            ),
      body: familySnap.hasError
          ? Center(child: Text(context.l10n.loadFailed('${familySnap.error}')))
          : family == null
          ? const Center(child: CircularProgressIndicator())
          : _buildCalendar(family),
    );
  }

  /// 「＋」：好きな名前の種類を作り、その種類だけを出すカレンダーも一緒に作って切り替える。
  Future<void> _quickAddCalendar(List<CalendarViewDef> views) async {
    final c = await editCategory(context, _place);
    if (c == null || !mounted) return;
    final view = CalendarViewDef(
      id: Repository.newViewId(),
      name: c.name,
      categoryIds: {c.id},
    );
    await Repository.instance.saveViews(widget.user.uid, [
      for (final v in views)
        if (!v.isAll) v,
      view,
    ]);
    // 新しいカレンダー（いちばん右）が表示に加わってから切り替える
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_viewPager.hasClients) return;
      _viewPager.animateToPage(
        views.length,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Widget _buildCalendar(Family family) {
    final views = _views(context);
    final categories = _categories(context, family);
    final byId = {for (final c in categories) c.id: c};
    return CategoryScope(
      categories: byId,
      child: StreamBuilder<List<CalendarEvent>>(
        stream: _eventsStream,
        builder: (context, snap) {
          _events = snap.data ?? const <CalendarEvent>[];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                children: [
                  ViewChips(
                    views: views,
                    selected: _viewIndex.clamp(0, views.length - 1),
                    onSelected: (i) => _viewPager.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    ),
                    onEdit: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CalendarSettingsPage(
                          familyId: widget.familyId,
                          uid: widget.user.uid,
                        ),
                      ),
                    ),
                    onAdd: () => _quickAddCalendar(views),
                  ),
                  if (snap.hasError)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        context.l10n.eventsLoadFailed('${snap.error}'),
                      ),
                    ),
                  // 左右：表示カレンダーの切り替え ／ 上下：月の移動
                  Expanded(
                    child: PinchDetector(
                      onPinch: (p) =>
                          _setPhotoMode(p == Pinch.open, byPinch: true),
                      onZoom: _onZoom,
                      onZoomEnd: _onZoomEnd,
                      child: PageView.builder(
                        controller: _viewPager,
                        physics: _pinching
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        itemCount: views.length,
                        onPageChanged: (i) => setState(() => _viewIndex = i),
                        itemBuilder: (context, i) => MonthPager(
                          key: ValueKey(views[i].id),
                          initialPage:
                              monthPagerCenter +
                              monthOffset(_thisMonth, _focusedDay),
                          thisMonth: _thisMonth,
                          onMonthChanged: _onPageChanged,
                          scrollable: !_pinching,
                          buildMonth: (month) =>
                              _buildMonth(family, month, views[i]),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 1 か月分のマス（6 週間）。
  Widget _buildMonth(Family family, DateTime month, CalendarViewDef view) {
    final days = monthGridDays(month);
    final today = _today();
    _memories.ensureMonth(month);
    List<CalendarEvent> eventsOn(DateTime d) =>
        _events.where((e) => view.shows(e) && e.occursOn(d)).toList()
          ..sort(_compareEvents);
    final zoomed = _zoom > 1;
    // 拡大中は、指の真ん中を中心にマスを大きく並べ直す（文字が大きくなるのではなく、
    // マスが広がって入りきらなかった予定が出てくる）。
    return LayoutBuilder(
      builder: (context, box) => ClipRect(
        child: OverflowBox(
          alignment: Alignment(_zoomFocal.dx * 2 - 1, _zoomFocal.dy * 2 - 1),
          minWidth: box.maxWidth * _zoom,
          maxWidth: box.maxWidth * _zoom,
          minHeight: box.maxHeight * _zoom,
          maxHeight: box.maxHeight * _zoom,
          child: _monthGrid(family, month, days, today, eventsOn, zoomed),
        ),
      ),
    );
  }

  Widget _monthGrid(
    Family family,
    DateTime month,
    List<DateTime> days,
    DateTime today,
    List<CalendarEvent> Function(DateTime) eventsOn,
    bool zoomed,
  ) {
    return Column(
      children: [
        Row(
          children: [
            for (final d in days.take(7))
              Expanded(
                child: SizedBox(
                  height: 24,
                  child: Center(
                    child: Text(
                      DateFormat.E(context.localeName).format(d),
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            _weekdayColor(d) ??
                            Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Expanded(
          child: Column(
            children: [
              for (var w = 0; w < 6; w++)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final d in days.skip(w * 7).take(7))
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              setState(() => _selectedDay = d);
                              _showDay(family, d);
                            },
                            onLongPress: () => _openEditor(family, day: d),
                            child: DayCell(
                              day: d,
                              events: eventsOn(d),
                              holiday: localizedHolidayName(context, d),
                              // 拡大中は祝日名を消して、予定の文字に場所をゆずる
                              showHolidayName: !zoomed,
                              xCount: _showX
                                  ? _xPosts[dayKey(d)]?.length ?? 0
                                  : 0,
                              oshiDots: _oshiDotsOn(d),
                              photo: _memories.photosOn(d).firstOrNull,
                              memories: _memories,
                              photoMode: _photoMode,
                              family: family,
                              isToday: isSameDay(d, today),
                              isSelected: isSameDay(d, _selectedDay),
                              isOutside: d.month != month.month,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 表示カレンダーの切り替えボタンの並び（左右スワイプと連動）と、編集ボタン。
class ViewChips extends StatelessWidget {
  const ViewChips({
    super.key,
    required this.views,
    required this.selected,
    required this.onSelected,
    required this.onEdit,
    this.onAdd,
  });

  final List<CalendarViewDef> views;
  final int selected;
  final ValueChanged<int> onSelected;
  final VoidCallback onEdit;

  /// 「＋」：好きな名前のカレンダーをすぐ増やす。
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              itemCount: views.length + (onAdd == null ? 0 : 1),
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, i) => i == views.length
                  ? ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: Text(context.l10n.addCalendarShort),
                      tooltip: context.l10n.addCalendarHelp,
                      onPressed: onAdd,
                    )
                  : ChoiceChip(
                      label: Text(views[i].name),
                      selected: i == selected,
                      showCheckmark: false,
                      onSelected: (_) => onSelected(i),
                    ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.editCalendars,
            icon: const Icon(Icons.tune),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

/// 月を縦にスクロールして移動するページ。上に「年月」と「今日」ボタン。
class MonthPager extends StatefulWidget {
  const MonthPager({
    super.key,
    required this.initialPage,
    required this.thisMonth,
    required this.onMonthChanged,
    required this.buildMonth,
    this.scrollable = true,
  });

  /// false のあいだは上下のスワイプで月を動かさない（ピンチの最中）。
  final bool scrollable;
  final int initialPage;
  final DateTime thisMonth;
  final ValueChanged<DateTime> onMonthChanged;
  final Widget Function(DateTime month) buildMonth;

  @override
  State<MonthPager> createState() => MonthPagerState();
}

class MonthPagerState extends State<MonthPager> {
  late final PageController _controller = PageController(
    initialPage: widget.initialPage,
  );
  late int _page = widget.initialPage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  DateTime _monthOf(int page) =>
      monthAt(widget.thisMonth, page - monthPagerCenter);

  @override
  Widget build(BuildContext context) {
    final month = _monthOf(_page);
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: Row(
            children: [
              const SizedBox(width: 48),
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat.yMMMM(context.localeName).format(month),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              IconButton(
                tooltip: context.l10n.today,
                icon: const Icon(Icons.today),
                onPressed: _page == monthPagerCenter
                    ? null
                    : () => _controller.animateToPage(
                        monthPagerCenter,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      ),
              ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            scrollDirection: Axis.vertical,
            physics: widget.scrollable
                ? null
                : const NeverScrollableScrollPhysics(),
            itemCount: monthPagerCenter * 2,
            onPageChanged: (p) {
              setState(() => _page = p);
              widget.onMonthChanged(_monthOf(p));
            },
            itemBuilder: (context, p) => widget.buildMonth(_monthOf(p)),
          ),
        ),
      ],
    );
  }
}

/// カレンダーの 1 マス。日付の下に、その日の予定を色付きの帯で並べる。
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.day,
    required this.events,
    required this.family,
    required this.isToday,
    required this.isSelected,
    required this.isOutside,
    this.holiday,
    this.xCount = 0,
    this.oshiDots = const [],
    this.photo,
    this.memories,
    this.photoMode = false,
    this.showHolidayName = true,
  });

  /// 祝日名を日付の横に出すか（日付の赤い色は、出さなくても残す）。
  final bool showHolidayName;

  /// 思い出カレンダー：その日の最初の写真（右上に小さく出す）。
  final MemoryPhoto? photo;
  final Memories? memories;

  /// 写真の表示（ピンチアウト）：写真のある日はマスいっぱいに写真を出す。
  final bool photoMode;

  /// その日に投稿した★の推しの色（小さな点で出す）。
  final List<Color> oshiDots;

  final DateTime day;
  final List<CalendarEvent> events;

  /// 祝日・休日の名前（なければ null）。
  final String? holiday;

  /// その日の X の投稿数（取り込んだ人だけに表示）。
  final int xCount;
  final Family family;
  final bool isToday;
  final bool isSelected;
  final bool isOutside;

  static const _chipHeight = 16.0;
  static const _chipGap = 2.0;
  static const _headerHeight = 22.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final numberColor = holiday != null
        ? _sundayColor
        : _weekdayColor(day) ?? scheme.onSurface;
    if (photoMode && photo != null && memories != null) {
      return _buildPhoto(context, scheme);
    }
    return Opacity(
      opacity: isOutside ? 0.45 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? scheme.primaryContainer.withValues(alpha: 0.4)
              : null,
          border: Border(
            top: BorderSide(color: scheme.outlineVariant, width: 0.5),
            left: BorderSide(color: scheme.outlineVariant, width: 0.5),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // 祝日名は日付の横に小さく出すので、予定の行数は減らさない。
            final room = constraints.maxHeight - _headerHeight;
            final fit = room <= 0
                ? 0
                : ((room + _chipGap) / (_chipHeight + _chipGap)).floor();
            // 入りきらないときは最後の 1 行を「+n」にする。
            final shown = events.length <= fit
                ? events.length
                : (fit - 1).clamp(0, fit);
            // 帯を 1 行も置けないほど小さいマスでは「+n」も出さない。
            final hidden = fit == 0 ? 0 : events.length - shown;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: _headerHeight,
                  child: Row(
                    children: [
                      const SizedBox(width: 1),
                      Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: isToday
                            ? BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                              )
                            : null,
                        child: Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isToday ? FontWeight.bold : null,
                            color: isToday ? scheme.onPrimary : numberColor,
                          ),
                        ),
                      ),
                      if (holiday != null && showHolidayName)
                        Expanded(
                          child: Text(
                            holiday!,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                            style: const TextStyle(
                              fontSize: 8,
                              height: 1.1,
                              color: _sundayColor,
                            ),
                          ),
                        ),
                      // 写真がある日は幅が足りないので、推しの点を縦に並べ、X の数は省く
                      if (photo != null && oshiDots.isNotEmpty)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final c in oshiDots.take(3))
                              Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.only(
                                  left: 1,
                                  bottom: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: c,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        )
                      else
                        for (final c in oshiDots)
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.only(left: 1),
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                            ),
                          ),
                      if ((holiday == null || !showHolidayName) &&
                          (xCount > 0 || photo != null))
                        const Spacer(),
                      if (xCount > 0 && photo == null)
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: Text(
                            '𝕏$xCount',
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 8,
                              height: 1.1,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      if (photo != null && memories != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: MemoryThumb(
                            memories: memories!,
                            photo: photo!,
                            size: 18,
                            radius: 3,
                          ),
                        ),
                    ],
                  ),
                ),
                for (final e in events.take(shown))
                  Padding(
                    padding: const EdgeInsets.only(bottom: _chipGap),
                    child: _EventChip(event: e, day: day, family: family),
                  ),
                if (hidden > 0)
                  SizedBox(
                    height: _chipHeight,
                    child: Center(
                      child: Text(
                        '+$hidden',
                        style: TextStyle(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

extension on DayCell {
  /// 写真の表示：写真をマスいっぱいに出し、日付と予定の数を写真の上に白で重ねる。
  Widget _buildPhoto(BuildContext context, ColorScheme scheme) {
    const shadow = [Shadow(blurRadius: 3, color: Colors.black87)];
    final px = (160 * MediaQuery.devicePixelRatioOf(context)).ceil();
    return Opacity(
      opacity: isOutside ? 0.45 : 1,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: scheme.outlineVariant, width: 0.5),
            left: BorderSide(color: scheme.outlineVariant, width: 0.5),
          ),
        ),
        foregroundDecoration: isSelected
            ? BoxDecoration(border: Border.all(color: scheme.primary, width: 2))
            : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MemoryThumb(
              memories: memories!,
              photo: photo!,
              size: null,
              radius: 0,
              pixels: px,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [Color(0x80000000), Color(0x00000000)],
                ),
              ),
            ),
            Positioned(
              left: 1,
              top: 1,
              child: Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: isToday
                    ? BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                      )
                    : null,
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isToday ? scheme.onPrimary : Colors.white,
                    shadows: isToday ? null : shadow,
                  ),
                ),
              ),
            ),
            if (events.isNotEmpty)
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: eventColor(
                      family,
                      events.first,
                      CategoryScope.of(context),
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${events.length}',
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// マスの中の予定 1 件分の帯。複数日の予定はマスをまたいでつながって見えるようにする。
class _EventChip extends StatelessWidget {
  const _EventChip({
    required this.event,
    required this.day,
    required this.family,
  });

  final CalendarEvent event;
  final DateTime day;
  final Family family;

  @override
  Widget build(BuildContext context) {
    final color = eventColor(family, event, CategoryScope.of(context));
    final isFirstDay = isSameDay(event.start, day);
    final nextDay = DateTime(day.year, day.month, day.day + 1);
    final isLastDay = !event.end.isAfter(nextDay);
    // 帯が続いている日は、週の始め（日曜）だけタイトルを出し直す。
    final showTitle = isFirstDay || day.weekday == DateTime.sunday;
    const radius = Radius.circular(3);
    return Container(
      height: DayCell._chipHeight,
      margin: EdgeInsets.only(
        left: isFirstDay ? 2 : 0,
        right: isLastDay ? 2 : 0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.horizontal(
          left: isFirstDay ? radius : Radius.zero,
          right: isLastDay ? radius : Radius.zero,
        ),
      ),
      child: showTitle
          ? Text(
              event.title,
              maxLines: 1,
              overflow: TextOverflow.clip,
              softWrap: false,
              style: const TextStyle(
                fontSize: 10,
                height: 1.2,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            )
          : null,
    );
  }
}

/// 日付をタップしたときの一覧の 1 行。
class _EventTile extends StatelessWidget {
  const _EventTile({
    required this.event,
    required this.family,
    required this.onTap,
  });

  final CalendarEvent event;
  final Family family;
  final VoidCallback onTap;

  String _timeText(BuildContext context) {
    final l10n = context.l10n;
    final md = DateFormat.Md(l10n.localeName);
    final sep = l10n.rangeSeparator;
    if (event.allDay) {
      final lastDay = event.end.subtract(const Duration(days: 1));
      if (isSameDay(event.start, lastDay)) return l10n.allDay;
      return '${md.format(event.start)}$sep${md.format(lastDay)}';
    }
    final sameDay = isSameDay(event.start, event.end);
    final hm = DateFormat('H:mm');
    final end = sameDay
        ? hm.format(event.end)
        : '${md.format(event.end)} ${hm.format(event.end)}';
    return '${hm.format(event.start)}$sep$end';
  }

  @override
  Widget build(BuildContext context) {
    final color = eventColor(family, event, CategoryScope.of(context));
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      _timeText(context),
                      ?CategoryScope.of(context)[categoryOf(event)]?.name,
                      if (event.kind == CalendarKind.family)
                        ownerName(context, family, event.owner),
                      if (event.isRoutine) context.l10n.routineLabel,
                    ].join('   '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (event.location.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 14),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              event.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (event.location.isNotEmpty)
              IconButton(
                tooltip: context.l10n.openInMaps,
                icon: const Icon(Icons.map_outlined),
                onPressed: () => openInMaps(context, event.location),
              ),
            Icon(event.isRoutine ? Icons.repeat : Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

/// 日付をタップしたときの一覧に出す X の投稿 1 件。押すと X で開く。
class _XPostTile extends StatelessWidget {
  const _XPostTile({required this.post});

  final XPost post;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall;
    return InkWell(
      onTap: () => launchUrl(post.url, mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 44,
              child: Text(
                DateFormat('H:mm').format(post.postedAt.toLocal()),
                style: muted,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.text.isEmpty ? context.l10n.noText : post.text),
                  const SizedBox(height: 2),
                  Text(
                    [
                      xKindLabel(context, post.kind),
                      if (post.hasMedia) context.l10n.hasImage,
                    ].join(' · '),
                    style: muted,
                  ),
                ],
              ),
            ),
            const Icon(Icons.open_in_new, size: 16),
          ],
        ),
      ),
    );
  }
}
