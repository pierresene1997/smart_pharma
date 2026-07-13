import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:smart_pharma/core/models/pharmacy_order.dart';
import 'package:smart_pharma/core/services/order_service.dart';

class ClientOrdersScreen extends StatelessWidget {
  ClientOrdersScreen({super.key});

  final OrderService _orderService = OrderService();

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'preparing':
        return Colors.blue;
      case 'out_for_delivery':
        return Colors.deepPurple;
      case 'delivered':
        return Colors.teal;
      case 'completed':
        return Colors.black87;
      case 'pending':
      default:
        return Colors.orange;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return 'Acceptée';
      case 'rejected':
        return 'Rejetée';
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
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _showDeliveryAddressDialog(
      BuildContext context,
      PharmacyOrder order,
      ) async {
    final controller = TextEditingController(
      text: (order.deliveryAddress ?? '').trim(),
    );
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: !isSaving,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
            Future<void> save() async {
              final address = controller.text.trim();

              if (address.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text("Veuillez saisir l'adresse de livraison."),
                  ),
                );
                return;
              }

              setLocalState(() => isSaving = true);

              try {
                await _orderService.requestDelivery(
                  orderId: order.id,
                  deliveryAddress: address,
                );

                if (!ctx.mounted) return;
                Navigator.pop(ctx);

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Livraison demandée avec succès'),
                  ),
                );
              } catch (e) {
                setLocalState(() => isSaving = false);

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur demande livraison : $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }

            return AlertDialog(
              title: const Text('Demander une livraison'),
              content: TextField(
                controller: controller,
                enabled: !isSaving,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Adresse de livraison',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                  hintText: 'Ex: Liberté 6, villa 24, Dakar',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text('Annuler'),
                ),
                ElevatedButton.icon(
                  onPressed: isSaving ? null : save,
                  icon: isSaving
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Icon(Icons.delivery_dining),
                  label: Text(isSaving ? 'Envoi...' : 'Valider'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeliveryReceived(
      BuildContext context,
      PharmacyOrder order,
      ) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmation'),
        content: const Text(
          'Confirmez-vous avoir bien reçu les médicaments ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Non'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Oui'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _orderService.confirmDeliveryReceived(order.id);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Livraison confirmée avec succès'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur confirmation livraison : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _payOrder(
      BuildContext context,
      PharmacyOrder order,
      ) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Paiement'),
        content: Text(
          'Confirmer le paiement de ${order.totalAmount.toStringAsFixed(0)} F ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Payer'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _orderService.markAsPaid(order.id);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paiement effectué avec succès'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur paiement : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildResponseBox(String? response) {
    final hasResponse = response != null && response.trim().isNotEmpty;

    if (!hasResponse) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFFE082)),
        ),
        child: const Text(
          "Aucune réponse du pharmacien pour le moment.",
          style: TextStyle(color: Colors.black87),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F8E9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFC5E1A5)),
      ),
      child: Text(
        response!,
        style: const TextStyle(color: Colors.black87),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes commandes'),
      ),
      body: user == null
          ? const Center(
        child: Text('Vous devez être connecté pour voir vos commandes.'),
      )
          : StreamBuilder<List<PharmacyOrder>>(
        stream: _orderService.watchOrdersByClient(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Erreur: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final orders = snapshot.data ?? [];

          if (orders.isEmpty) {
            return const Center(
              child: Text("Aucune commande pour le moment."),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final o = orders[index];
              final color = _statusColor(o.status);
              final canRequestDelivery =
                  !o.deliveryRequested &&
                      o.paymentStatus == 'paid' &&
                      (o.status == 'accepted' || o.status == 'preparing');
              final canConfirmDelivery =
                  o.status == 'delivered' && !o.clientConfirmedDelivery;

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              o.pharmacyName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.15),
                              border: Border.all(color: color),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _statusLabel(o.status),
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        o.pharmacyAddress,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Votre message :',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(o.message.isEmpty ? '-' : o.message),
                      const SizedBox(height: 12),
                      const Text(
                        'Réponse du pharmacien :',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      _buildResponseBox(o.pharmacienResponse),
                      const SizedBox(height: 12),
                      if (o.subtotal > 0 || o.totalAmount > 0) ...[
                        const Text(
                          'Reçu / Montants :',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                          const SizedBox(height: 6),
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Montant médicaments : ${o.subtotal.toStringAsFixed(0)} F',
                                ),
                                Text(
                                  'Frais livraison : ${o.deliveryFee.toStringAsFixed(0)} F',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Total : ${o.totalAmount.toStringAsFixed(0)} F',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Paiement : ${_paymentMethodLabel(o.paymentMethod)}',
                                ),
                                Text(
                                  'Statut paiement : ${_paymentStatusLabel(o.paymentStatus)}',
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Modalité : paiement selon le choix effectué lors de la commande.',
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (o.deliveryRequested ||
                            canRequestDelivery ||
                            canConfirmDelivery) ...[
                          const Text(
                            'Livraison :',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9F9F9),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFE0E0E0),
                              ),
                            ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.deliveryRequested
                                    ? 'Livraison demandée'
                                    : 'Aucune livraison demandée',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if ((o.deliveryAddress ?? '')
                                  .trim()
                                  .isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text('Adresse : ${o.deliveryAddress}'),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                'Statut actuel : ${_statusLabel(o.status)}',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (canRequestDelivery) ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                _showDeliveryAddressDialog(context, o),
                            icon: const Icon(Icons.delivery_dining),
                            label: const Text('Se faire livrer'),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (
                      o.paymentStatus == 'unpaid' &&
                          o.paymentMethod != 'cash' &&
                          (o.status == 'accepted' ||
                              o.status == 'preparing')
                      ) ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _payOrder(context, o),
                            icon: const Icon(Icons.payment),
                            label: const Text('Payer'),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (canConfirmDelivery) ...[
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                _confirmDeliveryReceived(context, o),
                            icon: const Icon(Icons.check_circle),
                            label: const Text('Livraison reçue'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              foregroundColor: Colors.white,
                            ),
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
                              'Créée le : ${_formatTimestamp(o.createdAt)}',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (o.updatedAt != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.update, size: 16),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Mise à jour : ${_formatTimestamp(o.updatedAt)}',
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (o.confirmedAt != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.verified, size: 16),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Confirmation client : ${_formatTimestamp(o.confirmedAt)}',
                                style: TextStyle(
                                  color: Colors.grey.shade700,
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
            },
          );
        },
      ),
    );
  }
}