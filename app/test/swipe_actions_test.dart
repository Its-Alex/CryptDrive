import 'package:cryptdrive/src/core/app_store.dart';
import 'package:cryptdrive/src/core/swipe_actions.dart';
import 'package:cryptdrive/src/core/vault_service.dart';
import 'package:cryptdrive/src/state/preferences.dart';
import 'package:cryptdrive/src/ui/file_actions.dart';
import 'package:cryptdrive/src/ui/settings_screen.dart';
import 'package:cryptdrive/src/ui/swipe_action_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _deleteLeft = SwipeActions(left: SwipeAction.delete, right: SwipeAction.none);
const _deleteRight = SwipeActions(left: SwipeAction.none, right: SwipeAction.delete);

VaultEntry _entry({bool isDir = false, String? mimeType}) =>
    VaultEntry(path: 'a', name: 'a', isDir: isDir, size: 1, modTime: null, mimeType: mimeType);

class _InMemorySwipeActionsSetting extends SwipeActionsSetting {
  @override
  Future<SwipeActions> build() async => _deleteRight;

  @override
  Future<void> choose({SwipeAction? left, SwipeAction? right}) async =>
      state = AsyncData((await future).copyWith(left: left, right: right));
}

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android deletes with a right swipe, away from the back gesture; elsewhere a left swipe deletes', () {
    expect(SwipeActions.defaultFor(TargetPlatform.android), _deleteRight);
    for (final platform in [TargetPlatform.iOS, TargetPlatform.linux, TargetPlatform.macOS, TargetPlatform.windows]) {
      expect(SwipeActions.defaultFor(platform), _deleteLeft, reason: '$platform');
    }
  });

  test('each side keeps its saved action, falling back to the platform default', () {
    expect(
      SwipeActions.resolve(
        savedLeft: 'rename',
        savedRight: 'share',
        legacyDeleteDirection: null,
        platform: TargetPlatform.android,
      ),
      const SwipeActions(left: SwipeAction.rename, right: SwipeAction.share),
    );
    expect(
      SwipeActions.resolve(
        savedLeft: 'move',
        savedRight: 'bogus',
        legacyDeleteDirection: null,
        platform: TargetPlatform.android,
      ),
      const SwipeActions(left: SwipeAction.move, right: SwipeAction.delete),
    );
  });

  test('the old swipe-to-delete direction maps to delete on that side and nothing on the other', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
      SwipeActions legacy(String? direction) =>
          SwipeActions.resolve(savedLeft: null, savedRight: null, legacyDeleteDirection: direction, platform: platform);
      expect(legacy('left'), _deleteLeft, reason: '$platform');
      expect(legacy('right'), _deleteRight, reason: '$platform');
      expect(legacy('up'), SwipeActions.defaultFor(platform), reason: '$platform');
    }
  });

  test('migration saves both sides once and drops the old key', () async {
    final store = MemoryAppStore();
    await store.write(legacySwipeDeleteDirectionKey, 'left');

    expect(await migrateSwipeActions(store, TargetPlatform.android), _deleteLeft);
    expect(await store.read(legacySwipeDeleteDirectionKey), isNull);
    expect(await store.read(swipeLeftActionKey), 'delete');
    expect(await store.read(swipeRightActionKey), 'none');
    expect(await migrateSwipeActions(store, TargetPlatform.android), _deleteLeft);
  });

  test('without an old setting, nothing is written until the user picks an action', () async {
    final store = MemoryAppStore();
    expect(await migrateSwipeActions(store, TargetPlatform.android), _deleteRight);
    expect(await store.read(swipeLeftActionKey), isNull);
    expect(await store.read(swipeRightActionKey), isNull);
  });

  test('swipe actions run the row menu action of the same name', () {
    expect(SwipeAction.none.entryAction, isNull);
    for (final action in SwipeAction.values.where((action) => action != SwipeAction.none)) {
      expect(action.entryAction?.name, action.name, reason: '$action');
    }
  });

  test('a swipe only offers what the row menu offers for that entry', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final folder = _entry(isDir: true);
    final text = _entry(mimeType: 'text/plain');
    final archive = _entry(mimeType: 'application/zip');

    expect(SwipeAction.none.appliesTo(text), isFalse);
    for (final action in [SwipeAction.delete, SwipeAction.rename, SwipeAction.move]) {
      expect(action.appliesTo(folder), isTrue, reason: '$action');
    }
    for (final action in [SwipeAction.share, SwipeAction.saveCopy, SwipeAction.preview]) {
      expect(action.appliesTo(folder), isFalse, reason: '$action');
      expect(action.appliesTo(text), isTrue, reason: '$action');
    }
    expect(SwipeAction.preview.appliesTo(archive), canPreview(archive));
  });

  test('Share is offered only where the platform has a share sheet', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(offeredSwipeActions, contains(SwipeAction.share));
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(offeredSwipeActions, isNot(contains(SwipeAction.share)));
    expect(SwipeAction.share.appliesTo(_entry()), isFalse);
  });

  testWidgets('each Settings tile changes its own side only', (tester) async {
    final container = ProviderContainer(
      overrides: [swipeActionsProvider.overrideWith(_InMemorySwipeActionsSetting.new)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SwipeActionTile(side: SwipeSide.left),
                SwipeActionTile(side: SwipeSide.right),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('swipeLeftAction')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename').last);
    await tester.pumpAndSettle();
    expect(
      container.read(swipeActionsProvider).value,
      const SwipeActions(left: SwipeAction.rename, right: SwipeAction.delete),
    );

    await tester.tap(find.byKey(const Key('swipeRightAction')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('None').last);
    await tester.pumpAndSettle();
    expect(
      container.read(swipeActionsProvider).value,
      const SwipeActions(left: SwipeAction.rename, right: SwipeAction.none),
    );
  });

  testWidgets('the background shows the action the swipe uncovers', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SwipeActionBackground(action: SwipeAction.move, fromLeft: true)),
      ),
    );
    expect(find.text('Move'), findsOneWidget);
    expect(find.byIcon(Icons.drive_file_move_outline), findsOneWidget);
    expect(tester.widget<Container>(find.byType(Container).first).alignment, Alignment.centerLeft);
  });
}
