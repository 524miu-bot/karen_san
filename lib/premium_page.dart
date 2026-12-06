import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n.dart';

/// 有料版の入り口を出すか。Apple の鍵の登録と購入の確認が終わったら true にする。
const premiumEntryVisible = false;

/// App Store Connect で登録する商品 ID（自動更新サブスク・月 400 円）。
const premiumProductId = 'karensan_premium_monthly';

/// Apple の標準の利用規約（EULA）。
const premiumTermsUrl =
    'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

/// カレンさんのプライバシーポリシー。
const premiumPrivacyUrl = 'https://524miu-bot.github.io/karen-san-privacy/';

const _manageUrl = 'https://apps.apple.com/account/subscriptions';

/// 有料版の状態（サーバーが Apple に確かめた結果）。
class PremiumStatus {
  const PremiumStatus({required this.plan, this.until, this.tester = false});

  factory PremiumStatus.fromMap(Map<String, dynamic> m) => PremiumStatus(
    plan: '${m['plan'] ?? 'free'}',
    until: m['until'] is num
        ? DateTime.fromMillisecondsSinceEpoch((m['until'] as num).toInt())
        : null,
    tester: m['tester'] == true,
  );

  final String plan;
  final DateTime? until;
  final bool tester;

  bool get isPremium => plan == 'premium';
}

/// iPhone のアプリで、App Store から買えるか。
bool get canBuyInApp => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

HttpsCallable _callable(String name) =>
    FirebaseFunctions.instanceFor(region: 'asia-northeast1').httpsCallable(
      name,
      options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
    );

/// 有料版の説明・購入・復元の画面。
class PremiumPage extends StatefulWidget {
  const PremiumPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const PremiumPage()));

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  PremiumStatus? _status;
  ProductDetails? _product;
  bool _storeReady = false;
  bool _busy = false;
  bool _restoring = false;
  bool _restoredSomething = false;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  @override
  void initState() {
    super.initState();
    _loadStatus();
    if (canBuyInApp) {
      _sub = InAppPurchase.instance.purchaseStream.listen(
        _onPurchases,
        onError: (_) => _setBusy(false),
      );
      _loadProduct();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _setBusy(bool v) {
    if (mounted) setState(() => _busy = v);
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _loadStatus() async {
    try {
      final r = await _callable('premiumStatus').call<Map<String, dynamic>>();
      if (mounted) setState(() => _status = PremiumStatus.fromMap(r.data));
    } catch (_) {
      if (mounted) setState(() => _status = const PremiumStatus(plan: 'free'));
    }
  }

  Future<void> _loadProduct() async {
    final iap = InAppPurchase.instance;
    if (!await iap.isAvailable()) return;
    final r = await iap.queryProductDetails({premiumProductId});
    if (!mounted) return;
    setState(() {
      _storeReady = true;
      _product = r.productDetails.isEmpty ? null : r.productDetails.first;
    });
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    final l10n = context.l10n;
    for (final p in list) {
      switch (p.status) {
        case PurchaseStatus.pending:
          _setBusy(true);
        case PurchaseStatus.canceled:
          _setBusy(false);
        case PurchaseStatus.error:
          _setBusy(false);
          _snack(l10n.premiumFailed);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (p.productID == premiumProductId && p.purchaseID != null) {
            if (p.status == PurchaseStatus.restored) _restoredSomething = true;
            await _verify(
              p.purchaseID!,
              thanks: p.status == PurchaseStatus.purchased,
            );
          }
      }
      if (p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
    }
  }

  /// サーバーで Apple に確かめて、有料版にする。
  Future<void> _verify(String transactionId, {required bool thanks}) async {
    final l10n = context.l10n;
    _setBusy(true);
    try {
      final r = await _callable('verifyPurchase')
          .call<Map<String, dynamic>>({'transactionId': transactionId});
      if (!mounted) return;
      setState(() => _status = PremiumStatus.fromMap(r.data));
      if (thanks || _restoring) _snack(l10n.premiumThanks);
    } on FirebaseFunctionsException catch (e) {
      _snack(e.message ?? l10n.premiumFailed);
    } catch (_) {
      _snack(l10n.premiumFailed);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _buy() async {
    final product = _product;
    final failed = context.l10n.premiumFailed;
    if (product == null) return;
    _setBusy(true);
    try {
      await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
    } catch (_) {
      _setBusy(false);
      _snack(failed);
    }
  }

  Future<void> _restore() async {
    final l10n = context.l10n;
    setState(() {
      _restoring = true;
      _restoredSomething = false;
    });
    try {
      await InAppPurchase.instance.restorePurchases();
      // 復元された購入は purchaseStream に届く。少し待っても無ければ「見つからない」
      await Future<void>.delayed(const Duration(seconds: 4));
      if (!_restoredSomething) _snack(l10n.premiumRestoreNone);
    } catch (_) {
      _snack(l10n.premiumNotReady);
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final s = _status;
    final locale = Localizations.localeOf(context).toString();
    String statusText;
    if (s == null) {
      statusText = '';
    } else if (s.isPremium && s.tester) {
      statusText = l10n.premiumTester;
    } else if (s.isPremium && s.until != null) {
      statusText = l10n.premiumIsActive(
        DateFormat.yMMMd(locale).format(s.until!),
      );
    } else {
      statusText = l10n.premiumFree;
    }
    final product = _product;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.premiumTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (s == null)
                const LinearProgressIndicator()
              else
                Card(
                  color: s.isPremium
                      ? theme.colorScheme.primaryContainer
                      : null,
                  child: ListTile(
                    leading: Icon(
                      s.isPremium ? Icons.workspace_premium : Icons.person,
                    ),
                    title: Text(statusText),
                  ),
                ),
              const SizedBox(height: 16),
              Text(l10n.premiumWhat, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(l10n.premiumFeatures),
              const SizedBox(height: 24),
              if (!canBuyInApp)
                Text(l10n.premiumIosOnly)
              else ...[
                if (!(s?.isPremium ?? false))
                  FilledButton(
                    onPressed: _busy || product == null ? null : _buy,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              product == null
                                  ? (_storeReady
                                        ? l10n.premiumNotReady
                                        : l10n.premiumLoading)
                                  : l10n.premiumBuy(product.price),
                            ),
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _busy || _restoring ? null : _restore,
                  child: Text(l10n.premiumRestore),
                ),
                if (s?.isPremium ?? false)
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(_manageUrl)),
                    child: Text(l10n.premiumManage),
                  ),
                const SizedBox(height: 16),
                Text(l10n.premiumTerms, style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(premiumTermsUrl)),
                    child: Text(l10n.premiumTermsLink),
                  ),
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(premiumPrivacyUrl)),
                    child: Text(l10n.premiumPrivacyLink),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
