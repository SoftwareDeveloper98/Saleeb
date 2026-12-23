import 'package:equatable/equatable.dart';

class StudentHomeData extends Equatable {
  const StudentHomeData({
    required this.displayName,
    required this.verseReference,
    required this.verseText,
    this.nextMeeting,
    this.verseReferenceEn = '',
    this.verseTextEn = '',
    this.verseReflection = '',
    this.verseReflectionEn = '',
    this.verseImage,
    this.announcementTitle,
    this.announcementBody,
    this.tripTitle,
    this.tripInDays,
    this.announcementTitleEn = '',
    this.announcementBodyEn = '',
    this.upcomingEventId,
    this.upcomingEventStartsAt,
    this.upcomingEventLocation,
  });

  final String displayName;
  final String verseReference;
  final String verseText;
  final String verseReferenceEn;
  final String verseTextEn;
  final String verseReflection;
  final String verseReflectionEn;
  final String? verseImage;

  /// The family has no verse to show right now.
  bool get hasVerse => verseText.trim().isNotEmpty || verseTextEn.trim().isNotEmpty;

  String verseTextFor(bool ar) => ar ? (verseText.isNotEmpty ? verseText : verseTextEn) : (verseTextEn.isNotEmpty ? verseTextEn : verseText);

  String verseReferenceFor(bool ar) => ar ? (verseReference.isNotEmpty ? verseReference : verseReferenceEn) : (verseReferenceEn.isNotEmpty ? verseReferenceEn : verseReference);

  String verseReflectionFor(bool ar) => ar ? (verseReflection.isNotEmpty ? verseReflection : verseReflectionEn) : (verseReflectionEn.isNotEmpty ? verseReflectionEn : verseReflection);
  /// `null` when no session is scheduled for the student's group.
  final DateTime? nextMeeting;
  final String? announcementTitle;
  final String? announcementBody;
  final String? tripTitle;
  final int? tripInDays;
  final String announcementTitleEn;
  final String announcementBodyEn;

  /// The closest published family event returned with the home summary.
  final String? upcomingEventId;
  final DateTime? upcomingEventStartsAt;
  final String? upcomingEventLocation;

  @override
  List<Object?> get props => [
    displayName,
    verseReference,
    verseText,
    verseReferenceEn,
    verseTextEn,
    verseReflection,
    verseReflectionEn,
    verseImage,
    nextMeeting,
    announcementTitle,
    announcementBody,
    announcementTitleEn,
    announcementBodyEn,
    upcomingEventId,
    upcomingEventStartsAt,
    upcomingEventLocation,
    tripTitle,
    tripInDays,
  ];
}
