enum RowClickAction { open, toggle, extend }

/// Touch taps a row to open it, or to toggle it while selecting. A mouse click
/// opens the row, while Shift extends the range and Ctrl/⌘ toggles it.
RowClickAction rowClickAction({
  required bool touch,
  required bool selecting,
  required bool shift,
  required bool control,
}) {
  if (touch) return selecting ? RowClickAction.toggle : RowClickAction.open;
  if (shift) return RowClickAction.extend;
  if (control) return RowClickAction.toggle;
  return RowClickAction.open;
}
