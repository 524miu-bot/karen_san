import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karen_san/pinch_detector.dart';

void main() {
  test('指の間が広がれば「広げた」、縮まれば「つまんだ」', () {
    expect(pinchOf(100, 150), Pinch.open);
    expect(pinchOf(100, 70), Pinch.close);
    expect(pinchOf(100, 110), isNull);
    expect(pinchOf(0, 50), isNull);
  });

  Future<List<Pinch>> pinch(WidgetTester tester, double from, double to) async {
    final got = <Pinch>[];
    var swiped = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PinchDetector(
          onPinch: got.add,
          child: PageView(
            onPageChanged: (_) => swiped++,
            children: const [
              ColoredBox(color: Colors.white),
              SizedBox(),
            ],
          ),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(PageView));
    final a = await tester.startGesture(center - Offset(from / 2, 0));
    final b = await tester.startGesture(center + Offset(from / 2, 0));
    for (var i = 1; i <= 5; i++) {
      final d = from + (to - from) * i / 5;
      await a.moveTo(center - Offset(d / 2, 0));
      await b.moveTo(center + Offset(d / 2, 0));
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    return got;
  }

  testWidgets('ピンチアウトは 1 回だけ知らせる', (tester) async {
    expect(await pinch(tester, 60, 200), [Pinch.open]);
  });

  testWidgets('ピンチインも分かる', (tester) async {
    expect(await pinch(tester, 200, 60), [Pinch.close]);
  });

  testWidgets('指の間の比と真ん中の位置を知らせ、離すと終わりを知らせる', (tester) async {
    final ratios = <double>[];
    Offset? focal;
    var ended = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PinchDetector(
          onPinch: (_) {},
          onZoom: (r, f) {
            ratios.add(r);
            focal = f;
          },
          onZoomEnd: () => ended++,
          child: const ColoredBox(color: Colors.white),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(ColoredBox).last);
    final a = await tester.startGesture(center - const Offset(50, 0));
    final b = await tester.startGesture(center + const Offset(50, 0));
    await a.moveTo(center - const Offset(60, 0));
    await b.moveTo(center + const Offset(60, 0));
    expect(ratios.last, closeTo(1.2, 0.01));
    expect(focal!.dx, closeTo(0.5, 0.01));
    expect(focal!.dy, closeTo(0.5, 0.01));
    expect(ended, 0);
    await a.up();
    await b.up();
    expect(ended, 1);
  });

  testWidgets('1 本指のスワイプは中のページめくりにそのまま届く', (tester) async {
    final got = <Pinch>[];
    var page = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PinchDetector(
          onPinch: got.add,
          child: PageView(
            onPageChanged: (i) => page = i,
            children: const [
              ColoredBox(color: Colors.white),
              SizedBox(),
            ],
          ),
        ),
      ),
    );
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(page, 1);
    expect(got, isEmpty);
  });
}
