import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_store.dart';
import '../core/swipe_actions.dart';
import 'providers.dart';

const swipeLeftActionKey = 'swipe-left-action';
const swipeRightActionKey = 'swipe-right-action';
const legacySwipeDeleteDirectionKey = 'swipe-delete-direction';

class SwipeActionsSetting extends AsyncNotifier<SwipeActions> {
  late AppStore _store;

  @override
  Future<SwipeActions> build() async {
    final environment = await ref.watch(environmentProvider.future);
    _store = environment.store;
    return migrateSwipeActions(_store, defaultTargetPlatform);
  }

  Future<void> choose({SwipeAction? left, SwipeAction? right}) async {
    final updated = (await future).copyWith(left: left, right: right);
    state = AsyncData(updated);
    await _save(_store, updated);
  }
}

/// Reads both sides, folding in the earlier swipe-to-delete direction once and dropping its key.
Future<SwipeActions> migrateSwipeActions(AppStore store, TargetPlatform platform) async {
  final legacy = await store.read(legacySwipeDeleteDirectionKey);
  final actions = SwipeActions.resolve(
    savedLeft: await store.read(swipeLeftActionKey),
    savedRight: await store.read(swipeRightActionKey),
    legacyDeleteDirection: legacy,
    platform: platform,
  );
  if (legacy != null) {
    await _save(store, actions);
    await store.delete(legacySwipeDeleteDirectionKey);
  }
  return actions;
}

Future<void> _save(AppStore store, SwipeActions actions) async {
  await store.write(swipeLeftActionKey, actions.left.name);
  await store.write(swipeRightActionKey, actions.right.name);
}

final swipeActionsProvider = AsyncNotifierProvider<SwipeActionsSetting, SwipeActions>(SwipeActionsSetting.new);
