import 'package:flutter_test/flutter_test.dart';
import 'package:saleeb_app/features/auth/domain/entities/football_team_option.dart';

void main() {
  const team = FootballTeamOption(
    id: 'team-1',
    name: 'Al Ahly',
    country: 'Egypt',
    kind: 'club',
    nameAr: 'الأهلي',
    countryAr: 'مصر',
    logoUrl: 'assets/football/clubs/team-1.webp',
  );

  test('resolves API-relative logo paths against the configured API base', () {
    expect(
      team.logoUri(Uri.parse('https://api.example.test/api/v1/')),
      Uri.parse(
        'https://api.example.test/api/v1/assets/football/clubs/team-1.webp',
      ),
    );
  });

  test('rejects external and traversal logo URLs', () {
    expect(
      const FootballTeamOption(
        id: 'x',
        name: 'X',
        country: 'Egypt',
        kind: 'club',
        nameAr: 'X',
        countryAr: 'مصر',
        logoUrl: 'https://other.example/logo.webp',
      ).logoUri(Uri.parse('https://api.example.test/api/v1/')),
      isNull,
    );
    expect(
      const FootballTeamOption(
        id: 'x',
        name: 'X',
        country: 'Egypt',
        kind: 'club',
        nameAr: 'X',
        countryAr: 'مصر',
        logoUrl: 'assets/football/clubs/../../private.webp',
      ).logoUri(Uri.parse('https://api.example.test/api/v1/')),
      isNull,
    );
  });
}
