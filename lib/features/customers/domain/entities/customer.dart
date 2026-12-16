import '../enums/customer_type.dart';

/// Entidad de dominio independiente de Drift, Flutter y la capa HTTP.
final class Customer {
  const Customer({
    required this.id,
    required this.customerType,
    required this.name,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.commercialName,
    this.documentType,
    this.documentNumber,
    this.phone,
    this.email,
    this.address,
    this.municipality,
    this.province,
    this.country,
    this.contactPerson,
    this.notes,
  });

  final String id;
  final CustomerType customerType;
  final String name;
  final String? commercialName;
  final String? documentType;
  final String? documentNumber;
  final String? phone;
  final String? email;
  final String? address;
  final String? municipality;
  final String? province;
  final String? country;
  final String? contactPerson;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
}
