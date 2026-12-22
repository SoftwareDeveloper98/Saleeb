import 'package:equatable/equatable.dart';

class FootballTeamOption extends Equatable {
  const FootballTeamOption({
    required this.id,
    required this.name,
    required this.country,
    required this.kind,
  });

  final String id;
  final String name;
  final String country;
  final String kind;

  String get label => kind == 'national_team' ? '$name · National team' : '$name · $country';

  @override
  List<Object?> get props => [id, name, country, kind];
}
