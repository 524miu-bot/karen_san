import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'account_deletion.dart';
import 'app_lock.dart';
import 'calendar_settings_page.dart';
import 'color_picker.dart';
import 'import_history_page.dart';
import 'l10n.dart';
import 'memories.dart';
import 'models.dart';
import 'repository.dart';
import 'oshi_page.dart';
import 'premium_page.dart';
import 'tutorial_page.dart';
import 'x_import_page.dart';

/// 名前と色を入力するダイアログ。キャンセルなら null。
Future<({String name, Color color})?> showNameColorDialog(
  BuildContext context, {
  required String title,
  String initialName = '',
  required Color initialColor,
  String? okLabel,
}) {
  return showDialog<({String name, Color color})>(
    context: context,
    builder: (context) => _NameColorDialog(
      title: title,
      initialName: initialName,
      initialColor: initialColor,
      okLabel: okLabel,
    ),
  );
}

class _NameColorDialog extends StatefulWidget {
  const _NameColorDialog({
    required this.title,
    required this.initialName,
    required this.initialColor,
    required this.okLabel,
  });

  final String title;
  final String initialName;
  final Color initialColor;
  final String? okLabel;

  @override
  State<_NameColorDialog> createState() => _NameColorDialogState();
}

class _NameColorDialogState extends State<_NameColorDialog> {
  late final _controller = TextEditingController(text: widget.initialName);
  late Color _color = widget.initialColor;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.l10n.nameRequired);
      return;
    }
    Navigator.pop(context, (name: name, color: _color));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            maxLength: 20,
            decoration: InputDecoration(
              labelText: context.l10n.name,
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          Text(context.l10n.color),
          const SizedBox(height: 8),
          ColorChoices(
            selected: _color,
            onSelected: (c) => setState(() => _color = c),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.okLabel ?? context.l10n.save),
        ),
      ],
    );
  }
}

/// 予定者を追加するダイアログを出し、追加した人の ID を返す（キャンセルなら null）。
Future<String?> addPersonFlow(BuildContext context, Family family) async {
  final nextColor =
      memberPalette[(family.memberIds.length + family.people.length) %
          memberPalette.length];
  final result = await showNameColorDialog(
    context,
    title: context.l10n.addPerson,
    initialColor: nextColor,
    okLabel: context.l10n.add,
  );
  if (result == null) return null;
  return Repository.instance.addPerson(
    family.id,
    result.name,
    color: result.color,
  );
}

/// メンバー・予定者・招待コードの設定画面。
class FamilySettingsPage extends StatelessWidget {
  const FamilySettingsPage({
    super.key,
    required this.familyId,
    required this.uid,
  });

