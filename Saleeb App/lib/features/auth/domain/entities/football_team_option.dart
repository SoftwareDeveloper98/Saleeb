import 'package:equatable/equatable.dart';

class FootballTeamOption extends Equatable {
  const FootballTeamOption({
    required this.id,
    required this.name,
    required this.country,
    required this.kind,
    required this.nameAr,
    required this.countryAr,
    this.logoUrl = '',
  });

  final String id;
  final String name;
  final String country;
  final String kind;
  final String nameAr;
  final String countryAr;
  /// API-relative path resolved against the configured `/api/v1/` base URL.
  final String logoUrl;

  String get label => '$name · $country';

  /// Resolves only same-origin API-relative club logo paths; refuses arbitrary URLs.
  Uri? logoUri(Uri apiBaseUri) {
    final path = Uri.tryParse(logoUrl);
    if (logoUrl.isEmpty ||
        !apiBaseUri.hasScheme ||
        !apiBaseUri.hasAuthority ||
        path == null ||
        path.hasScheme ||
        path.hasAuthority ||
        path.path.startsWith('/') ||
        !path.path.startsWith('assets/football/clubs/') ||
        path.pathSegments.contains('..') ||
        path.hasQuery ||
        path.hasFragment) {
      return null;
    }
    return apiBaseUri.resolveUri(path);
  }

  @override
  List<Object?> get props => [id, name, country, kind, nameAr, countryAr, logoUrl];
}
