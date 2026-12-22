import 'package:equatable/equatable.dart';

class FootballTeamOption extends Equatable {
  const FootballTeamOption({
    required this.id,
    required this.name,
    required this.country,
    required this.kind,
    required this.nameAr,
    required this.countryAr,
  });

  final String id;
  final String name;
  final String country;
  final String kind;
  final String nameAr;
  final String countryAr;

  String get label => '$name · $country';

  @override
  List<Object?> get props => [id, name, country, kind, nameAr, countryAr];
}
