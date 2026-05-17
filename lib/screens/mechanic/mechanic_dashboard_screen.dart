import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';
import '../../widgets/mode_switcher.dart';
import 'qr_scanner_screen.dart';

class MechanicDashboardScreen extends StatefulWidget {
  const MechanicDashboardScreen({super.key});

  @override
  State<MechanicDashboardScreen> createState() => _MechanicDashboardScreenState();
}

class _MechanicDashboardScreenState extends State<MechanicDashboardScreen> {
  final _codeController = TextEditingController();
  final _descController = TextEditingController();
  final _mileageController = TextEditingController();
  final _partsController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  Map<String, dynamic>? _user;
  Map<String, dynamic>? _session;
  Map<String, dynamic>? _vehicle;
  List<dynamic> _repairs = [];
  List<dynamic> _myRecentRepairs = [];
  bool _loading = false;
  bool _sessionRevoked = false;
  String _error = '';
  bool _showRepairForm = false;
  int _currentIndex = 0;
  String _repairDate = DateTime.now().toIso8601String().split('T')[0];
  bool _savingProfile = false;
  String _profileSuccess = '';
  String _profileError = '';

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    _user = await AuthService.getUser();
    _nameController.text = _user?['full_name'] ?? '';
    _phoneController.text = _user?['phone'] ?? '';
    await _loadMyRepairs();
    if (mounted) setState(() {});
  }

  Future<void> _loadMyRepairs() async {
    try {
      final repairs = await ApiService.get('/repairs/my-repairs');
      if (mounted) setState(() => _myRecentRepairs = repairs as List);
    } catch (e) {
      // ignore
    }
  }

  Future<void> _claimSession() async {
    if (_codeController.text.length < 6) return;
    setState(() { _loading = true; _error = ''; });
    try {
      final response = await ApiService.post('/sessions/claim', data: {
        'share_code': _codeController.text.toUpperCase(),
      });
      final vehicleId = response['vehicle']['id'];
      final repairs = await ApiService.get('/vehicles/$vehicleId/repairs');
      setState(() {
        _session = response['session'];
        _vehicle = response['vehicle'];
        _repairs = repairs;
        _sessionRevoked = false;
      });
    } catch (e) {
      setState(() { _error = 'Code invalide ou expire'; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  Future<void> _submitRepair() async {
    setState(() { _loading = true; _error = ''; });
    try {
      final parts = _partsController.text.isNotEmpty
          ? _partsController.text.split(',').map((p) => {'name': p.trim()}).toList()
          : [];

      final repair = await ApiService.post('/repairs', data: {
        'vehicle_id': _vehicle!['id'],
        'share_session_id': _session!['id'],
        'mileage_at_repair': int.parse(_mileageController.text),
        'description': _descController.text,
        'repair_date': _repairDate,
        'parts_replaced': parts,
      });

      await ApiService.post('/repairs/${repair['id']}/submit');
      final updatedRepairs = await ApiService.get('/vehicles/${_vehicle!['id']}/repairs');
      await _loadMyRepairs();

      setState(() {
        _repairs = updatedRepairs;
        _showRepairForm = false;
        _descController.clear();
        _mileageController.clear();
        _partsController.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Intervention soumise pour validation !'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      setState(() { _error = 'Erreur. Verifiez le kilometrage.'; });
    } finally {
      setState(() { _loading = false; });
    }

    // Apres submit, recharger le vehicule
final updatedVehicle = await ApiService.get('/vehicles/${_vehicle!['id']}');
setState(() {
  _vehicle = updatedVehicle;
});
  }

  Future<void> _endSession() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terminer la session ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Terminer', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      try { await ApiService.post('/sessions/${_session!['id']}/end'); } catch (e) {}
      await _loadMyRepairs();
      setState(() {
        _session = null;
        _vehicle = null;
        _repairs = [];
        _codeController.clear();
        _showRepairForm = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() { _savingProfile = true; _profileSuccess = ''; _profileError = ''; });
    try {
      final response = await ApiService.put('/auth/profile', data: {
        'full_name': _nameController.text,
        'phone': _phoneController.text,
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user', jsonEncode(response));
      setState(() {
        _user = response;
        _profileSuccess = 'Profil mis a jour !';
      });
    } catch (e) {
      setState(() { _profileError = 'Erreur lors de la mise a jour'; });
    } finally {
      setState(() => _savingProfile = false);
    }
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111827),
      body: IndexedStack(
        index: _currentIndex,
        children: [_buildHome(), _buildProfil()],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        backgroundColor: const Color(0xFF0D1520),
        selectedItemColor: const Color(0xFFE8782A),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Accueil'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Color(0xFF111827),
        border: Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          RichText(
            text: const TextSpan(
              children: [
                TextSpan(text: 'Meca', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                TextSpan(text: 'Book', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFE8782A))),
                TextSpan(text: ' Garagiste', style: TextStyle(fontSize: 13, color: Colors.grey)),
              ],
            ),
          ),
          const Spacer(),
          ModeSwitcher(onModeChanged: () { setState(() {}); context.go('/'); }),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE8782A).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE8782A).withOpacity(0.3)),
            ),
            child: Text(_user?['full_name'] ?? '', style: const TextStyle(color: Color(0xFFE8782A), fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _logout,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red.withOpacity(0.3))),
              child: const Icon(Icons.logout, color: Colors.red, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHome() {
  return SafeArea(
    child: Column(
      children: [
        _buildHeader(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              await _loadMyRepairs();
              if (_session != null) {
                try {
                  final session = await ApiService.get('/sessions/${_session!['id']}');
                  if (session['status'] == 'REVOKED' || session['status'] == 'EXPIRED' || session['status'] == 'COMPLETED') {
                    setState(() {
                      _sessionRevoked = true;
                      _session = null;
                      _vehicle = null;
                      _repairs = [];
                    });
                    return;
                  }
                  final updatedRepairs = await ApiService.get('/vehicles/${_vehicle!['id']}/repairs');
                  final updatedVehicle = await ApiService.get('/vehicles/${_vehicle!['id']}');
                  setState(() {
                    _repairs = updatedRepairs;
                    _vehicle = updatedVehicle;
                  });
                } catch (e) {}
              }
            },
            color: const Color(0xFFE8782A),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (_sessionRevoked) _buildRevokedMessage(),
                  if (_session == null && !_sessionRevoked) _buildCodeInput(),
                  if (_session != null && !_showRepairForm) _buildActiveSession(),
                  if (_session != null && _showRepairForm) _buildRepairForm(),
                ],
              ),
            ),
          ),
        ),
        ],
      ),
    );
  }

  Widget _buildRevokedMessage() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.withOpacity(0.3))),
      child: Column(
        children: [
          const Icon(Icons.block, color: Colors.red, size: 32),
          const SizedBox(height: 8),
          const Text('Session terminee', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          const Text('Le proprietaire a mis fin a votre acces.', style: TextStyle(color: Colors.grey, fontSize: 13), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => setState(() => _sessionRevoked = false),
            child: const Text('Saisir un nouveau code', style: TextStyle(color: Color(0xFFE8782A))),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('CODE CLIENT', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 2)),
        const SizedBox(height: 10),
        if (_error.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red.withOpacity(0.3))),
            child: Text(_error, style: const TextStyle(color: Colors.red, fontSize: 13)),
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _codeController,
                textAlign: TextAlign.center,
                maxLength: 6,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 8),
                decoration: InputDecoration(
                  hintText: 'X7B9K2',
                  hintStyle: TextStyle(color: Colors.grey[700], fontSize: 28, letterSpacing: 8),
                  counterText: '',
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(0.15))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8782A))),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () async {
                final result = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const QrScannerScreen()));
                if (result != null) { _codeController.text = result; _claimSession(); }
              },
              child: Container(
                width: 52, height: 52,
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.15))),
                child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 24),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _loading ? null : _claimSession,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE8782A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('OK', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text('Demandez le code au proprietaire', style: TextStyle(color: Colors.grey, fontSize: 12), textAlign: TextAlign.center),
        const SizedBox(height: 32),
        const Text('MES INTERVENTIONS RECENTES', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 2)),
        const SizedBox(height: 10),
        if (_myRecentRepairs.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.08))),
            child: const Center(child: Text('Aucune intervention recente', style: TextStyle(color: Colors.grey))),
          )
        else
          Column(
            children: _myRecentRepairs.take(5).map((r) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.05))),
              child: Row(
                children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: r['status'] == 'VALIDATED' ? Colors.green : const Color(0xFFE8782A))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r['description'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                        Text('${r['vehicle']?['brand']} ${r['vehicle']?['model']} - ${r['status'] == 'VALIDATED' ? 'Validee' : 'En attente'}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                      ],
                    ),
                  ),
                  Text('${r['mileage_at_repair']} km', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            )).toList(),
          ),
      ],
    );
  }

  Widget _buildActiveSession() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.08))),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Session en cours', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.15), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.green.withOpacity(0.4))),
                        child: Row(children: [
                          Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.green)),
                          const SizedBox(width: 4),
                          const Text('En direct', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _endSession,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.red.withOpacity(0.3))),
                          child: const Text('Terminer', style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                      ),

                      GestureDetector(
  onTap: () async {
    try {
      final session = await ApiService.get('/sessions/${_session!['id']}');
      if (session['status'] == 'REVOKED' || session['status'] == 'EXPIRED') {
        setState(() {
          _sessionRevoked = true;
          _session = null;
          _vehicle = null;
          _repairs = [];
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session toujours active')),
        );
      }
    } catch (e) {}
  },
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.08),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.white.withOpacity(0.15)),
    ),
    child: const Icon(Icons.refresh, color: Colors.white, size: 16),
  ),
),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(width: 44, height: 44, decoration: BoxDecoration(color: const Color(0xFFE8782A).withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.directions_car, color: Color(0xFFE8782A))),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_vehicle?['brand']} ${_vehicle?['model']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                      Text('${_vehicle?['year']} - ${_vehicle?['current_mileage']} km', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    const Icon(Icons.history, color: Color(0xFFE8782A), size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${_repairs.length} intervention(s)', style: const TextStyle(color: Colors.grey, fontSize: 12))),
                    Text(_repairs.isNotEmpty ? 'Dernier: ${_repairs[0]['mileage_at_repair']} km' : 'Premiere visite', style: const TextStyle(color: Color(0xFFE8782A), fontSize: 11, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_repairs.isNotEmpty) ...[
          const Align(alignment: Alignment.centerLeft, child: Text('HISTORIQUE VEHICULE', style: TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 2))),
          const SizedBox(height: 10),
          Column(
            children: _repairs.take(5).map((r) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.05))),
              child: Row(
                children: [
                  Container(width: 8, height: 8, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFE8782A))),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r['description'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                    Text(r['repair_date']?.toString().substring(0, 10) ?? '', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  ])),
                  Text('${r['mileage_at_repair']} km', style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            )).toList(),
          ),
          const SizedBox(height: 14),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _showRepairForm = true),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Creer une intervention', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE8782A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          ),
        ),
      ],
    );
  }

  Widget _buildRepairForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => setState(() => _showRepairForm = false),
              child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white.withOpacity(0.1))), child: const Icon(Icons.arrow_back, color: Colors.white, size: 18)),
            ),
            const SizedBox(width: 12),
            const Text('Nouvelle intervention', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        const SizedBox(height: 16),
        if (_error.isNotEmpty)
          Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Text(_error, style: const TextStyle(color: Colors.red, fontSize: 13))),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.08))),
          child: Column(
            children: [
              _buildDarkField('Description *', _descController, 'Vidange + filtre'),
              const SizedBox(height: 14),
              _buildDarkField('Kilometrage * (min: ${_vehicle?['current_mileage']} km)', _mileageController, '${_vehicle?['current_mileage']}', type: TextInputType.number),
              const SizedBox(height: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Date *', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime.now());
                      if (picked != null) setState(() => _repairDate = picked.toIso8601String().split('T')[0]);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.1))),
                      child: Row(children: [Text(_repairDate, style: const TextStyle(color: Colors.white)), const Spacer(), const Icon(Icons.calendar_today, color: Colors.grey, size: 16)]),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildDarkField('Pieces remplacees (virgules)', _partsController, 'Huile 5W40, Filtre'),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submitRepair,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE8782A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Soumettre pour validation', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfil() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(color: const Color(0xFFE8782A), borderRadius: BorderRadius.circular(20)),
              child: Center(child: Text(_user?['full_name']?.substring(0, 1).toUpperCase() ?? 'M', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold))),
            ),
            const SizedBox(height: 12),
            Text(_user?['full_name'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            Text(_user?['email'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFE8782A).withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE8782A).withOpacity(0.3))),
              child: const Text('Mecanicien', style: TextStyle(color: Color(0xFFE8782A), fontSize: 12, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.08))),
              child: Row(
                children: [
                  Expanded(child: Column(children: [
                    const Icon(Icons.build_rounded, color: Color(0xFFE8782A), size: 22),
                    const SizedBox(height: 6),
                    Text(_myRecentRepairs.length.toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                    const Text('Interventions', style: TextStyle(color: Colors.grey, fontSize: 11)),
                  ])),
                  Container(width: 1, height: 40, color: Colors.white10),
                  Expanded(child: Column(children: [
                    const Icon(Icons.check_circle_rounded, color: Colors.green, size: 22),
                    const SizedBox(height: 6),
                    Text(_myRecentRepairs.where((r) => r['status'] == 'VALIDATED').length.toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                    const Text('Validees', style: TextStyle(color: Colors.grey, fontSize: 11)),
                  ])),
                  Container(width: 1, height: 40, color: Colors.white10),
                  Expanded(child: Column(children: [
                    const Icon(Icons.pending_rounded, color: Colors.orange, size: 22),
                    const SizedBox(height: 6),
                    Text(_myRecentRepairs.where((r) => r['status'] == 'PENDING_VALIDATION').length.toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                    const Text('En attente', style: TextStyle(color: Colors.grey, fontSize: 11)),
                  ])),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.08))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Modifier le profil', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 16),
                  if (_profileSuccess.isNotEmpty)
                    Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      child: Row(children: [const Icon(Icons.check_circle, color: Colors.green, size: 16), const SizedBox(width: 8), Text(_profileSuccess, style: const TextStyle(color: Colors.green, fontSize: 13))]),
                    ),
                  if (_profileError.isNotEmpty)
                    Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                      child: Text(_profileError, style: const TextStyle(color: Colors.red, fontSize: 13)),
                    ),
                  _buildDarkField('Nom complet', _nameController, 'Votre nom'),
                  const SizedBox(height: 14),
                  _buildDarkField('Telephone', _phoneController, '+226 70 00 00 00', type: TextInputType.phone),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _savingProfile ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE8782A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: _savingProfile ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Enregistrer', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text('Se deconnecter', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), minimumSize: const Size(double.infinity, 0)),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDarkField(String label, TextEditingController controller, String hint, {TextInputType? type}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: type,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[600]),
            filled: true,
            fillColor: Colors.white.withOpacity(0.05),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8782A))),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}
