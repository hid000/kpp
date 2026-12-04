import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/attachment.dart';
import '../models/company.dart';
import '../models/interview.dart';
import '../models/stage.dart';
import '../models/user_profile.dart';
import '../models/vacancy.dart';

/// Перетворення моделей на документи Firestore і назад. Id документа в самому
/// документі не дублюється.

DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

Timestamp? _timestamp(DateTime? value) =>
    value == null ? null : Timestamp.fromDate(value);

String _text(Object? value) => value is String ? value : '';

Stage _stage(Object? value) =>
    Stage.values.where((s) => s.name == value).firstOrNull ?? Stage.saved;

DateTime _requiredDate(Object? value) =>
    _date(value) ?? DateTime.fromMillisecondsSinceEpoch(0);

Map<String, dynamic> vacancyToMap(Vacancy v) => {
  'title': v.title,
  'company': v.company,
  'stage': v.stage.name,
  'location': v.location,
  'appliedAt': _timestamp(v.appliedAt),
  'workFormat': v.workFormat,
  'salary': v.salary,
  'link': v.link,
  'notes': v.notes,
  'history': {
    for (final entry in v.history.entries)
      entry.key.name: Timestamp.fromDate(entry.value),
  },
  'deletedAt': _timestamp(v.deletedAt),
};

Vacancy vacancyFromMap(String id, Map<String, dynamic> map) => Vacancy(
  id: id,
  title: _text(map['title']),
  company: _text(map['company']),
  stage: _stage(map['stage']),
  location: _text(map['location']),
  appliedAt: _date(map['appliedAt']),
  workFormat: _text(map['workFormat']),
  salary: _text(map['salary']),
  link: _text(map['link']),
  notes: _text(map['notes']),
  history: {
    for (final entry in (map['history'] as Map? ?? const {}).entries)
      _stage(entry.key): _requiredDate(entry.value),
  },
  deletedAt: _date(map['deletedAt']),
);

Map<String, dynamic> companyToMap(Company c) => {
  'name': c.name,
  'city': c.city,
  'industry': c.industry,
  'website': c.website,
  'notes': c.notes,
  'deletedAt': _timestamp(c.deletedAt),
};

Company companyFromMap(String id, Map<String, dynamic> map) => Company(
  id: id,
  name: _text(map['name']),
  city: _text(map['city']),
  industry: _text(map['industry']),
  website: _text(map['website']),
  notes: _text(map['notes']),
  deletedAt: _date(map['deletedAt']),
);

Map<String, dynamic> interviewToMap(Interview i) => {
  'vacancyId': i.vacancyId,
  'title': i.title,
  'company': i.company,
  'position': i.position,
  'dateTime': Timestamp.fromDate(i.dateTime),
  'place': i.place,
  'stage': i.stage.name,
};

Interview interviewFromMap(String id, Map<String, dynamic> map) => Interview(
  id: id,
  vacancyId: _text(map['vacancyId']),
  title: _text(map['title']),
  company: _text(map['company']),
  position: _text(map['position']),
  dateTime: _requiredDate(map['dateTime']),
  place: _text(map['place']),
  stage: _stage(map['stage']),
);

Map<String, dynamic> attachmentToMap(Attachment a) => {
  'name': a.name,
  'url': a.url,
  'path': a.path,
  'size': a.size,
  'contentType': a.contentType,
  'uploadedAt': Timestamp.fromDate(a.uploadedAt),
};

Attachment attachmentFromMap(String id, Map<String, dynamic> map) => Attachment(
  id: id,
  name: _text(map['name']),
  url: _text(map['url']),
  path: _text(map['path']),
  size: (map['size'] as num?)?.toInt() ?? 0,
  contentType: _text(map['contentType']),
  uploadedAt: _requiredDate(map['uploadedAt']),
);

Map<String, dynamic> profileToMap(UserProfile p) => {
  'displayName': p.displayName,
  'email': p.email,
  'desiredPosition': p.desiredPosition,
  'photoUrl': p.photoUrl,
  'updatedAt': FieldValue.serverTimestamp(),
};

UserProfile profileFromMap(Map<String, dynamic> map) => UserProfile(
  displayName: _text(map['displayName']),
  email: _text(map['email']),
  desiredPosition: _text(map['desiredPosition']),
  photoUrl: _text(map['photoUrl']),
);
