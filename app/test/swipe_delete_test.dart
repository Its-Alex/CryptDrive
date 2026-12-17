import 'package:cryptdrive/src/core/swipe_delete.dart';
import 'package:cryptdrive/src/state/preferences.dart';
import 'package:cryptdrive/src/ui/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemorySwipeDeleteSetting extends SwipeDeleteSetting {
  @override
  Future<SwipeDeleteDirection> build() async => SwipeDeleteDirection.defaultFor(TargetPlatform.android);

  @override
  Future<void> choose(SwipeDeleteDirection direction) async => state = AsyncData(direction);
}

void main() {
  test('Android swipes right, away from the back gesture; other platforms keep swiping left', () {
    expect(SwipeDeleteDirection.defaultFor(TargetPlatform.android), SwipeDeleteDirection.right);
    for (final platform in [TargetPlatform.iOS, TargetPlatform.linux, TargetPlatform.macOS, TargetPlatform.windows]) {
      expect(SwipeDeleteDirection.defaultFor(platform), SwipeDeleteDirection.left, reason: '$platform');
    }
  });

  test('a swipe to the right dismisses start to end', () {
    expect(SwipeDeleteDirection.right.dismiss, DismissDirection.startToEnd);
    expect(SwipeDeleteDirection.left.dismiss, DismissDirection.endToStart);
  });

  test('a missing or unknown saved value falls back to the platform default', () {
    const fallback = SwipeDeleteDirection.right;
    expect(SwipeDeleteDirection.parse('left', fallback: fallback), SwipeDeleteDirection.left);
    expect(SwipeDeleteDirection.parse(null, fallback: fallback), fallback);
    expect(SwipeDeleteDirection.parse('up', fallback: fallback), fallback);
  });

  testWidgets('the settings tile shows the current direction and switches it', (tester) async {
    final container = ProviderContainer(
      overrides: [swipeDeleteDirectionProvider.overrideWith(_InMemorySwipeDeleteSetting.new)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: SwipeDeleteDirectionTile())),
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(swipeDeleteDirectionProvider).value, SwipeDeleteDirection.right);

    await tester.tap(find.byKey(const Key('swipeDeleteLeft')));
    await tester.pumpAndSettle();
    expect(container.read(swipeDeleteDirectionProvider).value, SwipeDeleteDirection.left);
  });
}
