import 'package:flutter_test/flutter_test.dart';
import 'package:karen_san/premium_page.dart';

void main() {
  test('有料版の状態をサーバーの答えから読む', () {
    final s = PremiumStatus.fromMap({
      'plan': 'premium',
      'until': 1795000000000,
    });
    expect(s.isPremium, isTrue);
    expect(s.until, DateTime.fromMillisecondsSinceEpoch(1795000000000));
    expect(s.tester, isFalse);
    final f = PremiumStatus.fromMap({});
    expect(f.isPremium, isFalse);
    expect(f.until, isNull);
    expect(
      PremiumStatus.fromMap({'plan': 'premium', 'tester': true}).tester,
      isTrue,
    );
  });
}
