import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:smart_pharma/services/auth_service.dart';
import 'package:smart_pharma/features/auth/screens/register_pharmacien_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  Future<Map<String, dynamic>> _loadStats() async {
    final orders = await _firestore.collection('orders').get();
    final users = await _firestore.collection('users').get();
    final pharmacies = await _firestore.collection('pharmacies').get();

    int pending = 0;
    int delivered = 0;
    int completed = 0;
    int rejected = 0;
    int pharmaciens = 0;
    int clients = 0;

    for (final o in orders.docs) {
      final s = (o.data()['status'] ?? '').toString();
      if (s == 'pending') pending++;
      if (s == 'delivered') delivered++;
      if (s == 'completed') completed++;
      if (s == 'rejected') rejected++;
    }

    for (final u in users.docs) {
      final role = (u.data()['role'] ?? '').toString();
      if (role == 'pharmacien') pharmaciens++;
      if (role == 'client') clients++;
    }

    return {
      'orders': orders.docs.length,
      'pending': pending,
      'delivered': delivered,
      'completed': completed,
      'rejected': rejected,
      'clients': clients,
      'pharmaciens': pharmaciens,
      'pharmacies': pharmacies.docs.length,
      'users': users.docs.length,
    };
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  void _openCreatePharmacien() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RegisterPharmacienScreen(),
      ),
    );
  }

  Future<void> _toggleUserStatus({
    required String userId,
    required bool currentStatus,
    required String roleLabel,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isActive': !currentStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !currentStatus
                ? 'Compte $roleLabel activé'
                : 'Compte $roleLabel désactivé',
          ),
        ),
      );
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur changement statut : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteUserProfile({
    required String userId,
    required String email,
    required String roleLabel,
  }) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le profil'),
        content: Text(
          'Voulez-vous supprimer le profil Firestore de $email ?\n\n'
              'Le compte Firebase Authentication ne sera pas supprimé automatiquement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _firestore.collection('users').doc(userId).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profil $roleLabel supprimé'),
        ),
      );
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur suppression : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _sendResetPasswordEmail(String email) async {
    try {
      await _authService.resetPassword(email);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Email de réinitialisation envoyé à $email'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur reset password : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildBarChart(Map stats) {
    final labels = ["Cmd", "Att", "Liv", "Term", "Cli", "Pharm"];
    final values = [
      stats['orders'] ?? 0,
      stats['pending'] ?? 0,
      stats['delivered'] ?? 0,
      stats['completed'] ?? 0,
      stats['clients'] ?? 0,
      stats['pharmaciens'] ?? 0,
    ];

    return SizedBox(
      height: 240,
      child: BarChart(
        BarChartData(
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  final i = value.toInt();
                  if (i < 0 || i >= labels.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      labels[i],
                      style: const TextStyle(fontSize: 11),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(values.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i].toDouble(),
                  width: 18,
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildPieChart(Map stats) {
    final total = (stats['orders'] ?? 0) == 0 ? 1 : stats['orders'];

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 24,
              sections: [
                _pie(stats['pending'] ?? 0, total, Colors.orange),
                _pie(stats['delivered'] ?? 0, total, Colors.blue),
                _pie(stats['completed'] ?? 0, total, Colors.green),
                _pie(stats['rejected'] ?? 0, total, Colors.red),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            _LegendItem("En attente", Colors.orange),
            _LegendItem("Livrées", Colors.blue),
            _LegendItem("Terminées", Colors.green),
            _LegendItem("Refusées", Colors.red),
          ],
        ),
      ],
    );
  }

  PieChartSectionData _pie(int value, int total, Color color) {
    return PieChartSectionData(
      value: value.toDouble(),
      color: color,
      title: "${((value / total) * 100).toStringAsFixed(0)}%",
      radius: 52,
      titleStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }

  Widget _buildStatsTab() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _loadStats(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final stats = snapshot.data!;

        return RefreshIndicator(
          onRefresh: () async => setState(() {}),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                "Tableau de bord",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildBarChart(stats),
              const SizedBox(height: 24),
              const Text(
                "Répartition des commandes",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              _buildPieChart(stats),
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  title: const Text("Pharmacies"),
                  trailing: Text(
                    "${stats['pharmacies'] ?? 0}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  title: const Text("Utilisateurs"),
                  trailing: Text(
                    "${stats['users'] ?? 0}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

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

  Widget _buildOrdersTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Text('Aucune commande disponible'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();
            final status = (data['status'] ?? '').toString();
            final pharmacyName = (data['pharmacyName'] ?? '').toString();
            final clientEmail = (data['clientEmail'] ?? '').toString();
            final message = (data['message'] ?? '').toString();

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pharmacyName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Client : $clientEmail'),
                    Text('Message : $message'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor(status).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _statusLabel(status),
                        style: TextStyle(
                          color: _statusColor(status),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPharmaciensTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('users')
          .where('role', isEqualTo: 'pharmacien')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        docs.sort((a, b) {
          final aName =
          '${a.data()['prenom'] ?? ''} ${a.data()['nom'] ?? ''}'.toLowerCase();
          final bName =
          '${b.data()['prenom'] ?? ''} ${b.data()['nom'] ?? ''}'.toLowerCase();
          return aName.compareTo(bName);
        });

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            ElevatedButton.icon(
              onPressed: _openCreatePharmacien,
              icon: const Icon(Icons.add),
              label: const Text("Créer un pharmacien"),
            ),
            const SizedBox(height: 10),
            if (docs.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Aucun pharmacien enregistré'),
                ),
              ),
            ...docs.map((doc) {
              final data = doc.data();
              final String fullName =
              '${data['prenom'] ?? ''} ${data['nom'] ?? ''}'.trim();
              final String email = (data['email'] ?? '').toString();
              final String pharmacyName =
              (data['pharmacyName'] ?? '').toString();
              final bool isActive = (data['isActive'] ?? true) == true;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: isActive
                        ? Colors.green.withOpacity(0.15)
                        : Colors.red.withOpacity(0.15),
                    child: Icon(
                      isActive ? Icons.verified_user : Icons.block,
                      color: isActive ? Colors.green : Colors.red,
                    ),
                  ),
                  title: Text(fullName.isEmpty ? 'Pharmacien' : fullName),
                  subtitle: Text(
                    pharmacyName.isEmpty ? email : '$email\n$pharmacyName',
                  ),
                  childrenPadding:
                  const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _toggleUserStatus(
                              userId: doc.id,
                              currentStatus: isActive,
                              roleLabel: 'pharmacien',
                            ),
                            icon: Icon(
                              isActive ? Icons.block : Icons.check_circle,
                            ),
                            label: Text(
                              isActive ? 'Désactiver' : 'Activer',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _sendResetPasswordEmail(email),
                            icon: const Icon(Icons.lock_reset),
                            label: const Text('Reset mot de passe'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _deleteUserProfile(
                              userId: doc.id,
                              email: email,
                              roleLabel: 'pharmacien',
                            ),
                            icon: const Icon(Icons.delete),
                            label: const Text('Supprimer profil'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildClientsTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('users')
          .where('role', isEqualTo: 'client')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        docs.sort((a, b) {
          final aName =
          '${a.data()['prenom'] ?? ''} ${a.data()['nom'] ?? ''}'.toLowerCase();
          final bName =
          '${b.data()['prenom'] ?? ''} ${b.data()['nom'] ?? ''}'.toLowerCase();
          return aName.compareTo(bName);
        });

        if (docs.isEmpty) {
          return const Center(
            child: Text('Aucun client enregistré'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final String fullName =
            '${data['prenom'] ?? ''} ${data['nom'] ?? ''}'.trim();
            final String email = (data['email'] ?? '').toString();
            final bool isActive = (data['isActive'] ?? true) == true;

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: isActive
                      ? Colors.green.withOpacity(0.15)
                      : Colors.red.withOpacity(0.15),
                  child: Icon(
                    isActive ? Icons.person : Icons.block,
                    color: isActive ? Colors.green : Colors.red,
                  ),
                ),
                title: Text(fullName.isEmpty ? 'Client' : fullName),
                subtitle: Text(email),
                childrenPadding:
                const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _toggleUserStatus(
                            userId: doc.id,
                            currentStatus: isActive,
                            roleLabel: 'client',
                          ),
                          icon: Icon(
                            isActive ? Icons.block : Icons.check_circle,
                          ),
                          label: Text(
                            isActive ? 'Désactiver' : 'Activer',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _sendResetPasswordEmail(email),
                          icon: const Icon(Icons.lock_reset),
                          label: const Text('Reset mot de passe'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _deleteUserProfile(
                            userId: doc.id,
                            email: email,
                            roleLabel: 'client',
                          ),
                          icon: const Icon(Icons.delete),
                          label: const Text('Supprimer profil'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: "Stats"),
            Tab(text: "Commandes"),
            Tab(text: "Pharmaciens"),
            Tab(text: "Clients"),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStatsTab(),
          _buildOrdersTab(),
          _buildPharmaciensTab(),
          _buildClientsTab(),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String text;
  final Color color;

  const _LegendItem(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(text),
      ],
    );
  }
}