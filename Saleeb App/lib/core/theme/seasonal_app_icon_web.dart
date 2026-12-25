import 'dart:js_interop';

@JS('saleebSetFavicon')
external void _setFavicon(String url);

/// Web only: points the browser tab icon at the season's `webIcon` asset.
/// The helper lives in `web/index.html`; without it this call does nothing.
void applySeasonalWebIcon(String? url) {
  final href = url?.trim() ?? '';
  if (href.isEmpty) return;
  try {
    _setFavicon(href);
  } catch (_) {
    // A missing helper must never break theming.
  }
}
