import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';
import '../../models/vehicle_model.dart';
import '../../widgets/mode_switcher.dart';
import 'profil_screen.dart';
import 'historique_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  List<VehicleModel> _vehicles = [];
  List<dynamic> _activeSessions = [];
  List<dynamic> _urgentReminders = [];
  List<dynamic> _pendingRepairs = [];
  bool _loading = true;
  Map<String, dynamic>? _user;
  int _totalRepairs = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      _user = await AuthService.getUser();
      final vehiclesData = await ApiService.get('/vehicles');
      final sessionsData = await ApiService.get('/sessions');
      final remindersData = await ApiService.get('/reminders/urgent');
      final pendingData = await ApiService.get('/repairs/pending');

      final vehicles = (vehiclesData as List).map((v) => VehicleModel.fromJson(v)).toList();

      int totalRepairs = 0;
      for (final vehicle in vehicles) {
        try {
          final repairs = await ApiService.get('/vehicles/${vehicle.id}/repairs');
          totalRepairs += (repairs as List).length;
        } catch (e) {}
      }

      setState(() {
        _vehicles = vehicles;
        _totalRepairs = totalRepairs;
        _activeSessions = (sessionsData as List)
            .where((s) => s['status'] == 'ACTIVE' || s['status'] == 'PENDING')
            .toList();
        _urgentReminders = remindersData as List;
        _pendingRepairs = pendingData as List;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _revokeSession(String sessionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ejecter le garagiste ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ejecter', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      await ApiService.post('/sessions/$sessionId/revoke');
      _loadData();
    }
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EF),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE8782A)))
          : IndexedStack(
              index: _currentIndex,
              children: [
                _buildHome(),
                _buildVehicles(),
                _buildHistorique(),
                _buildProfil(),
              ],
            ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (i) {
        setState(() => _currentIndex = i);
        if (i == 0) _loadData();
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: const Color(0xFFE8782A),
      unselectedItemColor: Colors.grey,
      backgroundColor: Colors.white,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Accueil'),
        BottomNavigationBarItem(icon: Icon(Icons.directions_car_rounded), label: 'Vehicules'),
        BottomNavigationBarItem(icon: Icon(Icons.history_rounded), label: 'Historique'),
        BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
      ],
    );
  }

  Widget _buildHome() {
    return RefreshIndicator(
      onRefresh: _loadData,
      color: const Color(0xFFE8782A),
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 160,
            pinned: true,
            backgroundColor: const Color(0xFF0A0F1A),
            actions: [
              ModeSwitcher(onModeChanged: () => setState(() {})),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _logout,
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8782A).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE8782A).withOpacity(0.4)),
                  ),
                  child: Center(
                    child: Text(
                      _user?['full_name']?.substring(0, 1).toUpperCase() ?? 'U',
                      style: const TextStyle(color: Color(0xFFE8782A), fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: const Color(0xFF0A0F1A),
                padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Text('Bonjour', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    Text(_user?['full_name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    _buildStatCard('Vehicules', _vehicles.length.toString(), Colors.black),
                    const SizedBox(width: 10),
                    _buildStatCard('Interventions', _totalRepairs.toString(), Colors.black),
                    const SizedBox(width: 10),
                    _buildStatCard('Rappels', _urgentReminders.length.toString(), const Color(0xFFE8782A)),
                  ],
                ),
                const SizedBox(height: 16),

                if (_activeSessions.isNotEmpty) ...[
                  Row(children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.green)),
                    const SizedBox(width: 8),
                    const Text('Connexions en cours', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ]),
                  const SizedBox(height: 8),
                  ..._activeSessions.map((s) => _buildSessionCard(s)),
                  const SizedBox(height: 16),
                ],

                if (_pendingRepairs.isNotEmpty) ...[
                  GestureDetector(
                    onTap: () => context.push('/repairs/pending').then((_) => _loadData()),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE8782A).withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(color: const Color(0xFFE8782A).withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                            child: const Center(child: Icon(Icons.pending_actions, color: Color(0xFFE8782A))),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${_pendingRepairs.length} intervention(s) a valider', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                const Text('Appuyez pour voir et valider', style: TextStyle(color: Colors.grey, fontSize: 12)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: Color(0xFFE8782A)),
                        ],
                      ),
                    ),
                  ),
                ],

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Mes vehicules', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    GestureDetector(
                      onTap: () => context.push('/vehicles/add').then((_) => _loadData()),
                      child: const Text('+ Ajouter', style: TextStyle(color: Color(0xFFE8782A), fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (_vehicles.isEmpty)
                  _buildEmptyVehicles()
                else
                  ..._vehicles.map((v) => _buildVehicleCard(v)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: valueColor)),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(Map<String, dynamic> session) {
    final mechanicName = session['mechanic']?['full_name'] ?? 'Mecanicien';
    final vehicleName = '${session['vehicle']?['brand'] ?? ''} ${session['vehicle']?['model'] ?? ''}';
    final status = session['status'] == 'ACTIVE' ? 'En cours' : 'En attente';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: const Color(0xFFE8782A).withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.build, color: Color(0xFFE8782A), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mechanicName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                Text('$vehicleName - $status', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _revokeSession(session['id']),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: const Text('Ejecter', style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleCard(VehicleModel vehicle) {
    return GestureDetector(
      onTap: () => context.push('/vehicles/${vehicle.id}').then((_) => _loadData()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.black.withOpacity(0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${vehicle.brand} ${vehicle.model}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('${vehicle.year} - ${vehicle.plateNumber ?? 'Sans plaque'}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(8)),
                  child: Text('Bon etat', style: TextStyle(color: Colors.green[700], fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _buildVehicleStat('Kilometrage', '${vehicle.currentMileage} km'),
                const SizedBox(width: 8),
                _buildVehicleStat('Interventions', vehicle.repairs.length.toString()),
                const SizedBox(width: 8),
                _buildVehicleStat('Couleur', vehicle.color ?? '-'),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/vehicles/${vehicle.id}').then((_) => _loadData()),
                icon: const Icon(Icons.qr_code, size: 16),
                label: const Text("Generer un code d'acces"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE8782A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleStat(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFF7F6F2), borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyVehicles() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(color: const Color(0xFFE8782A).withOpacity(0.1), borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.directions_car, color: Color(0xFFE8782A), size: 32),
          ),
          const SizedBox(height: 16),
          const Text('Aucun vehicule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('Ajoutez votre premier vehicule', style: TextStyle(color: Colors.grey, fontSize: 14)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => context.push('/vehicles/add').then((_) => _loadData()),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE8782A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Ajouter un vehicule'),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicles() {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EF),
      appBar: AppBar(
        title: const Text('Mes vehicules'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/vehicles/add').then((_) => _loadData()),
          ),
        ],
      ),
      body: _vehicles.isEmpty
          ? Padding(padding: const EdgeInsets.all(16), child: _buildEmptyVehicles())
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _vehicles.length,
              itemBuilder: (ctx, i) => _buildVehicleCard(_vehicles[i]),
            ),
    );
  }

  Widget _buildHistorique() => const HistoriqueScreen(showAppBar: false);

  Widget _buildProfil() => const ProfilScreen();
}
