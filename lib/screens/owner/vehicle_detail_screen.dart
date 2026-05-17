import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../services/api_service.dart';

class VehicleDetailScreen extends StatefulWidget {
  final String vehicleId;
  const VehicleDetailScreen({super.key, required this.vehicleId});

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  Map<String, dynamic>? _vehicle;
  List<dynamic> _repairs = [];
  bool _loading = true;
  String? _shareCode;
  bool _generatingCode = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final vehicle = await ApiService.get('/vehicles/${widget.vehicleId}');
      final repairs = await ApiService.get('/vehicles/${widget.vehicleId}/repairs');
      setState(() {
        _vehicle = vehicle;
        _repairs = repairs;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _generateCode() async {
    setState(() => _generatingCode = true);
    try {
      final response = await ApiService.post('/sessions/generate', data: {
        'vehicle_id': widget.vehicleId,
      });
      setState(() => _shareCode = response['share_code']);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors de la génération du code')),
        );
      }
    } finally {
      setState(() => _generatingCode = false);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'VALIDATED': return Colors.green;
      case 'PENDING_VALIDATION': return Colors.orange;
      case 'REJECTED': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'VALIDATED': return 'Validée';
      case 'PENDING_VALIDATION': return 'En attente';
      case 'REJECTED': return 'Refusée';
      case 'IN_PROGRESS': return 'En cours';
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EF),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE8782A)))
          : CustomScrollView(
              slivers: [
                // Header
                SliverAppBar(
                  expandedHeight: 160,
                  pinned: true,
                  backgroundColor: const Color(0xFF0A0F1A),
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      color: const Color(0xFF0A0F1A),
                      padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${_vehicle?['brand']} ${_vehicle?['model']}',
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${_vehicle?['year']} · ${_vehicle?['plate_number'] ?? 'Sans plaque'}',
                            style: const TextStyle(color: Colors.grey, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([

                      // Stats véhicule
                      Row(
                        children: [
                          _buildStat('Kilométrage', '${_vehicle?['current_mileage']} km'),
                          const SizedBox(width: 8),
                          _buildStat('Moteur', _vehicle?['engine_type'] ?? ''),
                          const SizedBox(width: 8),
                          _buildStat('Couleur', _vehicle?['color'] ?? '-'),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Code partage
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.black.withOpacity(0.05)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Code d'accès garagiste", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 16),

                            if (_shareCode != null) ...[
                              Center(
                                child: Column(
                                  children: [
                                    const Text('Code valide 24h', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                    const SizedBox(height: 12),
                                    RichText(
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: _shareCode!.substring(0, 3),
                                            style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFFE8782A), letterSpacing: 6),
                                          ),
                                          TextSpan(
                                            text: _shareCode!.substring(3),
                                            style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFF0A0F1A), letterSpacing: 6),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    QrImageView(
                                      data: _shareCode!,
                                      version: QrVersions.auto,
                                      size: 150,
                                    ),
                                    const SizedBox(height: 12),
                                    TextButton.icon(
                                      onPressed: () {
                                        Clipboard.setData(ClipboardData(text: _shareCode!));
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Code copié !')),
                                        );
                                      },
                                      icon: const Icon(Icons.copy, color: Color(0xFFE8782A), size: 16),
                                      label: const Text('Copier le code', style: TextStyle(color: Color(0xFFE8782A))),
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _generatingCode ? null : _generateCode,
                                  icon: const Icon(Icons.qr_code, size: 18),
                                  label: _generatingCode
                                      ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                                      : const Text("Générer un code d'accès"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE8782A),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Bouton rappels
                      OutlinedButton.icon(
                        onPressed: () => context.push('/vehicles/${widget.vehicleId}/reminders'),
                        icon: const Icon(Icons.notifications_outlined, color: Color(0xFFE8782A)),
                        label: const Text("Rappels d'entretien", style: TextStyle(color: Color(0xFFE8782A))),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFE8782A)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          minimumSize: const Size(double.infinity, 0),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Historique
                      const Text('Historique des interventions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 12),

                      if (_repairs.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.black.withOpacity(0.05)),
                          ),
                          child: const Center(child: Text('Aucune intervention', style: TextStyle(color: Colors.grey))),
                        )
                      else
                        ..._repairs.asMap().entries.map((entry) {
                          final i = entry.key;
                          final repair = entry.value;
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                children: [
                                  Container(
                                    width: 14, height: 14,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: i == 0 ? const Color(0xFFE8782A) : Colors.white,
                                      border: Border.all(color: const Color(0xFFE8782A), width: 2),
                                    ),
                                  ),
                                  if (i < _repairs.length - 1)
                                    Container(width: 2, height: 80, color: const Color(0xFFE8782A).withOpacity(0.2)),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Colors.black.withOpacity(0.05)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(repair['description'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF7F6F2),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text('${repair['mileage_at_repair']} km', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        repair['repair_date']?.toString().substring(0, 10) ?? '',
                                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                                      ),
                                      if (repair['created_by'] != null)
                                        Text(
                                          '🔧 ${repair['created_by']['full_name']}',
                                          style: const TextStyle(color: Color(0xFFE8782A), fontSize: 12),
                                        ),
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: _statusColor(repair['status']).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          _statusLabel(repair['status']),
                                          style: TextStyle(color: _statusColor(repair['status']), fontSize: 11, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                    ]),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}