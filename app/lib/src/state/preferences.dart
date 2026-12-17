import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_store.dart';
import '../core/swipe_delete.dart';
import 'providers.dart';

const swipeDeleteDirectionKey = 'swipe-delete-direction';

class SwipeDeleteSetting extends AsyncNotifier<SwipeDeleteDirection> {
  late AppStore _store;

  @override
  Future<SwipeDeleteDirection> build() async {
    final environment = await ref.watch(environmentProvider.future);
    _store = environment.store;
    return SwipeDeleteDirection.parse(
      await _store.read(swipeDeleteDirectionKey),
      fallback: SwipeDeleteDirection.defaultFor(defaultTargetPlatform),
    );
  }

  Future<void> choose(SwipeDeleteDirection direction) async {
    state = AsyncData(direction);
    await _store.write(swipeDeleteDirectionKey, direction.name);
  }
}

final swipeDeleteDirectionProvider = AsyncNotifierProvider<SwipeDeleteSetting, SwipeDeleteDirection>(
  SwipeDeleteSetting.new,
);
