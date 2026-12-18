import 'package:flutter/foundation.dart';

enum SwipeAction {
  none('None'),
  delete('Delete'),
  rename('Rename'),
  move('Move'),
  share('Share'),
  saveCopy('Save decrypted copy'),
  preview('Preview');

  const SwipeAction(this.label);

  final String label;

  bool get filesOnly => this == share || this == saveCopy || this == preview;

  static SwipeAction? parse(String? saved) => values.asNameMap()[saved?.trim()];
}

@immutable
class SwipeActions {
  const SwipeActions({required this.left, required this.right});

  /// Android's back gesture is a swipe in from the screen edge, which a left swipe on a row runs into.
  factory SwipeActions.defaultFor(TargetPlatform platform) => platform == TargetPlatform.android
      ? const SwipeActions(left: SwipeAction.none, right: SwipeAction.delete)
      : const SwipeActions(left: SwipeAction.delete, right: SwipeAction.none);

  /// [legacyDeleteDirection] is the side the earlier "swipe to delete" setting picked
  /// (`left` or `right`); it applies only where no action was saved for a side.
  factory SwipeActions.resolve({
    required String? savedLeft,
    required String? savedRight,
    required String? legacyDeleteDirection,
    required TargetPlatform platform,
  }) {
    final fallback = switch (legacyDeleteDirection?.trim()) {
      'left' => const SwipeActions(left: SwipeAction.delete, right: SwipeAction.none),
      'right' => const SwipeActions(left: SwipeAction.none, right: SwipeAction.delete),
      _ => SwipeActions.defaultFor(platform),
    };
    return SwipeActions(
      left: SwipeAction.parse(savedLeft) ?? fallback.left,
      right: SwipeAction.parse(savedRight) ?? fallback.right,
    );
  }

  final SwipeAction left;
  final SwipeAction right;

  SwipeActions copyWith({SwipeAction? left, SwipeAction? right}) =>
      SwipeActions(left: left ?? this.left, right: right ?? this.right);

  @override
  bool operator ==(Object other) => other is SwipeActions && other.left == left && other.right == right;

  @override
  int get hashCode => Object.hash(left, right);

  @override
  String toString() => 'SwipeActions(left: ${left.name}, right: ${right.name})';
}
