class Company {
  const Company({
    required this.id,
    required this.name,
    this.city = '',
    this.industry = '',
    this.website = '',
    this.notes = '',
    this.deletedAt,
  });

  final String id;
  final String name;
  final String city;
  final String industry;
  final String website;
  final String notes;

  /// Не `null`, якщо компанію переміщено до Кошика.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  Company copyWith({DateTime? Function()? deletedAt}) => Company(
    id: id,
    name: name,
    city: city,
    industry: industry,
    website: website,
    notes: notes,
    deletedAt: deletedAt == null ? this.deletedAt : deletedAt(),
  );
}
