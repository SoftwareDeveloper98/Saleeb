import 'package:flutter/material.dart';
import 'package:saleeb_app/app/injection_container.dart';
import 'package:saleeb_app/core/error/failures.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/core/theme/app_text_theme.dart';
import 'package:saleeb_app/core/time/trusted_clock.dart';
import 'package:saleeb_app/core/widgets/skeleton.dart';
import 'package:saleeb_app/features/gamification/domain/gami_repository.dart';
import 'package:saleeb_app/features/gamification/presentation/gami_ui.dart';

DateTime gamiNow() => sl<TrustedClock>().now().toUtc();

class _GamiLoadingSkeleton extends StatelessWidget {
  const _GamiLoadingSkeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: SkeletonBox(height: 104, radius: 22)),
            const SizedBox(width: 12),
            const Expanded(child: SkeletonBox(height: 104, radius: 22)),
          ],
        ),
        const SizedBox(height: 24),
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: SkeletonBox(width: 184, height: 18, radius: 9),
        ),
        const SizedBox(height: 12),
        const SkeletonBox(height: 118, radius: 22),
        const SizedBox(height: 20),
        const Align(
          alignment: AlignmentDirectional.centerStart,
          child: SkeletonBox(width: 142, height: 18, radius: 9),
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(child: SkeletonBox(height: 136, radius: 22)),
            SizedBox(width: 12),
            Expanded(child: SkeletonBox(height: 136, radius: 22)),
          ],
        ),
      ],
    ),
  );
}

/// Loads something from the repository, reloads when the module reports a
/// change (a join, an approval…) and survives screen changes: the data always
/// comes from the repository, never from widget state.
class GamiAsync<T> extends StatefulWidget {
  const GamiAsync({required this.load, required this.builder, this.listen = true, this.quiet = false, super.key});

  final Future<Result<T>> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final bool listen;

  /// Renders nothing while loading or when the module is unavailable (home card).
  final bool quiet;

  @override
  State<GamiAsync<T>> createState() => _GamiAsyncState<T>();
}

class _GamiAsyncState<T> extends State<GamiAsync<T>> {
  T? _data;
  Failure? _err;
  bool _loading = true;
  int _seq = 0;

  Listenable get _changes => sl<GamiRepository>().changes;

  @override
  void initState() {
    super.initState();
    if (widget.listen) _changes.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    if (widget.listen) _changes.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final n = ++_seq;
    final r = await widget.load();
    if (!mounted || n != _seq) return;
    setState(() {
      _loading = false;
      _data = r.valueOrNull;
      _err = r.failureOrNull;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.quiet && _data == null) return const SizedBox.shrink();
    if (_loading && _data == null) {
      // Use a finite skeleton layout: GamiAsync is also embedded inside panels
      // and other scrollable content, where a nested ListView would be unbounded.
      return const _GamiLoadingSkeleton();
    }
    final d = _data;
    if (d == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.info_outline, color: Theme.of(context).disabledColor, size: 40),
            const SizedBox(height: 8),
            Text(_err == null ? context.t('state.errorMsg') : gamiFail(context, _err!), style: AppText.bodyMuted, textAlign: TextAlign.center),
            TextButton(onPressed: _reload, child: Text(context.t('common.retry'))),
          ]),
        ),
      );
    }
    return widget.builder(context, d);
  }
}
