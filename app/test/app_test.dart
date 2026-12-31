import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:same_sheet/main.dart';
import 'package:same_sheet/notice_pdf.dart';
import 'package:same_sheet/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Set SHOTS to a folder to get pictures of the screens and sample PDFs.
final shots = Platform.environment['SHOTS'];

Future<void> loadFonts() async {
  final anek = FontLoader('Anek');
  for (final w in [400, 600, 800]) {
    anek.addFont(rootBundle.load('assets/fonts/AnekBangla-$w.ttf'));
  }
  await anek.load();
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<Store> open(WidgetTester tester, {Size size = const Size(390, 844), double textScale = 1}) async {
  await tester.runAsync(loadFonts);
  SharedPreferences.setMockInitialValues({});
  final store = Store(await SharedPreferences.getInstance());
  tester.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(RepaintBoundary(key: const Key('app'), child: SameSheetApp(store)));
  await settle(tester);
  return store;
}

// the bus never stops, so pumpAndSettle would wait for ever
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> shot(WidgetTester tester, String name) async {
  if (shots == null) return;
  await tester.runAsync(() async {
    final box = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('app')));
    final image = await box.toImage(pixelRatio: 1.5);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> tapText(WidgetTester tester, String text) async {
  final f = find.text(text).hitTestable();
  if (f.evaluate().isEmpty) await tester.ensureVisible(find.text(text).first);
  await tester.pump();
  await tester.tap(find.text(text).hitTestable().first);
  await settle(tester);
}

void main() {
  testWidgets('a whole trip from empty sheet to copied result', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    final store = await open(tester);
    await shot(tester, 'home');

    await tapText(tester, 'নতুন ট্যুর');
    expect(store.members, isEmpty);
    await tapText(tester, 'হিসাব করুন');
    expect(find.text('অন্তত দুজনের নাম লাগবে'), findsOneWidget);

    final fields = find.byType(TextField);
    for (final name in ['Ana', 'Bob', 'Cat', 'Dan']) {
      await tester.enterText(fields.at(0), name);
      await tapText(tester, 'যোগ করুন');
    }
    await tester.enterText(fields.at(0), 'ana');
    await tapText(tester, 'যোগ করুন');
    expect(store.members.length, 4, reason: 'same name twice');
    await tester.enterText(fields.at(0), '');

    for (final (i, amount) in ['২০', '10', '5', '100'].indexed) {
      await tester.ensureVisible(find.text(store.members[i].name).at(1));
      await tester.pump();
      await tester.tap(find.text(store.members[i].name).at(1));
      await settle(tester);
      await tester.enterText(fields.at(1), amount);
      await tapText(tester, 'খরচ যোগ করুন');
    }
    expect([for (final e in store.expenses) e.amount], [2000, 1000, 500, 10000]);

    await tapText(tester, 'হিসাব করুন');
    expect(find.text('−৳৬৬.২৫ পাবে'), findsOneWidget);
    expect(find.text('+৳২৮.৭৫ দেবে'), findsOneWidget);
    await tapText(tester, 'টেক্সট কপি করুন');
    expect(copied, contains('Cat → Dan: ৳২৮.৭৫'));

    await tapText(tester, 'খরচের তালিকা');
    expect(find.text('হিসাব করুন'), findsOneWidget);
  });

  testWidgets('delete, undo and edit an expense', (tester) async {
    final store = await open(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await settle(tester);
    await shot(tester, 'list');
    await tester.tap(find.byTooltip('মুছুন').hitTestable().first);
    await settle(tester);
    expect(store.expenses.length, 4);
    await tester.tap(find.text('ফিরিয়ে আনুন'));
    await settle(tester);
    expect(store.expenses.length, 5);

    await tester.tap(find.text('চান্দের গাড়ি'));
    await settle(tester);
    expect(find.text('খরচটা ঠিক করুন'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '3000');
    await tapText(tester, 'সেভ করুন');
    expect(store.expenses[2].amount, 300000);
    expect(store.expenses[2].by, 'd');
  });

  testWidgets('result page buttons make a PDF', (tester) async {
    MethodCall? saved;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('same_sheet/files'), (call) async {
      saved = call;
      return 'content://x';
    });
    await open(tester);
    await tapText(tester, 'হিসাব করুন');
    await shot(tester, 'result');
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
    await settle(tester);
    await shot(tester, 'result-end');
    await tester.tap(find.text('PDF ডাউনলোড'));
    for (var i = 0; i < 100 && saved == null; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }
    await settle(tester);
    final args = saved!.arguments as Map;
    expect(args['name'], 'সাজেক ট্যুর.pdf');
    expect(latin1.decode((args['bytes'] as Uint8List).sublist(0, 5)), '%PDF-');
    expect(find.text('PDF ফোনের Download ফোল্ডারে আছে'), findsOneWidget);
    if (shots != null) File('$shots/small.pdf').writeAsBytesSync(args['bytes'] as Uint8List);
  });

  testWidgets('small phone, big text, long names and big sums do not overflow', (tester) async {
    final store = await open(tester, size: const Size(320, 640), textScale: 2);
    for (var i = 0; i < 9; i++) {
      store.addMember('Mohammad Abdur Rahman $i');
    }
    for (var i = 0; i < 30; i++) {
      store.putExpense(by: store.members[i % 13].id, amount: 123456735 + i * 3777, note: 'কক্সবাজার সমুদ্র সৈকতে ঘোড়ায় চড়া');
    }
    store.rename('কক্সবাজার ও সেন্ট মার্টিন ট্যুর ২০২৭');
    await settle(tester);
    await shot(tester, 'tiny-home');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1500));
    await settle(tester);
    await tapText(tester, 'হিসাব করুন');
    await shot(tester, 'tiny-result');
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -1700));
    await settle(tester);
    await shot(tester, 'tiny-transfers');
    final pdf = await tester.runAsync(() => noticePdf(store.trip, DateTime(2026, 12, 31), store.result, store.expenses));
    if (shots != null) File('$shots/big.pdf').writeAsBytesSync(pdf!);
  });

  testWidgets('landscape', (tester) async {
    await open(tester, size: const Size(844, 390));
    await shot(tester, 'landscape');
  });

  test('every xref offset in the PDF points at its object', () {
    final page = (width: 1, height: 1, data: Uint8List.fromList([0, 200, 255]));
    final raw = latin1.decode(buildPdf([page, page]));
    final start = int.parse(RegExp(r'startxref\n(\d+)').firstMatch(raw)![1]!);
    expect(raw.startsWith('xref', start), isTrue);
    final offsets = [for (final m in RegExp(r'^(\d{10}) 00000 n ', multiLine: true).allMatches(raw)) int.parse(m[1]!)];
    expect(offsets.length, 8);
    for (final (i, o) in offsets.indexed) {
      expect(raw.startsWith('${i + 1} 0 obj', o), isTrue);
    }
  });
}
