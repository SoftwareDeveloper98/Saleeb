import 'package:equatable/equatable.dart';
import 'package:saleeb_app/core/l10n/l10n.dart';
import 'package:saleeb_app/core/result/result.dart';
import 'package:saleeb_app/features/rewards/domain/entities/reward.dart';

class EventItem extends Equatable {
  const EventItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.startsAt,
    required this.location,
    required this.capacity,
    required this.attendeeIds,
    required this.allDay,
    this.titleEn = '',
    this.descriptionEn = '',
    this.locationEn = '',
  });

  final String id;
  final String type;
  final String title;
  final String description;
  final DateTime startsAt;
  final String location;
  final int capacity;
  final List<String> attendeeIds;
  final bool allDay;
  final String titleEn;
  final String descriptionEn;
  final String locationEn;

  String get displayTitle => localizedText(title, titleEn);
  String get displayDescription => localizedText(description, descriptionEn);
  String get displayLocation => localizedText(location, locationEn);

  bool get isFull => capacity > 0 && attendeeIds.length >= capacity;

  bool isGoing(String userId) => attendeeIds.contains(userId);

  @override
  List<Object?> get props => [id, title, startsAt, attendeeIds.length, attendeeIds.contains('')];
}

class Achievement extends Equatable {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.stafro,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;
  final String icon;
  final int stafro;
  final bool unlocked;

  @override
  List<Object?> get props => [id, unlocked];
}

class Challenge extends Equatable {
  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardStafro,
    required this.endsAt,
    required this.joined,
    required this.completed,
  });

  final String id;
  final String title;
  final String description;
  final int rewardStafro;
  final DateTime endsAt;
  final bool joined;
  final bool completed;

  @override
  List<Object?> get props => [id, joined, completed];
}

class SpinStatus extends Equatable {
  const SpinStatus({required this.segments, required this.canSpin, required this.nextAt});

  /// Points of each wheel segment, in wheel order.
  final List<int> segments;
  final bool canSpin;
  final DateTime? nextAt;

  @override
  List<Object?> get props => [segments, canSpin];
}

class SpinResult extends Equatable {
  const SpinResult({required this.segmentIndex, required this.points});

  final int segmentIndex;
  final int points;

  @override
  List<Object?> get props => [segmentIndex, points];
}

class Offer extends Equatable {
  const Offer({
    required this.id,
    required this.title,
    required this.reward,
    required this.discountPercent,
    required this.endsAt,
  });

  final String id;
  final String title;
  final Reward reward;
  final int discountPercent;
  final DateTime endsAt;

  int get discountedPrice => (reward.price * (100 - discountPercent) / 100).round();

  @override
  List<Object?> get props => [id];
}

class Redemption extends Equatable {
  const Redemption({required this.id, required this.reward, required this.code, required this.studentId});

  final String id;
  final Reward reward;

  /// Human readable coupon code. The QR encodes `osrety://coupon?...`. Legacy Saleeb codes remain readable where supported.
  final String code;
  final String studentId;

  @override
  List<Object?> get props => [id];
}

abstract interface class EngagementRepository {
  Future<Result<List<EventItem>>> events();

  Future<Result<EventItem>> event(String id);

  /// Toggles the user's RSVP. Fails with a [ValidationFailure] when full.
  Future<Result<EventItem>> toggleRsvp(String userId, String eventId);

  Future<Result<void>> saveEvent({
    required String actorId,
    String? id,
    required String title,
    required String description,
    required String location,
    required DateTime startsAt,
    required int capacity,
  });

  Future<Result<void>> deleteEvent(String actorId, String id);

  Future<Result<List<Achievement>>> achievements(String userId);

  Future<Result<List<Challenge>>> challenges(String userId);

  Future<Result<void>> joinChallenge(String userId, String challengeId);

  Future<Result<void>> completeChallenge(String userId, String challengeId);

  Future<Result<SpinStatus>> spinStatus(String userId);

  Future<Result<SpinResult>> spin(String userId);

  Future<Result<List<Offer>>> offers();

  Future<Result<Reward>> reward(String id);

  Future<Result<List<Redemption>>> redemptions(String userId);

  Future<Result<Redemption>> redemption(String id);
}