  final String familyId;
  final String uid;

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.saveFailed('$e'))));
    }
  }

  Future<void> _editMe(BuildContext context, Family f) async {
    final result = await showNameColorDialog(
      context,
      title: context.l10n.yourNameAndColor,
      initialName: f.memberNames[uid] ?? '',
      initialColor: f.colorOf(uid),
    );
    if (result == null || !context.mounted) return;
    await _run(context, () async {
      await Repository.instance.setMyName(f.id, uid, result.name);
      await Repository.instance.setMyColor(f.id, uid, result.color);
    });
  }

  Future<void> _editPerson(BuildContext context, Family f, Person p) async {
    final result = await showNameColorDialog(
      context,
      title: context.l10n.editPerson,
      initialName: p.name,
      initialColor: f.colorOf(p.id),
    );
    if (result == null || !context.mounted) return;
    await _run(
      context,
      () => Repository.instance.updatePerson(
        f.id,
        p.id,
        name: result.name,
        color: result.color,
      ),
    );
  }

  Future<void> _removePerson(BuildContext context, Family f, Person p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deletePersonTitle(p.name)),
        content: Text(context.l10n.deletePersonBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, () => Repository.instance.removePerson(f.id, p.id));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Family>(
      stream: Repository.instance.watchFamily(familyId),
      builder: (context, snap) {
        final f = snap.data;
        return Scaffold(
          appBar: AppBar(title: Text(f?.name ?? context.l10n.members)),
          body: f == null
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      children: [
                        _header(context, context.l10n.loggedInMembers),
                        for (final id in f.memberIds)
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: f.colorOf(id),
                            ),
                            title: Text(ownerName(context, f, id)),
                            subtitle: id == uid ? Text(context.l10n.you) : null,
                            trailing: id == uid
                                ? const Icon(Icons.edit_outlined)
                                : null,
                            onTap: id == uid ? () => _editMe(context, f) : null,
                          ),
                        const Divider(),
                        _header(context, context.l10n.peopleSection),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Text(context.l10n.peopleHelp),
                        ),
                        for (final id in f.personIds)
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: f.colorOf(id),
                            ),
                            title: Text(f.people[id]!.name),
                            onTap: () => _editPerson(context, f, f.people[id]!),
                            trailing: IconButton(
                              tooltip: context.l10n.delete,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () =>
                                  _removePerson(context, f, f.people[id]!),
                            ),
                          ),
                        ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.add)),
                          title: Text(context.l10n.addPerson),
                          onTap: () => addPersonFlow(context, f),
                        ),
                        const Divider(),
                        _header(context, context.l10n.calendarSettingsTitle),
                        ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.calendar_view_month_outlined),
                          ),
                          title: Text(context.l10n.editCalendars),
                          subtitle: Text(context.l10n.categoriesHelp),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CalendarSettingsPage(
                                familyId: familyId,
                                uid: uid,
                              ),
                            ),
                          ),
                        ),
                        ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.history),
                          ),
                          title: Text(context.l10n.importHistoryTitle),
                          subtitle: Text(context.l10n.importHistorySubtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ImportHistoryPage(
                                place: Place(familyId: familyId, uid: uid),
                              ),
                            ),
                          ),
                        ),
                        if (Memories.instance.supported)
                          const _MemoriesSwitch(),
                        const Divider(),
                        _header(context, context.l10n.xDiarySection),
                        ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            child: Text('𝕏'),
                          ),
                          title: Text(context.l10n.xImportTitle),
                          subtitle: Text(context.l10n.xImportSubtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => XImportPage(uid: uid),
                            ),
                          ),
                        ),
                        ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.favorite_outline),
                          ),
                          title: Text(context.l10n.oshiRegister),
                          subtitle: Text(context.l10n.oshiRegisterSubtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OshiPage(uid: uid),
                            ),
                          ),
                        ),
                        if (premiumEntryVisible)
                          ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.workspace_premium_outlined),
                            ),
                            title: Text(context.l10n.premiumTitle),
                            subtitle: Text(context.l10n.premiumSubtitle),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => PremiumPage.open(context),
                          ),
                        const Divider(),
                        _header(context, context.l10n.inviteCode),
                        ListTile(
                          title: SelectableText(
                            f.inviteCode,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          subtitle: Text(context.l10n.inviteHelp),
                          trailing: IconButton(
                            tooltip: context.l10n.copy,
                            icon: const Icon(Icons.copy),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: f.inviteCode),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(context.l10n.inviteCopied),
                                ),
                              );
                            },
                          ),
                        ),
                        const Divider(),
                        ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.school_outlined),
                          ),
                          title: Text(context.l10n.tutorialOpen),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => TutorialPage.show(context),
                        ),
                        const Divider(),
                        _header(context, context.l10n.accountSection),
                        const AppLockSwitch(),
                        ListTile(
                          leading: const Icon(Icons.logout),
                          title: Text(context.l10n.logout),
                          onTap: () => FirebaseAuth.instance.signOut(),
                        ),
                        ListTile(
                          leading: Icon(
                            Icons.person_remove_outlined,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          title: Text(
                            context.l10n.deleteAccount,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          subtitle: Text(context.l10n.deleteAccountSubtitle),
                          onTap: () => confirmAndDeleteAccount(context),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _header(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// 思い出カレンダーのオン・オフ（iPhone だけ）。
class _MemoriesSwitch extends StatelessWidget {
  const _MemoriesSwitch();

  @override
  Widget build(BuildContext context) {
    final m = Memories.instance;
    return ListenableBuilder(
      listenable: m,
      builder: (context, _) => SwitchListTile(
        secondary: const CircleAvatar(
          child: Icon(Icons.photo_library_outlined),
        ),
        title: Text(context.l10n.memoriesTitle),
        subtitle: Text(context.l10n.memoriesSubtitle),
        value: m.enabled,
        onChanged: (on) async {
          final messenger = ScaffoldMessenger.of(context);
          final l10n = context.l10n;
          if (await m.setEnabled(on)) return;
          messenger.showSnackBar(
            SnackBar(
              content: Text(l10n.memoriesDenied),
              action: SnackBarAction(
                label: l10n.memoriesOpenSettings,
                onPressed: m.openSettings,
              ),
            ),
          );
        },
      ),
    );
  }
}
