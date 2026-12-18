import 'package:flutter/material.dart';

import '../core/swipe_actions.dart';
import '../core/vault_service.dart';
import 'file_actions.dart';

/// Share needs a platform share sheet, so it is only offered where one exists.
List<SwipeAction> get offeredSwipeActions =>
    SwipeAction.values.where((action) => action != SwipeAction.share || canShareFiles).toList();

extension SwipeActionUi on SwipeAction {
  IconData get icon => switch (this) {
    SwipeAction.none => Icons.block,
    SwipeAction.delete => Icons.delete_outline,
    SwipeAction.rename => Icons.drive_file_rename_outline,
    SwipeAction.move => Icons.drive_file_move_outline,
    SwipeAction.share => Icons.share_outlined,
    SwipeAction.saveCopy => Icons.download_outlined,
    SwipeAction.preview => Icons.visibility_outlined,
  };

  EntryAction? get entryAction => switch (this) {
    SwipeAction.none => null,
    SwipeAction.delete => EntryAction.delete,
    SwipeAction.rename => EntryAction.rename,
    SwipeAction.move => EntryAction.move,
    SwipeAction.share => EntryAction.share,
    SwipeAction.saveCopy => EntryAction.saveCopy,
    SwipeAction.preview => EntryAction.preview,
  };

  /// The same rules as the row menu, which hides these actions for such entries.
  bool appliesTo(VaultEntry entry) => switch (this) {
    SwipeAction.none => false,
    SwipeAction.share => !entry.isDir && canShareFiles,
    SwipeAction.preview => !entry.isDir && canPreview(entry),
    _ => !(filesOnly && entry.isDir),
  };
}

/// What a swipe uncovers; [fromLeft] when the row slides right, uncovering its left edge.
class SwipeActionBackground extends StatelessWidget {
  const SwipeActionBackground({super.key, required this.action, required this.fromLeft});

  final SwipeAction action;
  final bool fromLeft;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final destructive = action == SwipeAction.delete;
    final background = destructive ? scheme.errorContainer : scheme.secondaryContainer;
    final foreground = destructive ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    final label = Text(
      action.label,
      style: TextStyle(color: foreground, fontWeight: FontWeight.w600),
    );
    final icon = Icon(action.icon, color: foreground);
    return Container(
      color: background,
      alignment: fromLeft ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: fromLeft ? [icon, const SizedBox(width: 8), label] : [label, const SizedBox(width: 8), icon],
      ),
    );
  }
}
