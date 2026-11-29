import '../utils/date_format.dart';
import 'stage.dart';

class Interview {
  const Interview({
    required this.id,
    required this.vacancyId,
    required this.title,
    required this.company,
    required this.position,
    required this.dateTime,
    this.place = '',
    this.stage = Stage.interview,
  });

  final String id;
  final String vacancyId;
  final String title;
  final String company;
  final String position;
  final DateTime dateTime;
  final String place;
  final Stage stage;

  int get day => dateTime.day;
  String get month => monthShort(dateTime);
  String get time => formatTime(dateTime);
  bool get isPast => dateTime.isBefore(DateTime.now());
  String get subtitle => '$company · $position';

  Interview copyWith({String? company, String? position}) => Interview(
    id: id,
    vacancyId: vacancyId,
    title: title,
    company: company ?? this.company,
    position: position ?? this.position,
    dateTime: dateTime,
    place: place,
    stage: stage,
  );
}
