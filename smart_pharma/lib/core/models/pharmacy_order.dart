import 'package:cloud_firestore/cloud_firestore.dart';

/// Modèle PharmacyOrder - Smart Pharma
/// Représente une demande envoyée par un client à une pharmacie
class PharmacyOrder {
  final String id;

  final String clientId;
  final String clientEmail;

  final String pharmacyId;
  final String pharmacyName;
  final String pharmacyAddress;
  final double pharmacyLat;
  final double pharmacyLng;

  final String message;

  /// URL de l'image de l'ordonnance (optionnelle)
  final String? prescriptionImageUrl;

  /// Réponse du pharmacien au client (optionnelle)
  final String? pharmacienResponse;

  /// pending | accepted | rejected | preparing | out_for_delivery | delivered | completed
  final String status;

  /// Livraison
  final bool deliveryRequested;
  final String? deliveryAddress;
  final double deliveryFee;

  /// Reçu / montant
  final double subtotal;
  final double totalAmount;
  final String paymentMethod; // cash | orange_money | wave
  final String paymentStatus; // unpaid | paid | paid_on_delivery

  /// Confirmation client
  final bool clientConfirmedDelivery;
  final Timestamp? confirmedAt;

  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const PharmacyOrder({
    required this.id,
    required this.clientId,
    required this.clientEmail,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.pharmacyAddress,
    required this.pharmacyLat,
    required this.pharmacyLng,
    required this.message,
    this.prescriptionImageUrl,
    this.pharmacienResponse,
    required this.status,
    required this.deliveryRequested,
    this.deliveryAddress,
    required this.deliveryFee,
    required this.subtotal,
    required this.totalAmount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.clientConfirmedDelivery,
    this.confirmedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory PharmacyOrder.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    if (raw == null) {
      throw StateError(
        'PharmacyOrder.fromFirestore: document data is null (id=${doc.id})',
      );
    }

    final Map<String, dynamic> data = raw as Map<String, dynamic>;

    return PharmacyOrder(
      id: doc.id,
      clientId: data['clientId'] ?? '',
      clientEmail: data['clientEmail'] ?? '',
      pharmacyId: data['pharmacyId'] ?? '',
      pharmacyName: data['pharmacyName'] ?? '',
      pharmacyAddress: data['pharmacyAddress'] ?? '',
      pharmacyLat: (data['pharmacyLat'] as num?)?.toDouble() ?? 0.0,
      pharmacyLng: (data['pharmacyLng'] as num?)?.toDouble() ?? 0.0,
      message: data['message'] ?? '',
      prescriptionImageUrl: data['prescriptionImageUrl'],
      pharmacienResponse: data['pharmacienResponse'],
      status: data['status'] ?? 'pending',
      deliveryRequested: data['deliveryRequested'] ?? false,
      deliveryAddress: data['deliveryAddress'],
      deliveryFee: (data['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (data['totalAmount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: data['paymentMethod'] ?? 'cash',
      paymentStatus: data['paymentStatus'] ?? 'unpaid',
      clientConfirmedDelivery: data['clientConfirmedDelivery'] ?? false,
      confirmedAt: data['confirmedAt'],
      createdAt: data['createdAt'],
      updatedAt: data['updatedAt'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clientId': clientId,
      'clientEmail': clientEmail,
      'pharmacyId': pharmacyId,
      'pharmacyName': pharmacyName,
      'pharmacyAddress': pharmacyAddress,
      'pharmacyLat': pharmacyLat,
      'pharmacyLng': pharmacyLng,
      'message': message,
      'prescriptionImageUrl': prescriptionImageUrl,
      'pharmacienResponse': pharmacienResponse,
      'status': status,
      'deliveryRequested': deliveryRequested,
      'deliveryAddress': deliveryAddress,
      'deliveryFee': deliveryFee,
      'subtotal': subtotal,
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'clientConfirmedDelivery': clientConfirmedDelivery,
      'confirmedAt': confirmedAt,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  PharmacyOrder copyWith({
    String? id,
    String? clientId,
    String? clientEmail,
    String? pharmacyId,
    String? pharmacyName,
    String? pharmacyAddress,
    double? pharmacyLat,
    double? pharmacyLng,
    String? message,
    String? prescriptionImageUrl,
    String? pharmacienResponse,
    String? status,
    bool? deliveryRequested,
    String? deliveryAddress,
    double? deliveryFee,
    double? subtotal,
    double? totalAmount,
    String? paymentMethod,
    String? paymentStatus,
    bool? clientConfirmedDelivery,
    Timestamp? confirmedAt,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return PharmacyOrder(
      id: id ?? this.id,
      clientId: clientId ?? this.clientId,
      clientEmail: clientEmail ?? this.clientEmail,
      pharmacyId: pharmacyId ?? this.pharmacyId,
      pharmacyName: pharmacyName ?? this.pharmacyName,
      pharmacyAddress: pharmacyAddress ?? this.pharmacyAddress,
      pharmacyLat: pharmacyLat ?? this.pharmacyLat,
      pharmacyLng: pharmacyLng ?? this.pharmacyLng,
      message: message ?? this.message,
      prescriptionImageUrl: prescriptionImageUrl ?? this.prescriptionImageUrl,
      pharmacienResponse: pharmacienResponse ?? this.pharmacienResponse,
      status: status ?? this.status,
      deliveryRequested: deliveryRequested ?? this.deliveryRequested,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      subtotal: subtotal ?? this.subtotal,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      clientConfirmedDelivery:
      clientConfirmedDelivery ?? this.clientConfirmedDelivery,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'PharmacyOrder('
        'id: $id, '
        'status: $status, '
        'deliveryRequested: $deliveryRequested, '
        'totalAmount: $totalAmount, '
        'paymentStatus: $paymentStatus'
        ')';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          (other is PharmacyOrder && other.id == id);

  @override
  int get hashCode => id.hashCode;
}