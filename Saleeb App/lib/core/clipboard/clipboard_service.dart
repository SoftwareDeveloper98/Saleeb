import 'package:flutter/services.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/result/result.dart';

/// The one place that writes to the system clipboard.
///
/// Screens never call `Clipboard` directly: they ask this service, wait for the
/// [Result] and only then tell the user it worked. The platform detail
/// (Android, iOS, Web) stays behind this interface, and tests can replace it.
abstract interface class ClipboardService {
  /// Copies [text]. Succeeds only once the platform accepted it.
  Future<Result<void>> copy(String text);
}

class SystemClipboardService implements ClipboardService {
  const SystemClipboardService();

  @override
  Future<Result<void>> copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.err(UnexpectedFailure(e));
    }
  }
}
