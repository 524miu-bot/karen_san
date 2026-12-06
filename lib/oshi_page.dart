import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import 'l10n.dart';
import 'oshi.dart';
import 'premium_page.dart';
import 'repository.dart';

/// 推しの点の色（★の順番）。
const oshiDotColors = [Color(0xFFE91E63), Color(0xFFFF9800), Color(0xFF00ACC1)];

/// ★の推しそれぞれの点の色。
Map<String, Color> oshiDotColorMap(List<Oshi> list) {
  final dotted = list.where((o) => o.dot).take(Oshi.maxDots).toList();
  return {
    for (var i = 0; i < dotted.length; i++)
      dotted[i].handle.toLowerCase(): oshiDotColors[i],
  };
}

/// 推し（X で投稿を見たい人）を登録する画面。
class OshiPage extends StatefulWidget {
  const OshiPage({super.key, required this.uid});

  final String uid;

  @override
  State<OshiPage> createState() => _OshiPageState();
}

class _OshiPageState extends State<OshiPage> {
  String get uid => widget.uid;

  /// 有料版か（null は確認中）。
  bool? _premium;

  HttpsCallable _callable(String name) =>
      FirebaseFunctions.instanceFor(region: 'asia-northeast1').httpsCallable(
        name,
        options: HttpsCallableOptions(timeout: const Duration(seconds: 120)),
      );

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

  void _loadPlan() {
    _callable('aiQuota')
        .call<Map<String, dynamic>>()
        .then((r) {
          if (mounted) setState(() => _premium = r.data['plan'] == 'premium');
        })
        .catchError((_) {
          if (mounted) setState(() => _premium = false);
        });
  }

  Future<void> _toggleDot(List<Oshi> list, int index) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final turnOn = !list[index].dot;
    if (turnOn) {
      if (_premium != true) {
        final about = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(l10n.oshiDotTitle),
            content: Text(l10n.oshiDotPremiumOnly),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(l10n.close),
              ),
              if (premiumEntryVisible)
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(l10n.premiumAbout),
                ),
            ],
          ),
        );
        if (about == true && mounted) {
          await PremiumPage.open(context);
          // 有料版になって戻ってきたかもしれないので、読み直す
          _loadPlan();
        }
        return;
      }
      if (list.where((o) => o.dot).length >= Oshi.maxDots) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.oshiDotLimit(Oshi.maxDots))),
        );
        return;
      }
    }
    final next = [...list];
    next[index] = list[index].copyWith(dot: turnOn);
    await Repository.instance.setOshi(uid, next);
    if (!turnOn) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.oshiDotChecking)));
    try {
      await _callable('oshiDotsRefresh')
          .call<Map<String, dynamic>>({'handle': next[index].handle});
    } on FirebaseFunctionsException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e.message ?? l10n.oshiDotLater)),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.oshiDotLater)));
    }
  }

  Future<void> _edit(
    BuildContext context,
    List<Oshi> list, [
    int? index,
  ]) async {
    final result = await showDialog<Oshi>(
      context: context,
      builder: (_) => _OshiDialog(initial: index == null ? null : list[index]),
    );
    if (result == null) return;
    final next = [...list];
    if (index == null) {
      next.add(result);
    } else {
      next[index] = result.copyWith(dot: list[index].dot);
    }
    await Repository.instance.setOshi(uid, next);
  }

  Future<void> _remove(List<Oshi> list, int index) =>
      Repository.instance.setOshi(uid, [...list]..removeAt(index));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return StreamBuilder<List<Oshi>>(
      stream: Repository.instance.watchOshi(uid),
      builder: (context, snap) {
        final list = snap.data ?? const <Oshi>[];
        return Scaffold(
          appBar: AppBar(title: Text(context.l10n.oshiTitle)),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _edit(context, list),
            icon: const Icon(Icons.add),
            label: Text(context.l10n.oshiAdd),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(context.l10n.oshiIntro),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Text(
                      _premium == false
                          ? '${l10n.oshiDotHelp(Oshi.maxDots)}\n${l10n.oshiDotPremiumOnly}'
                          : l10n.oshiDotHelp(Oshi.maxDots),
                    ),
                  ),
                  if (snap.hasData && list.isEmpty)
                    ListTile(title: Text(context.l10n.oshiEmpty)),
                  for (var i = 0; i < list.length; i++)
                    ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        child: Text('𝕏'),
                      ),
                      title: Text(
                        list[i].name.isEmpty
                            ? '@${list[i].handle}'
                            : list[i].name,
                      ),
                      subtitle: list[i].name.isEmpty
                          ? null
                          : Text('@${list[i].handle}'),
                      onTap: () => _edit(context, list, i),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.oshiDotTitle,
                            icon: list[i].dot
                                ? Icon(
                                    Icons.star,
                                    color: oshiDotColorMap(
                                      list,
                                    )[list[i].handle.toLowerCase()],
                                  )
                                : const Icon(Icons.star_border),
                            onPressed: () => _toggleDot(list, i),
                          ),
                          IconButton(
                            tooltip: context.l10n.delete,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _remove(list, i),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OshiDialog extends StatefulWidget {
  const _OshiDialog({this.initial});
  final Oshi? initial;

  @override
  State<_OshiDialog> createState() => _OshiDialogState();
}

class _OshiDialogState extends State<_OshiDialog> {
  late final _handle = TextEditingController(
    text: widget.initial?.handle ?? '',
  );
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  String? _error;

  @override
  void dispose() {
    _handle.dispose();
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final handle = Oshi.parseHandle(_handle.text);
    if (handle == null) {
      setState(() => _error = context.l10n.oshiHandleInvalid);
      return;
    }
    Navigator.pop(context, Oshi(handle: handle, name: _name.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initial == null ? context.l10n.oshiAdd : context.l10n.oshiEdit,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _handle,
            autofocus: true,
            decoration: InputDecoration(
              labelText: context.l10n.oshiHandle,
              hintText: context.l10n.oshiHandleHint,
              helperText: context.l10n.oshiHandleHelp,
              helperMaxLines: 4,
              errorText: _error,
              errorMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            maxLength: 20,
            decoration: InputDecoration(
              labelText: context.l10n.oshiDisplayName,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(context.l10n.save)),
      ],
    );
  }
}
