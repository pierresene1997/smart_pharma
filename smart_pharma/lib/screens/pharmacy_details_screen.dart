import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:smart_pharma/core/models/pharmacy.dart';
import 'package:smart_pharma/core/models/pharmacy_order.dart';
import 'package:smart_pharma/core/services/order_service.dart';

class PharmacyDetailsScreen extends StatefulWidget {
  final Pharmacy pharmacy;

  const PharmacyDetailsScreen({
    super.key,
    required this.pharmacy,
  });

  @override
  State<PharmacyDetailsScreen> createState() => _PharmacyDetailsScreenState();
}

class _PharmacyDetailsScreenState extends State<PharmacyDetailsScreen> {
  void _showInfo(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Pharmacy p = widget.pharmacy;
    final bool isGarde = p.gardeType.toLowerCase().contains("garde");

    return Scaffold(
      appBar: AppBar(
        title: const Text("Détails pharmacie"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(
            p.name,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text("Adresse : ${p.address}"),
          Text("Téléphone : ${p.phone}"),
          Text("Horaires : ${p.horaires}"),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isGarde ? Colors.redAccent : Colors.green,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isGarde ? "Pharmacie de garde" : "Pharmacie normale",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context, widget.pharmacy);
                  },
                  icon: const Icon(Icons.directions),
                  label: const Text("Itinéraire"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final bool? sent = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderRequestScreen(
                          pharmacy: widget.pharmacy,
                        ),
                      ),
                    );

                    if (sent == true) {
                      _showInfo("Demande envoyée ✅");
                    }
                  },
                  icon: const Icon(Icons.shopping_cart_checkout),
                  label: const Text("Faire une demande"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class OrderRequestScreen extends StatefulWidget {
  final Pharmacy pharmacy;

  const OrderRequestScreen({
    super.key,
    required this.pharmacy,
  });

  @override
  State<OrderRequestScreen> createState() => _OrderRequestScreenState();
}

class _OrderRequestScreenState extends State<OrderRequestScreen> {
  final OrderService _orderService = OrderService();
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _deliveryAddressController =
  TextEditingController();

  bool _sending = false;
  bool _deliveryRequested = false;
  String _paymentMethod = 'orange_money';
  File? _localImage;

  @override
  void dispose() {
    _messageController.dispose();
    _deliveryAddressController.dispose();
    super.dispose();
  }

  void _showInfo(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  Future<ImageSource?> _showImageSourceDialog() async {
    return showDialog<ImageSource>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Choisir une source"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Prendre une photo"),
                onTap: () {
                  Navigator.pop(dialogContext, ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text("Choisir depuis la galerie"),
                onTap: () {
                  Navigator.pop(dialogContext, ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage() async {
    final ImageSource? source = await _showImageSourceDialog();
    if (source == null) return;

    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1200,
      );

      if (picked == null) return;

      if (!mounted) return;
      setState(() {
        _localImage = File(picked.path);
      });
    } catch (e) {
      _showError("Erreur sélection image : $e");
    }
  }

  Future<void> _submit() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showInfo("Vous devez être connecté pour faire une demande.");
      return;
    }

    final String msg = _messageController.text.trim();
    final String deliveryAddress = _deliveryAddressController.text.trim();

    if (msg.isEmpty) {
      _showInfo("Veuillez saisir un message.");
      return;
    }

    if (_deliveryRequested && deliveryAddress.isEmpty) {
      _showInfo("Veuillez saisir l'adresse de livraison.");
      return;
    }

    setState(() {
      _sending = true;
    });

    try {
      final Pharmacy p = widget.pharmacy;

      final String paymentMethod = _paymentMethod;

      final String paymentStatus = 'unpaid';

      final PharmacyOrder order = PharmacyOrder(
        id: '',
        clientId: user.uid,
        clientEmail: user.email ?? '',
        pharmacyId: p.id,
        pharmacyName: p.name,
        pharmacyAddress: p.address,
        pharmacyLat: p.latitude,
        pharmacyLng: p.longitude,
        message: msg,
        prescriptionImageUrl: null,
        pharmacienResponse: '',
        status: 'pending',
        deliveryRequested: _deliveryRequested,
        deliveryAddress: _deliveryRequested ? deliveryAddress : '',
        deliveryFee: 0,
        subtotal: 0,
        totalAmount: 0,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus,
        clientConfirmedDelivery: false,
        confirmedAt: null,
        createdAt: null,
        updatedAt: null,
      );

      await _orderService.createOrder(order);

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
      });
      _showError("Erreur lors de l’envoi : $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final Pharmacy p = widget.pharmacy;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Faire une demande"),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              "Pharmacie : ${p.name}",
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _sending ? null : _pickImage,
              icon: const Icon(Icons.photo_camera),
              label: Text(
                _localImage == null
                    ? "Ajouter une ordonnance"
                    : "Modifier la photo",
              ),
            ),
            if (_localImage != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    _localImage!,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _localImage!.path.split(Platform.pathSeparator).last,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _sending
                        ? null
                        : () {
                      setState(() {
                        _localImage = null;
                      });
                    },
                    icon: const Icon(Icons.delete, color: Colors.red),
                    label: const Text("Supprimer"),
                  ),
                ],
              ),
              const Text(
                "Aperçu local uniquement",
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text("Se faire livrer"),
              subtitle: const Text(
                "Activez cette option si vous souhaitez une livraison.",
              ),
              value: _deliveryRequested,
              onChanged: _sending
                  ? null
                  : (value) {
                setState(() {
                  _deliveryRequested = value;
                  if (!_deliveryRequested) {
                  _deliveryAddressController.clear();

                  }
                });
              },
            ),
            const SizedBox(height: 8),
            if (_deliveryRequested) ...[
              TextField(
                controller: _deliveryAddressController,
                enabled: !_sending,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Adresse de livraison",
                  hintText: "Ex: HLM 5, villa 23, près de la mosquée...",
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
            ],

            const Text(
              "Mode de paiement",
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 8),

            DropdownButtonFormField<String>(
              value: _paymentMethod,
              decoration: const InputDecoration(
                labelText: "Choisir un mode de paiement",
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'orange_money',
                  child: Text('Orange Money'),
                ),
                DropdownMenuItem(
                  value: 'wave',
                  child: Text('Wave'),
                ),
                DropdownMenuItem(
                  value: 'cash',
                  child: Text('Espèces'),
                ),
              ],
              onChanged: _sending
                  ? null
                  : (value) {
                if (value == null) return;

                setState(() {
                  _paymentMethod = value;
                });
              },
            ),

            const SizedBox(height: 8),

            const Text(
              "Le paiement sera effectué après validation de la disponibilité par la pharmacie.",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _messageController,
              minLines: 4,
              maxLines: 7,
              enabled: !_sending,
              decoration: const InputDecoration(
                labelText: "Message",
                hintText:
                "Ex: Je voudrais savoir si ces médicaments sont disponibles...",
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _sending ? null : () => Navigator.pop(context),
                  child: const Text("Annuler"),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _sending ? null : _submit,
                  icon: _sending
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.send),
                  label: Text(_sending ? "Envoi..." : "Envoyer"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}