import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class PendingRepairsScreen extends StatefulWidget {
  const PendingRepairsScreen({super.key});

  @override
  State<PendingRepairsScreen> createState() => _PendingRepairsScreenState();
}

class _PendingRepairsScreenState extends State<PendingRepairsScreen> {
  List<dynamic> _repairs = [];
  bool _loading = true;
  String? _rejectingId;
  final _rejectController = TextEditingController();
  bool _actionLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    try {
      final data = await ApiService.get('/repairs/pending');
      setState(() {
        _repairs = data;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _approve(String repairId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Valider cette intervention ?'),
        content: const Text('Cette action est irreversible. L intervention sera enregistree definitivement.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            child: const Text('Valider'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _actionLoading = true);
    try {
      await ApiService.post('/repairs/$repairId/validate');
      setState(() => _repairs.removeWhere((r) => r['id'] == repairId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Intervention validee !'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors de la validation'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _actionLoading = false);
    }
  }

  Future<void> _reject(String repairId) async {
    _rejectController.clear();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Motif du refus'),
        content: TextField(
          controller: _rejectController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Ex: Le kilometrage indique est incorrect...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, _rejectController.text),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Confirmer le refus'),
          ),
        ],
      ),
    );

    if (reason == null || reason.trim().isEmpty) return;
    setState(() => _actionLoading = true);
    try {
      await ApiService.post('/repairs/$repairId/reject', data: {'rejection_reason': reason});
      setState(() => _repairs.removeWhere((r) => r['id'] == repairId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Intervention refusee.'), backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors du refus'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _actionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EF),
      appBar: AppBar(
        title: const Text('Interventions a valider'),
        backgroundColor: const Color(0xFF0A0F1A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE8782A)))
          : _repairs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(20)),
                        child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 36),
                      ),
                      const SizedBox(height: 16),
                      const Text('Tout est a jour !', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 8),
                      const Text('Aucune intervention en attente', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _repairs.length,
                  itemBuilder: (ctx, i) {
                    final repair = _repairs[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.orange.withOpacity(0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.orange[50],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.orange)),
                                    const SizedBox(width: 6),
                                    const Text('En attente de validation', style: TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                              Text(
                                repair['created_at']?.toString().substring(0, 10) ?? '',
                                style: const TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Container(
                                width: 42, height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8782A).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.directions_car, color: Color(0xFFE8782A), size: 20),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${repair['vehicle']?['brand']} ${repair['vehicle']?['model']}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  Text(
                                    repair['vehicle']?['plate_number'] ?? 'Sans plaque',
                                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(height: 1),
                          const SizedBox(height: 14),

                          _buildDetail('Description', repair['description'] ?? ''),
                          const SizedBox(height: 8),
                          _buildDetail('Kilometrage', '${repair['mileage_at_repair']} km'),
                          const SizedBox(height: 8),
                          _buildDetail('Mecanicien', '🔧 ${repair['created_by']?['full_name'] ?? ''}', valueColor: const Color(0xFFE8782A)),

                          if (repair['parts_replaced'] != null && (repair['parts_replaced'] as List).isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Text('Pieces remplacees', style: TextStyle(color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: (repair['parts_replaced'] as List).map((part) {
                                final name = part is Map ? part['name'] : part.toString();
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(6)),
                                  child: Text(name ?? '', style: TextStyle(color: Colors.blue[700], fontSize: 11)),
                                );
                              }).toList(),
                            ),
                          ],

                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _actionLoading ? null : () => _reject(repair['id']),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.red),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text('Refuser', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _actionLoading ? null : () => _approve(repair['id']),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    elevation: 0,
                                  ),
                                  child: _actionLoading
                                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                      : const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.check, size: 16),
                                            SizedBox(width: 4),
                                            Text('Valider', style: TextStyle(fontWeight: FontWeight.w600)),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildDetail(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Text(value, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: valueColor ?? Colors.black)),
      ],
    );
  }
}
