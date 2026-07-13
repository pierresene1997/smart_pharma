import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:smart_pharma/core/models/pharmacy.dart';
import 'package:smart_pharma/core/services/location_service.dart';
import 'package:smart_pharma/core/services/pharmacy_excel_service.dart';
import 'package:smart_pharma/core/services/routing_service.dart';
import 'package:smart_pharma/core/services/user_profile_service.dart';

import 'package:smart_pharma/screens/client_orders_screen.dart';
import 'package:smart_pharma/screens/pharmacy_details_screen.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();

  bool _isLoading = true;
  bool _isLocating = false;
  bool _isRouting = false;

  bool _mapReady = false;
  LatLng? _pendingCenter;
  double? _pendingZoom;

  List<Pharmacy> _pharmacies = [];
  LatLng _userPosition = const LatLng(14.7167, -17.4677);

  bool _showPharmacyMarkers = false;
  List<LatLng> _routePoints = [];
  Pharmacy? _selectedPharmacy;

  bool _profileLoading = true;
  String _drawerName = "Client";
  String _drawerEmail = "";

  @override
  void initState() {
    super.initState();
    _init();
    _loadDrawerProfile();
  }

  Future<void> _loadDrawerProfile() async {
    try {
      final data = await UserProfileService.getCurrentUserProfile();
      if (!mounted) return;

      setState(() {
        _drawerName = UserProfileService.buildFullName(data);
        _drawerEmail = UserProfileService.getEmail(data);
        _profileLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _drawerName = FirebaseAuth.instance.currentUser?.displayName ?? "Client";
        _drawerEmail = FirebaseAuth.instance.currentUser?.email ?? "";
        _profileLoading = false;
      });
    }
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

  void _showNoInternet() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Aucune connexion internet"),
        backgroundColor: Colors.black,
      ),
    );
  }

  bool _isNetworkError(Object e) {
    final s = e.toString().toLowerCase();
    return s.contains("pas de connexion internet") ||
        s.contains("network is unreachable") ||
        s.contains("socketexception") ||
        s.contains("clientexception") ||
        s.contains("timeout") ||
        s.contains("errno = 101");
  }

  void _safeMove(LatLng center, double zoom) {
    if (_mapReady) {
      _mapController.move(center, zoom);
    } else {
      _pendingCenter = center;
      _pendingZoom = zoom;
    }
  }

  void _flushPendingMove() {
    if (!_mapReady) return;
    if (_pendingCenter != null && _pendingZoom != null) {
      final c = _pendingCenter!;
      final z = _pendingZoom!;
      _pendingCenter = null;
      _pendingZoom = null;
      _mapController.move(c, z);
    }
  }

  void _fitRouteOnMap(List<LatLng> route, Pharmacy pharmacy) {
    if (!_mapReady) return;

    final points = <LatLng>[
      _userPosition,
      LatLng(pharmacy.latitude, pharmacy.longitude),
      ...route,
    ];

    if (points.isEmpty) return;

    final bounds = LatLngBounds.fromPoints(points);

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(85),
      ),
    );
  }

  Future<void> _init() async {
    setState(() {
      _isLoading = true;
      _isLocating = true;
    });

    final pos = await _locationService.getCurrentLocation(
      allowFallback: true,
      openSettingsIfDisabled: false,
    );

    if (pos != null) {
      _userPosition = LatLng(pos.latitude, pos.longitude);
    }

    await _loadPharmacies(centerMap: true);

    if (!mounted) return;
    setState(() => _isLocating = false);
  }

  Future<void> _loadPharmacies({bool centerMap = false}) async {
    try {
      final data = await PharmacyExcelService.loadPharmacies(_userPosition);

      if (!mounted) return;
      setState(() {
        _pharmacies = data;
        _isLoading = false;
      });

      if (centerMap) {
        _safeMove(_userPosition, 13);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError("Erreur chargement pharmacies");
    }
  }

  Future<void> _goToMyPosition() async {
    setState(() {
      _isLocating = true;
      _routePoints = [];
      _selectedPharmacy = null;
      _showPharmacyMarkers = false;
    });

    final pos = await _locationService.getCurrentLocation(
      allowFallback: false,
      openSettingsIfDisabled: true,
    );

    if (!mounted) return;

    if (pos == null) {
      setState(() => _isLocating = false);
      _showInfo("Active la localisation et autorise la permission.");
      return;
    }

    setState(() {
      _userPosition = LatLng(pos.latitude, pos.longitude);
    });

    _safeMove(_userPosition, 15);
    await _loadPharmacies(centerMap: false);

    if (!mounted) return;
    setState(() => _isLocating = false);
  }

  Future<void> _goToPharmacyWithRoute(Pharmacy p) async {
    setState(() {
      _selectedPharmacy = p;
      _showPharmacyMarkers = false;
      _isRouting = true;
      _routePoints = [];
    });

    final dest = LatLng(p.latitude, p.longitude);

    try {
      final route = await RoutingService.getRoute(
        from: _userPosition,
        to: dest,
      );

      if (!mounted) return;
      setState(() {
        _routePoints = route;
        _isRouting = false;
      });

      if (route.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Itinéraire introuvable"),
            backgroundColor: Colors.black,
          ),
        );
        _safeMove(dest, 14);
      } else {
        _fitRouteOnMap(route, p);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isRouting = false);

      if (_isNetworkError(e)) {
        _showNoInternet();
      } else {
        _showError("Erreur itinéraire");
      }
    }
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    } catch (_) {
      _showError("Erreur déconnexion");
    }
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[
      Marker(
        point: _userPosition,
        width: 50,
        height: 50,
        child: const Icon(Icons.location_on, color: Colors.blue, size: 44),
      ),
    ];

    if (_selectedPharmacy != null) {
      markers.add(
        Marker(
          point: LatLng(
            _selectedPharmacy!.latitude,
            _selectedPharmacy!.longitude,
          ),
          width: 52,
          height: 52,
          child: const Icon(
            Icons.location_on,
            color: Colors.deepOrange,
            size: 46,
          ),
        ),
      );
    }

    if (_showPharmacyMarkers) {
      for (final p in _pharmacies) {
        markers.add(
          Marker(
            point: LatLng(p.latitude, p.longitude),
            width: 48,
            height: 48,
            child: const Icon(Icons.location_on, color: Colors.red, size: 42),
          ),
        );
      }
    }

    return markers;
  }

  List<Polyline> _buildPolylines() {
    if (_routePoints.isEmpty) return [];
    return [
      Polyline(
        points: _routePoints,
        strokeWidth: 5,
        color: Colors.blueAccent,
      ),
    ];
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Colors.blue),
            accountName: Text(_profileLoading ? "Chargement..." : _drawerName),
            accountEmail: Text(_profileLoading ? "" : _drawerEmail),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, size: 40, color: Colors.blue),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text("Profil"),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/client-profile').then((_) {
                _loadDrawerProfile();
              });
            },
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text("Historique des commandes"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClientOrdersScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text("Déconnexion"),
            onTap: () {
              Navigator.pop(context);
              _logout();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    return SizedBox(
      height: 280,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _userPosition,
              initialZoom: 13,
              onMapReady: () {
                setState(() => _mapReady = true);
                _flushPendingMove();
              },
            ),
            children: [
              TileLayer(
                urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                userAgentPackageName: "com.example.smart_pharma",
              ),
              PolylineLayer(polylines: _buildPolylines()),
              MarkerLayer(markers: _buildMarkers()),
            ],
          ),
          if (_isRouting)
            Positioned(
              left: 12,
              right: 12,
              top: 12,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: const [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 10),
                      Expanded(child: Text("Calcul de l'itinéraire...")),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(
        color: Color(0xFFEAF3FF),
        borderRadius: BorderRadius.all(Radius.circular(8)),
        border: Border.fromBorderSide(
          BorderSide(color: Color(0xFFB7D4FF)),
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              "Touchez une pharmacie pour voir les détails ou faire une demande.",
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPharmacyList() {
    if (_pharmacies.isEmpty) {
      return const Center(child: Text("Aucune pharmacie trouvée"));
    }

    return ListView.builder(
      itemCount: _pharmacies.length,
      itemBuilder: (context, index) {
        final p = _pharmacies[index];
        final isGarde = p.gardeType.toLowerCase().contains("garde");

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            final Pharmacy? selectedForRoute = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PharmacyDetailsScreen(pharmacy: p),
              ),
            );

            if (selectedForRoute != null && !_isRouting) {
              _goToPharmacyWithRoute(selectedForRoute);
            }
          },
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text("Adresse : ${p.address}"),
                  Text("Téléphone : ${p.phone}"),
                  Text("Horaires : ${p.horaires}"),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isGarde ? Colors.redAccent : Colors.green,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isGarde ? "Pharmacie de garde" : "Pharmacie normale",
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Distance : ${p.distance.toStringAsFixed(2)} km",
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      ElevatedButton.icon(
                        onPressed: _isRouting
                            ? null
                            : () => _goToPharmacyWithRoute(p),
                        icon: const Icon(Icons.directions),
                        label: const Text("Itinéraire"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pharmacies les plus proches"),
        centerTitle: true,
      ),
      drawer: _buildDrawer(),
      floatingActionButton: FloatingActionButton(
        onPressed: _isLocating ? null : _goToMyPosition,
        child: _isLocating
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
            : const Icon(Icons.my_location),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          _buildMapSection(),
          const SizedBox(height: 10),
          const Text(
            "Pharmacies les plus proches",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          _buildInfoBanner(),
          const SizedBox(height: 8),
          Expanded(child: _buildPharmacyList()),
        ],
      ),
    );
  }
}