import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:smart_pharma/core/models/pharmacy_order.dart';
import 'package:smart_pharma/core/services/order_service.dart';

class PharmacienHomeScreen extends StatefulWidget {
  const PharmacienHomeScreen({super.key});

  @override
  State<PharmacienHomeScreen> createState() => _PharmacienHomeScreenState();
}

class _PharmacienHomeScreenState extends State<PharmacienHomeScreen> {
  final OrderService _orderService = OrderService();

  String _selectedFilter = 'all';

  bool _profileLoading = true;
  String _drawerName = "Pharmacien";
  String _drawerEmail = "";
  String _drawerPharmacyName = "";

  static const Color _pendingColor = Colors.orange;
  static const Color _acceptedColor = Colors.green;
  static const Color _rejectedColor = Colors.red;
  static const Color _preparingColor = Colors.blue;
  static const Color _deliveryColor = Colors.deepPurple;
  static const Color _deliveredColor = Colors.teal;
  static const Color _completedColor = Colors.black87;

  @override
  void initState() {
    super.initState();
    _loadDrawerProfile();
  }

  Future<void> _loadDrawerProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (!mounted) return;
        setState(() {
          _drawerName = "Pharmacien";
          _drawerEmail = "";
          _drawerPharmacyName = "";
          _profileLoading = false;
        });
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (!mounted) return;
      setState(() {
        _drawerName =
        '${data?['prenom'] ?? ''} ${data?['nom'] ?? ''}'.trim().isEmpty
            ? "Pharmacien"
            : '${data?['prenom'] ?? ''} ${data?['nom'] ?? ''}'.trim();
        _drawerEmail = (data?['email'] ?? user.email ?? '').toString();
        _drawerPharmacyName = (data?['pharmacyName'] ?? '').toString();
        _profileLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _drawerName =
            FirebaseAuth.instance.currentUser?.displayName ?? "Pharmacien";
        _drawerEmail = FirebaseAuth.instance.currentUser?.email ?? "";
        _drawerPharmacyName = "";
        _profileLoading = false;
      });
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
            (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur déconnexion : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return _acceptedColor;
      case 'rejected':
        return _rejectedColor;
      case 'preparing':
        return _preparingColor;
      case 'out_for_delivery':
        return _deliveryColor;
      case 'delivered':
        return _deliveredColor;
      case 'completed':
        return _completedColor;
      case 'pending':
      default:
        return _pendingColor;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return 'Acceptée';
      case 'rejected':
        return 'Refusée';
      case 'preparing':
        return 'Préparation';
      case 'out_for_delivery':
        return 'En livraison';
      case 'delivered':
        return 'Livrée';
      case 'completed':
        return 'Terminée';
      case 'pending':
      default:
        return 'En attente';
    }
  }

  String _paymentStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return 'Payé';
      case 'paid_on_delivery':
        return 'Paiement à la récupération/livraison';
      case 'unpaid':
      default:
        return 'Non payé';
    }
  }

  String _paymentMethodLabel(String method) {
    switch (method.toLowerCase()) {
      case 'orange_money':
        return 'Orange Money';
      case 'wave':
        return 'Wave';
      case 'cash':
      default:
        return 'Espèces';
    }
  }

  String _formatTimestamp(Timestamp? ts) {
    if (ts == null) return '-';
    final d = ts.toDate();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} à ${two(d.hour)}:${two(d.minute)}';
  }

  Future<String?> _getPharmacyIdOfCurrentPharmacien() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc =
    await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    if (!doc.exists) return null;

    final data = doc.data();
    if (data == null) return null;

    return data['pharmacyId'] as String?;
  }

  Future<void> _confirmSimpleAction({
    required BuildContext context,
    required String title,
    required String message,
    required Future<void> Function() onConfirm,
    String successMessage = 'Action effectuée avec succès',
  }) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await onConfirm();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showCommercialDialog(
      BuildContext context,
      PharmacyOrder order,
      ) async {
    final responseController =
    TextEditingController(text: order.pharmacienResponse ?? '');
    final subtotalController = TextEditingController(
      text: order.subtotal == 0 ? '' : order.subtotal.toStringAsFixed(0),
    );
    final deliveryFeeController = TextEditingController(
      text: order.deliveryFee == 0 ? '' : order.deliveryFee.toStringAsFixed(0),
    );

    String selectedStatus =
    order.status == 'pending' ? 'accepted' : order.status;


    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: !isSaving,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            final subtotal = double.tryParse(
              subtotalController.text.trim().replaceAll(',', '.'),
            ) ??
                0.0;

            final deliveryFee = double.tryParse(
              deliveryFeeController.text.trim().replaceAll(',', '.'),
            ) ??
                0.0;

            final total = subtotal + deliveryFee;

            Future<void> save() async {
              final response = responseController.text.trim();

              if (response.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Veuillez saisir une réponse au client.'),
                  ),
                );
                return;
              }

              setLocalState(() => isSaving = true);

              try {
                await _orderService.updateOrderCommercialInfo(
                  orderId: order.id,
                  pharmacienResponse: response,
                  status: selectedStatus,
                  subtotal: subtotal,
                  deliveryFee: deliveryFee,
                  totalAmount: total,
                );

                if (!ctx.mounted) return;
                Navigator.pop(ctx);

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Informations enregistrées avec succès'),
                  ),
                );
              } catch (e) {
                setLocalState(() => isSaving = false);

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur enregistrement : $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }

            return Dialog(
              insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 460,
                  maxHeight: 760,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Réponse / Reçu',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          order.clientEmail,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          value: selectedStatus,
                          decoration: const InputDecoration(
                            labelText: 'Statut',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'accepted',
                              child: Text('Acceptée'),
                            ),
                            DropdownMenuItem(
                              value: 'rejected',
                              child: Text('Refusée'),
                            ),
                            DropdownMenuItem(
                              value: 'preparing',
                              child: Text('Préparation'),
                            ),
                            DropdownMenuItem(
                              value: 'out_for_delivery',
                              child: Text('En livraison'),
                            ),
                            DropdownMenuItem(
                              value: 'delivered',
                              child: Text('Livrée'),
                            ),
                          ],
                          onChanged: isSaving
                              ? null
                              : (value) {
                            if (value == null) return;
                            setLocalState(() {
                              selectedStatus = value;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: responseController,
                          enabled: !isSaving,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Réponse du pharmacien',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: subtotalController,
                          enabled: !isSaving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Montant médicaments',
                            border: OutlineInputBorder(),
                            hintText: 'Ex: 3500',
                          ),
                          onChanged: (_) => setLocalState(() {}),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: deliveryFeeController,
                          enabled: !isSaving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: order.deliveryRequested
                                ? 'Frais de livraison'
                                : 'Frais de livraison (laisser 0)',
                            border: const OutlineInputBorder(),
                            hintText: 'Ex: 1000',
                          ),
                          onChanged: (_) => setLocalState(() {}),
                        ),
                        const SizedBox(height: 12),
                        if (order.deliveryRequested) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F8FF),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFD6E4FF),
                              ),
                            ),
                            child: const Text(
                              'Le client choisira son mode de paiement après validation de la commande.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ] else ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F8FF),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFD6E4FF)),
                            ),
                            child: const Text(
                              'Le client choisit librement son mode de paiement.',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F8FF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFD6E4FF)),
                          ),
                          child: Text(
                            'Total à payer : ${total.toStringAsFixed(0)} F',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed:
                              isSaving ? null : () => Navigator.pop(ctx),
                              child: const Text('Annuler'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: isSaving ? null : save,
                              icon: isSaving
                                  ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Icon(Icons.save),
                              label: Text(
                                isSaving
                                    ? 'Enregistrement...'
                                    : 'Enregistrer',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatusChip(String status) {
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  List<PharmacyOrder> _applyFilter(List<PharmacyOrder> orders) {
    if (_selectedFilter == 'all') return orders;
    return orders.where((o) => o.status == _selectedFilter).toList();
  }

  Widget _buildFilterChoice(String value, String label) {
    final selected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          setState(() {
            _selectedFilter = value;
          });
        },
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, PharmacyOrder order) {
    final canMarkOutForDelivery =
        order.deliveryRequested &&
            order.paymentStatus == 'paid' &&
            (order.status == 'accepted' || order.status == 'preparing');
    final canMarkDelivered = order.status == 'out_for_delivery';

    final canConfirmCashPayment =
        order.paymentMethod == 'cash' &&
            order.paymentStatus == 'unpaid' &&
            (order.status == 'accepted' || order.status == 'preparing');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.pharmacyName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text('Client : ${order.clientEmail}'),
            Text('Adresse pharmacie : ${order.pharmacyAddress}'),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                const Text(
                  'Statut :',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                _buildStatusChip(order.status),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Message du client :',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(order.message.isEmpty ? '-' : order.message),
            const SizedBox(height: 10),
            if (order.deliveryRequested) ...[
              const Text(
                'Livraison :',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                order.deliveryAddress != null &&
                    order.deliveryAddress!.trim().isNotEmpty
                    ? order.deliveryAddress!
                    : 'Demandée (adresse non encore renseignée)',
              ),
              const SizedBox(height: 10),
            ] else ...[
              const Text(
                'Retrait sur place prévu.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
            ],
            if ((order.pharmacienResponse ?? '').trim().isNotEmpty) ...[
              const Text(
                'Réponse du pharmacien :',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F8FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFD6E4FF)),
                ),
                child: Text(order.pharmacienResponse!),
              ),
              const SizedBox(height: 10),
            ],
            if (order.subtotal > 0 || order.totalAmount > 0) ...[
              const Text(
                'Reçu / Montants :',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Montant médicaments : ${order.subtotal.toStringAsFixed(0)} F',
              ),
              Text(
                'Frais livraison : ${order.deliveryFee.toStringAsFixed(0)} F',
              ),
              Text('Total : ${order.totalAmount.toStringAsFixed(0)} F'),
              Text('Paiement : ${_paymentMethodLabel(order.paymentMethod)}'),
              Text(
                'Statut paiement : ${_paymentStatusLabel(order.paymentStatus)}',
              ),
              const SizedBox(height: 4),
              Text(
    'Modalité : paiement selon le choix du client (Orange Money, Wave ou Espèces).',
                style: const TextStyle(
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                const Icon(Icons.schedule, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _formatTimestamp(order.createdAt),
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showCommercialDialog(context, order),
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('Réponse / Reçu'),
                  ),
                ),
              ],
            ),

            if (canConfirmCashPayment) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _confirmSimpleAction(
                        context: context,
                        title: 'Paiement reçu',
                        message: 'Confirmer la réception du paiement ?',
                        onConfirm: () => _orderService.markAsPaid(order.id),
                        successMessage: 'Paiement confirmé avec succès',
                      ),
                      icon: const Icon(Icons.payments),
                      label: const Text('Paiement reçu'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (canMarkOutForDelivery) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _confirmSimpleAction(
                        context: context,
                        title: 'Mettre en livraison',
                        message:
                        'Voulez-vous marquer cette commande comme en livraison ?',
                        onConfirm: () =>
                            _orderService.markOutForDelivery(order.id),
                        successMessage:
                        'Commande mise en livraison avec succès',
                      ),
                      icon: const Icon(Icons.delivery_dining),
                      label: const Text('Mettre en livraison'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (canMarkDelivered) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _confirmSimpleAction(
                        context: context,
                        title: 'Marquer livrée',
                        message:
                        'Voulez-vous marquer cette commande comme livrée ?',
                        onConfirm: () => _orderService.markDelivered(order.id),
                        successMessage:
                        'Commande marquée comme livrée avec succès',
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Marquer livrée'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerHeader() {
    return UserAccountsDrawerHeader(
      decoration: const BoxDecoration(color: Colors.blue),
      accountName: Text(_profileLoading ? "Chargement..." : _drawerName),
      accountEmail: Text(
        _profileLoading
            ? ""
            : (_drawerPharmacyName.isNotEmpty
            ? '$_drawerEmail\n$_drawerPharmacyName'
            : _drawerEmail),
      ),
      currentAccountPicture: const CircleAvatar(
        backgroundColor: Colors.white,
        child: Icon(Icons.local_pharmacy, size: 40, color: Colors.blue),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _buildDrawerHeader(),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text("Profil"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/pharmacien-profile').then((_) {
                _loadDrawerProfile();
              });
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text("Déconnexion"),
            onTap: _logout,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Demandes reçues'),
      ),
      drawer: _buildDrawer(),
      body: FutureBuilder<String?>(
        future: _getPharmacyIdOfCurrentPharmacien(),
        builder: (context, pharmacySnapshot) {
          if (pharmacySnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (pharmacySnapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Erreur chargement pharmacie : ${pharmacySnapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final pharmacyId = pharmacySnapshot.data;

          if (pharmacyId == null || pharmacyId.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  "Aucune pharmacie n'est associée à ce compte pharmacien.",
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return StreamBuilder<List<PharmacyOrder>>(
            stream: _orderService.watchOrdersByPharmacy(pharmacyId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Erreur : ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final allOrders = snapshot.data ?? [];
              final pendingCount =
                  allOrders.where((o) => o.status == 'pending').length;
              final filteredOrders = _applyFilter(allOrders);

              return Column(
                children: [
                  Container(
                    margin: const EdgeInsets.all(12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF3FF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFB7D4FF)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.blue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Demandes reçues ($pendingCount en attente)",
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        _buildFilterChoice('all', 'Toutes'),
                        _buildFilterChoice('pending', 'En attente'),
                        _buildFilterChoice('accepted', 'Acceptées'),
                        _buildFilterChoice('rejected', 'Refusées'),
                        _buildFilterChoice('preparing', 'Préparation'),
                        _buildFilterChoice('out_for_delivery', 'En livraison'),
                        _buildFilterChoice('delivered', 'Livrées'),
                        _buildFilterChoice('completed', 'Terminées'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filteredOrders.isEmpty
                        ? const Center(
                      child: Text('Aucune commande pour ce filtre.'),
                    )
                        : ListView.builder(
                      itemCount: filteredOrders.length,
                      itemBuilder: (context, index) {
                        final order = filteredOrders[index];
                        return _buildOrderCard(context, order);
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}