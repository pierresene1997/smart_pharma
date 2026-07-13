import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_pharma/core/models/pharmacy_order.dart';

class OrderService {
final FirebaseFirestore _db;

OrderService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

CollectionReference<Map<String, dynamic>> get _ordersRef =>
_db.collection('orders');

// CREATE
Future<String> createOrder(PharmacyOrder order) async {
final docRef = _ordersRef.doc();

final data = {
'id': docRef.id,
...order.toMap(),
'status': 'pending',
'pharmacienResponse': '',
'deliveryRequested': order.deliveryRequested,
'deliveryAddress': order.deliveryAddress ?? '',
'deliveryFee': order.deliveryFee,
'subtotal': order.subtotal,
'totalAmount': order.totalAmount,
'paymentMethod': order.paymentMethod,
'paymentStatus': order.paymentStatus,
'clientConfirmedDelivery': order.clientConfirmedDelivery,
'confirmedAt': order.confirmedAt,
'createdAt': FieldValue.serverTimestamp(),
'updatedAt': FieldValue.serverTimestamp(),
};

await docRef.set(data);
return docRef.id;
}

// READ (client - stream)
Stream<List<PharmacyOrder>> watchOrdersByClient(String clientId) {
return _ordersRef
    .where('clientId', isEqualTo: clientId)
    .orderBy('createdAt', descending: true)
    .snapshots()
    .map((snap) =>
snap.docs.map((d) => PharmacyOrder.fromFirestore(d)).toList());
}

// READ (client - future)
Future<List<PharmacyOrder>> getOrdersByClient(String clientId) async {
final snap = await _ordersRef
    .where('clientId', isEqualTo: clientId)
    .orderBy('createdAt', descending: true)
    .get();

return snap.docs.map((d) => PharmacyOrder.fromFirestore(d)).toList();
}

// READ (pharmacien - commandes de sa pharmacie)
Stream<List<PharmacyOrder>> watchOrdersByPharmacy(String pharmacyId) {
return _ordersRef
    .where('pharmacyId', isEqualTo: pharmacyId)
    .orderBy('createdAt', descending: true)
    .snapshots()
    .map((snap) =>
snap.docs.map((d) => PharmacyOrder.fromFirestore(d)).toList());
}

Future<List<PharmacyOrder>> getOrdersByPharmacy(String pharmacyId) async {
final snap = await _ordersRef
    .where('pharmacyId', isEqualTo: pharmacyId)
    .orderBy('createdAt', descending: true)
    .get();

return snap.docs.map((d) => PharmacyOrder.fromFirestore(d)).toList();
}

// READ (pharmacien/admin - toutes les commandes)
Stream<List<PharmacyOrder>> watchAllOrders() {
return _ordersRef
    .orderBy('createdAt', descending: true)
    .snapshots()
    .map((snap) =>
snap.docs.map((d) => PharmacyOrder.fromFirestore(d)).toList());
}

Future<List<PharmacyOrder>> getAllOrders() async {
final snap = await _ordersRef.orderBy('createdAt', descending: true).get();
return snap.docs.map((d) => PharmacyOrder.fromFirestore(d)).toList();
}

// UPDATE STATUS
Future<void> updateOrderStatus(String orderId, String status) async {
await _ordersRef.doc(orderId).update({
'status': status,
'updatedAt': FieldValue.serverTimestamp(),
});
}

// RÉPONSE SIMPLE DU PHARMACIEN
Future<void> respondToOrder({
required String orderId,
required String response,
required String status,
}) async {
await _ordersRef.doc(orderId).update({
'pharmacienResponse': response,
'status': status,
'updatedAt': FieldValue.serverTimestamp(),
});
}

// VALIDATION COMMERCIALE
Future<void> updateOrderCommercialInfo({
required String orderId,
required String pharmacienResponse,
required String status,
required double subtotal,
required double deliveryFee,
required double totalAmount,
}) async {
await _ordersRef.doc(orderId).update({
'pharmacienResponse': pharmacienResponse,
'status': status,
'subtotal': subtotal,
'deliveryFee': deliveryFee,
'totalAmount': totalAmount,
'updatedAt': FieldValue.serverTimestamp(),
});
}

// CLIENT : choix du mode de paiement
Future<void> choosePaymentMethod({
required String orderId,
required String paymentMethod,
}) async {
await _ordersRef.doc(orderId).update({
'paymentMethod': paymentMethod,
'updatedAt': FieldValue.serverTimestamp(),
});
}

// CLIENT : paiement effectué
Future<void> markAsPaid(String orderId) async {
await _ordersRef.doc(orderId).update({
'paymentStatus': 'paid',
'updatedAt': FieldValue.serverTimestamp(),
});
}

// CLIENT : demande de livraison
Future<void> requestDelivery({
required String orderId,
required String deliveryAddress,
}) async {
await _ordersRef.doc(orderId).update({
'deliveryRequested': true,
'deliveryAddress': deliveryAddress,
'updatedAt': FieldValue.serverTimestamp(),
});
}

// PHARMACIEN : commande en livraison
Future<void> markOutForDelivery(String orderId) async {
await _ordersRef.doc(orderId).update({
'status': 'out_for_delivery',
'updatedAt': FieldValue.serverTimestamp(),
});
}

// PHARMACIEN : commande livrée
Future<void> markDelivered(String orderId) async {
await _ordersRef.doc(orderId).update({
'status': 'delivered',
'updatedAt': FieldValue.serverTimestamp(),
});
}

// CLIENT : confirme réception
Future<void> confirmDeliveryReceived(String orderId) async {
await _ordersRef.doc(orderId).update({
'clientConfirmedDelivery': true,
'status': 'completed',
'confirmedAt': FieldValue.serverTimestamp(),
'updatedAt': FieldValue.serverTimestamp(),
});
}

// DELETE
Future<void> deleteOrder(String orderId) async {
await _ordersRef.doc(orderId).delete();
}
}