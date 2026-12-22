enum PurchaseStatus {
  draft,
  confirmed,
  cancelled;

  String get databaseValue => name;

  static PurchaseStatus fromDatabase(String value) {
    return PurchaseStatus.values.firstWhere(
      (status) => status.databaseValue == value,
      orElse: () =>
          throw ArgumentError('Estado de compra desconocido: $value.'),
    );
  }
}
