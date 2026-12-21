import 'package:saleeb_app/features/org/domain/org_tables.dart';
import 'package:saleeb_app/core/permissions/access_engine.dart';
import 'package:saleeb_app/features/auth/domain/entities/app_user.dart';

/// Directory for API mode: it knows only the signed-in user. The server is the
/// authority for every other person, family and group, so the local engine
/// never sees (and never invents) anyone else.
class RemotePermissionDirectory implements PermissionDirectory {
  RemotePermissionDirectory(this._current);

  final AppUser? Function() _current;

  @override
  OrgTables get org => OrgTables();

  @override
  AppUser? user(String id) {
    final u = _current();
    return u != null && u.id == id ? u : null;
  }

  @override
  Iterable<String> get familyIds {
    final f = _current()?.familyId;
    return f == null || f.isEmpty ? const [] : [f];
  }

  @override
  Iterable<AppUser> people({String? familyId}) {
    final u = _current();
    if (u == null || (familyId != null && u.familyId != familyId)) return const [];
    return [u];
  }
}
