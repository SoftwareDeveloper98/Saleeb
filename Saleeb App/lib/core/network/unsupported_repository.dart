import 'package:saleeb_app/core/network/api_error.dart';
import 'package:saleeb_app/core/result/result.dart';

/// Base for repositories of modules the API does not offer yet.
///
/// Every `Future<Result<…>>` method answers `Result.err(ApiUnsupportedFailure)`
/// naming the feature and the operation; nothing is faked and nothing is
/// stored locally. Subclasses override only what must answer differently
/// (synchronous members, `Future<int>` helpers and the like).
///
/// `Future<Result<Never>>` is assignable to any `Future<Result<T>>`, which is
/// what lets one `noSuchMethod` serve every signature.
abstract class UnsupportedRepository {
  const UnsupportedRepository(this.feature);

  final String feature;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final op = invocation.memberName.toString().replaceAll(RegExp(r'^Symbol\("|"\)$'), '');
    if (invocation.isGetter || invocation.isSetter) return super.noSuchMethod(invocation);
    return Future<Result<Never>>.value(Result<Never>.err(ApiUnsupportedFailure('$feature.$op')));
  }
}
