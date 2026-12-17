import 'package:cryptdrive/src/core/row_click.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RowClickAction click({bool touch = false, bool selecting = false, bool shift = false, bool control = false}) =>
      rowClickAction(touch: touch, selecting: selecting, shift: shift, control: control);

  test('a mouse click on a row opens it, even while rows are selected', () {
    expect(click(), RowClickAction.open);
    expect(click(selecting: true), RowClickAction.open);
  });

  test('Shift extends the range and Ctrl toggles, Shift winning when both are held', () {
    expect(click(shift: true), RowClickAction.extend);
    expect(click(control: true), RowClickAction.toggle);
    expect(click(shift: true, control: true), RowClickAction.extend);
  });

  test('touch opens on tap and toggles once a selection is under way', () {
    expect(click(touch: true), RowClickAction.open);
    expect(click(touch: true, selecting: true), RowClickAction.toggle);
    expect(click(touch: true, shift: true), RowClickAction.open);
  });
}
