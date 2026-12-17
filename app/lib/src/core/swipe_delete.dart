import 'package:flutter/widgets.dart';

/// The app's text runs left to right, so start-to-end is a swipe to the right.
enum SwipeDeleteDirection {
  left(DismissDirection.endToStart),
  right(DismissDirection.startToEnd);

  const SwipeDeleteDirection(this.dismiss);

  final DismissDirection dismiss;

  static SwipeDeleteDirection defaultFor(TargetPlatform platform) => platform == TargetPlatform.android ? right : left;

  static SwipeDeleteDirection parse(String? saved, {required SwipeDeleteDirection fallback}) =>
      values.asNameMap()[saved?.trim()] ?? fallback;
}
