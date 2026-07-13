import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:flutter/services.dart' show rootBundle;

class PharmacySeedService {
  PharmacySeedService._();

  static Future<int> seedPharmaciesIfNeeded() async {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    final QuerySnapshot<Map<String, dynamic>> snapshot =
    await firestore.collection('pharmacies').get();

    if (snapshot.docs.length >= 20) {
      return 0;
    }

    final ByteData data = await rootBundle.load('assets/data/pharmacies.xlsx');
    final Uint8List bytes = data.buffer.asUint8List();

    final Excel excel = Excel.decodeBytes(bytes);

    if (excel.tables.isEmpty) {
      throw Exception('Le fichier Excel des pharmacies est vide.');
    }

    final String sheetName = excel.tables.keys.first;
    final Sheet sheet = excel.tables[sheetName]!;

    if (sheet.rows.length <= 1) {
      throw Exception('Aucune pharmacie trouvée dans le fichier Excel.');
    }

    final Map<String, Map<String, dynamic>> existingByName = {};

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final String name = (data['name'] ?? '').toString().trim().toLowerCase();
      if (name.isNotEmpty) {
        existingByName[name] = {
          'id': doc.id,
          ...data,
        };
      }
    }

    final WriteBatch batch = firestore.batch();
    int insertedCount = 0;

    for (int i = 1; i < sheet.rows.length; i++) {
      final List<Data?> row = sheet.rows[i];

      final String name =
      row.length > 0 ? (row[0]?.value?.toString().trim() ?? '') : '';
      final String address =
      row.length > 1 ? (row[1]?.value?.toString().trim() ?? '') : '';
      final String phone =
      row.length > 2 ? (row[2]?.value?.toString().trim() ?? '') : '';
      final String latString =
      row.length > 3 ? (row[3]?.value?.toString().trim() ?? '') : '';
      final String lngString =
      row.length > 4 ? (row[4]?.value?.toString().trim() ?? '') : '';
      final String gardeType =
      row.length > 5 ? (row[5]?.value?.toString().trim() ?? '') : '';
      final String horaires =
      row.length > 6 ? (row[6]?.value?.toString().trim() ?? '') : '';

      if (name.isEmpty) {
        continue;
      }

      final String nameKey = name.toLowerCase();

      if (existingByName.containsKey(nameKey)) {
        continue;
      }

      final double lat = double.tryParse(latString.replaceAll(',', '.')) ?? 0.0;
      final double lng = double.tryParse(lngString.replaceAll(',', '.')) ?? 0.0;

      final String docId = _buildDocId(name, phone);

      final DocumentReference<Map<String, dynamic>> docRef =
      firestore.collection('pharmacies').doc(docId);

      batch.set(docRef, {
        'name': name,
        'address': address,
        'phone': phone,
        'lat': lat,
        'lng': lng,
        'gardeType': gardeType,
        'horaires': horaires,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      insertedCount++;
    }

    if (insertedCount > 0) {
      await batch.commit();
    }

    return insertedCount;
  }

  static String _buildDocId(String name, String phone) {
    final String raw = '${name}_$phone'
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    if (raw.isNotEmpty) {
      return raw;
    }

    return DateTime.now().millisecondsSinceEpoch.toString();
  }
}