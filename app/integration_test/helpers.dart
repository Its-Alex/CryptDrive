import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fills a field without focusing it. `tester.enterText` focuses the field, which opens the
/// device's real keyboard in an integration test (and a browser's real input on the web): one that
/// connects late sends back its own editing state and wipes what was entered.
Future<void> setText(WidgetTester tester, Finder field, String text) async {
  tester.widget<TextField>(field).controller!.text = text;
  await tester.pump();
}

/// Closes the on-screen keyboard first: on phones it shrinks the viewport over the target.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

Future<void> chooseMenuAction(WidgetTester tester, String entryPath, String action) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('menu:$entryPath')));
  await pumpUntilFound(tester, find.text(action));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(action).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(action).last);
  await tester.pumpAndSettle();
}

/// What the screen shows when a wait times out, since CI keeps only the test's own log.
String _screenText() {
  final texts = find.byType(Text).evaluate().map((element) => (element.widget as Text).data).nonNulls;
  final busy =
      find.byType(CircularProgressIndicator).evaluate().length + find.byType(LinearProgressIndicator).evaluate().length;
  return 'On screen: ${texts.join(' | ')}\nProgress indicators: $busy';
}

Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out waiting for $finder\n${_screenText()}');
}

/// For a row tapped right after navigating back: the folder switcher keeps the
/// outgoing list for its 220 ms fade, so the same row can exist twice until then.
Future<void> pumpUntilSingle(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().length == 1) return;
  }
  throw TestFailure('Timed out waiting for exactly one $finder\n${_screenText()}');
}

Future<void> pumpUntilGone(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 30)}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isEmpty) return;
  }
  throw TestFailure('Timed out waiting for $finder to disappear\n${_screenText()}');
}

/// Waits out the double-click window first: a click right after opening a folder
/// is taken as the second click of a double click and ignored.
Future<void> openEntry(WidgetTester tester, Finder finder) async {
  final clickable = DateTime.now().add(kDoubleTapTimeout);
  while (DateTime.now().isBefore(clickable)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.tap(finder);
  await tester.pump();
}

/// A click on a row's icon toggles it, so the selection is cleared first.
Future<void> selectOnly(WidgetTester tester, String path) async {
  final clear = find.byKey(const Key('clearSelection'));
  if (clear.evaluate().isNotEmpty) {
    await tester.tap(clear);
    await pumpUntilGone(tester, find.byKey(const Key('selectionCount')));
  }
  await tester.tap(find.byKey(Key('select:$path')));
  await settleCheck(tester);
}

/// Ctrl-click, which toggles a row without dropping the rest of the selection.
Future<void> controlClick(WidgetTester tester, Finder finder) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft, physicalKey: PhysicalKeyboardKey.controlLeft);
  await tester.tap(finder);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft, physicalKey: PhysicalKeyboardKey.controlLeft);
  await tester.pump();
}

/// Lets the row icon cross-fade finish, so only the current check mark is in the tree.
Future<void> settleCheck(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pump();
}

/// Sends a key chord the way a desktop user would: modifier down, key, modifier up.
Future<void> pressWithControl(WidgetTester tester, LogicalKeyboardKey key, PhysicalKeyboardKey physical) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft, physicalKey: PhysicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key, physicalKey: physical);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft, physicalKey: PhysicalKeyboardKey.controlLeft);
  await tester.pump();
}

Future<void> pressWithControlShift(WidgetTester tester, LogicalKeyboardKey key, PhysicalKeyboardKey physical) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft, physicalKey: PhysicalKeyboardKey.controlLeft);
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft, physicalKey: PhysicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key, physicalKey: physical);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft, physicalKey: PhysicalKeyboardKey.shiftLeft);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft, physicalKey: PhysicalKeyboardKey.controlLeft);
  await tester.pump();
}

Future<void> pressWithControlAlt(WidgetTester tester, LogicalKeyboardKey key, PhysicalKeyboardKey physical) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft, physicalKey: PhysicalKeyboardKey.controlLeft);
  await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft, physicalKey: PhysicalKeyboardKey.altLeft);
  await tester.sendKeyEvent(key, physicalKey: physical);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft, physicalKey: PhysicalKeyboardKey.altLeft);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft, physicalKey: PhysicalKeyboardKey.controlLeft);
  await tester.pump();
}

Future<void> pressWithAlt(WidgetTester tester, LogicalKeyboardKey key, PhysicalKeyboardKey physical) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft, physicalKey: PhysicalKeyboardKey.altLeft);
  await tester.sendKeyEvent(key, physicalKey: physical);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft, physicalKey: PhysicalKeyboardKey.altLeft);
  await tester.pump();
}

Future<void> pressWithShift(WidgetTester tester, LogicalKeyboardKey key, PhysicalKeyboardKey physical) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft, physicalKey: PhysicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key, physicalKey: physical);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft, physicalKey: PhysicalKeyboardKey.shiftLeft);
  await tester.pump();
}

Future<void> pressKey(WidgetTester tester, LogicalKeyboardKey key, PhysicalKeyboardKey physical) async {
  await tester.sendKeyEvent(key, physicalKey: physical);
  await tester.pump();
}
