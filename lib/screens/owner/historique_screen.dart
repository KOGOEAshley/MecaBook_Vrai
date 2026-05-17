import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class HistoriqueScreen extends StatefulWidget {
  final bool showAppBar;
  const HistoriqueScreen({super.key, this.showAppBar = true});

  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

class _HistoriqueScreenState extends State<HistoriqueScreen> {
  List<Map<String, dynamic>> _allRepairs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final vehicles = await ApiService.get('/vehicles');
      List<Map<String, dynamic>> allRepairs = [];

      for (final vehicle in vehicles) {
        final repairs = await ApiService.get('/vehicles/${vehicle['id']}/repairs');
        for (final repair in repairs) {
          final r = Map<String, dynamic>.from(repair);
          r['vehicle_name'] = '${vehicle['brand']} ${vehicle['model']}';
          r['vehicle_plate'] = vehicle['plate_number'] ?? 'Sans plaque';
          if (r['status'] != 'CANCELLED') {
            allRepairs.add(r);
          }
        }
      }

      allRepairs.sort((a, b) {
        final dateA = DateTime.tryParse(a['repair_date'] ?? '') ?? DateTime(2000);
        final dateB = DateTime.tryParse(b['repair_date'] ?? '') ?? DateTime(2000);
        return dateB.compareTo(dateA);
      });

      setState(() {
        _allRepairs = allRepairs;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'VALIDATED': return Colors.green;
      case 'PENDING_VALIDATION': return Colors.orange;
      case 'REJECTED': return Colors.red;
      case 'IN_PROGRESS': return Colors.blue;
      default: return Colors.grey;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'VALIDATED': return 'Validee';
      case 'PENDING_VALIDATION': return 'En attente';
      case 'REJECTED': return 'Refusee';
      case 'IN_PROGRESS': return 'En cours';
      default: return status;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'VALIDATED': return Icons.check_circle_rounded;
      case 'PENDING_VALIDATION': return Icons.pending_rounded;
      case 'REJECTED': return Icons.cancel_rounded;
      case 'IN_PROGRESS': return Icons.build_rounded;
      default: return Icons.info_rounded;
    }
  }

  Widget _buildHeader() {
    if (widget.showAppBar) {
      return SliverAppBar(
        pinned: true,
        expandedHeight: 110,
        backgroundColor: const Color(0xFF0A0F1A),
        foregroundColor: Colors.white,
        flexibleSpace: FlexibleSpaceBar(
          background: Container(
            color: const Color(0xFF0A0F1A),
            padding: const EdgeInsets.fromLTRB(20, 80, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  'Historique',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_allRepairs.length} intervention(s) au total',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      return SliverToBoxAdapter(
        child: Container(
          color: const Color(0xFF0A0F1A),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Historique',
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              Text(
                '${_allRepairs.length} intervention(s) au total',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EF),
      body: RefreshIndicator(
  onRefresh: _loadData,
  color: const Color(0xFFE8782A),
  child: CustomScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          _buildHeader(),
          if (_loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: Color(0xFFE8782A))),
            )
          else if (_allRepairs.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8782A).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.history_rounded, color: Color(0xFFE8782A), size: 36),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Aucune intervention',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Les interventions validees apparaitront ici',
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final repair = _allRepairs[index];
                    final status = repair['status'] ?? '';
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: index == 0 ? const Color(0xFFE8782A) : Colors.white,
                                border: Border.all(color: const Color(0xFFE8782A), width: 2),
                              ),
                            ),
                            if (index < _allRepairs.length - 1)
                              Container(
                                width: 2,
                                height: 100,
                                color: const Color(0xFFE8782A).withOpacity(0.2),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(16),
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
                                      child: Text(
                                        repair['description'] ?? '',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF7F6F2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${repair['mileage_at_repair']} km',
                                        style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  repair['vehicle_name'] ?? '',
                                  style: const TextStyle(color: Color(0xFFE8782A), fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  repair['repair_date']?.toString().substring(0, 10) ?? '',
                                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                                ),
                                if (repair['created_by'] != null) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.build, size: 12, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Text(
                                        repair['created_by']['full_name'] ?? '',
                                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ],
                                if (repair['parts_replaced'] != null &&
                                    (repair['parts_replaced'] as List).isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: (repair['parts_replaced'] as List).map((part) {
                                      final name = part is Map ? part['name'] : part.toString();
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.blue[50],
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          name ?? '',
                                          style: TextStyle(color: Colors.blue[700], fontSize: 11),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(_statusIcon(status), size: 14, color: _statusColor(status)),
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: _statusColor(status).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        _statusLabel(status),
                                        style: TextStyle(
                                          color: _statusColor(status),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                  childCount: _allRepairs.length,
                ),
              ),
            ),
        ],
      ),
      ),
    );
    
  }
}
