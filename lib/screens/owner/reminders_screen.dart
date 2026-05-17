import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class RemindersScreen extends StatefulWidget {
  final String vehicleId;
  const RemindersScreen({super.key, required this.vehicleId});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  Map<String, dynamic>? _vehicle;
  List<dynamic> _reminders = [];
  bool _loading = true;
  bool _showForm = false;

  String _selectedLabel = 'Vidange';
  final _mileageController = TextEditingController();
  DateTime? _selectedDate;
  bool _formLoading = false;

  final List<String> _labels = [
    'Vidange',
    'Filtre a air',
    'Filtre a carburant',
    'Courroie de distribution',
    'Pneus',
    'Freins',
    'Batterie',
    'Revision generale',
    'Autre',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final vehicle = await ApiService.get('/vehicles/${widget.vehicleId}');
      final reminders = await ApiService.get('/vehicles/${widget.vehicleId}/reminders');
      setState(() {
        _vehicle = vehicle;
        _reminders = reminders;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _addReminder() async {
    setState(() => _formLoading = true);
    try {
      await ApiService.post('/vehicles/${widget.vehicleId}/reminders', data: {
        'label': _selectedLabel,
        'due_mileage': _mileageController.text.isNotEmpty ? int.parse(_mileageController.text) : null,
        'due_date': _selectedDate?.toIso8601String().split('T')[0],
      });
      _mileageController.clear();
      _selectedDate = null;
      setState(() => _showForm = false);
      _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors de la creation'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _formLoading = false);
    }
  }

  Future<void> _markDone(String reminderId) async {
    await ApiService.post('/vehicles/${widget.vehicleId}/reminders/$reminderId/done');
    _loadData();
  }

  Future<void> _delete(String reminderId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce rappel ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      await ApiService.delete('/vehicles/${widget.vehicleId}/reminders/$reminderId');
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _reminders.where((r) => r['done'] == false).toList();
    final done = _reminders.where((r) => r['done'] == true).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EF),
      appBar: AppBar(
        title: const Text('Rappels d entretien'),
        backgroundColor: const Color(0xFF0A0F1A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => setState(() => _showForm = !_showForm),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE8782A)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_vehicle != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0F1A),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.directions_car, color: Color(0xFFE8782A)),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_vehicle!['brand']} ${_vehicle!['model']}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${_vehicle!['current_mileage']} km actuels',
                                style: const TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  if (_showForm)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.black.withOpacity(0.05)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Nouveau rappel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 16),
                          const Text('Type d entretien *', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _selectedLabel,
                            decoration: InputDecoration(
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E5E5))),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E5E5))),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8782A))),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            items: _labels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                            onChanged: (v) => setState(() => _selectedLabel = v!),
                          ),
                          const SizedBox(height: 14),
                          const Text('Kilometrage prevu (optionnel)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _mileageController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              hintText: 'ex: ${(_vehicle?['current_mileage'] ?? 0) + 5000}',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E5E5))),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E5E5))),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8782A))),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text('Date prevue (optionnel)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now().add(const Duration(days: 30)),
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                              );
                              if (picked != null) setState(() => _selectedDate = picked);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              decoration: BoxDecoration(
                                border: Border.all(color: const Color(0xFFE5E5E5)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    _selectedDate != null
                                        ? _selectedDate!.toIso8601String().split('T')[0]
                                        : 'Choisir une date',
                                    style: TextStyle(color: _selectedDate != null ? Colors.black : Colors.grey),
                                  ),
                                  const Spacer(),
                                  const Icon(Icons.calendar_today, color: Colors.grey, size: 16),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => setState(() => _showForm = false),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: const Text('Annuler'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _formLoading ? null : _addReminder,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE8782A),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  child: _formLoading
                                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                      : const Text('Ajouter'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  if (pending.isEmpty && !_showForm)
                    Container(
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
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8782A).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(Icons.notifications_outlined, color: Color(0xFFE8782A), size: 32),
                          ),
                          const SizedBox(height: 16),
                          const Text('Aucun rappel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 8),
                          const Text('Ajoutez des rappels pour ne rien oublier', style: TextStyle(color: Colors.grey, fontSize: 14), textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => setState(() => _showForm = true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE8782A),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Ajouter un rappel'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    ...pending.map((reminder) {
                      final isOverdue = reminder['is_overdue'] == true;
                      final isUrgent = reminder['is_urgent'] == true;
                      final kmRemaining = reminder['km_remaining'];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isOverdue
                                ? Colors.red.withOpacity(0.3)
                                : isUrgent
                                    ? Colors.orange.withOpacity(0.3)
                                    : Colors.black.withOpacity(0.05),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 42, height: 42,
                                  decoration: BoxDecoration(
                                    color: isOverdue
                                        ? Colors.red.withOpacity(0.1)
                                        : isUrgent
                                            ? Colors.orange.withOpacity(0.1)
                                            : const Color(0xFFE8782A).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.notifications_active_rounded,
                                    color: isOverdue ? Colors.red : isUrgent ? Colors.orange : const Color(0xFFE8782A),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(reminder['label'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                          ),
                                          if (isOverdue)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(6)),
                                              child: const Text('En retard !', style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.w600)),
                                            )
                                          else if (isUrgent)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(6)),
                                              child: const Text('Urgent', style: TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.w600)),
                                            ),
                                        ],
                                      ),
                                      if (reminder['due_mileage'] != null)
                                        Text(
                                          'Prevu a ${reminder['due_mileage']} km${kmRemaining != null ? ' (encore $kmRemaining km)' : ''}',
                                          style: TextStyle(
                                            color: isOverdue ? Colors.red : isUrgent ? Colors.orange : Colors.grey,
                                            fontSize: 12,
                                          ),
                                        ),
                                      if (reminder['due_date'] != null)
                                        Text(
                                          'Prevu le ${reminder['due_date'].toString().substring(0, 10)}',
                                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => _markDone(reminder['id']),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      decoration: BoxDecoration(
                                        color: Colors.green[50],
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: Colors.green.shade200),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.check, color: Colors.green[700], size: 16),
                                          const SizedBox(width: 4),
                                          Text('Effectue', style: TextStyle(color: Colors.green[700], fontSize: 12, fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () => _delete(reminder['id']),
                                  child: Container(
                                    width: 38, height: 38,
                                    decoration: BoxDecoration(
                                      color: Colors.red[50],
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.red.shade100),
                                    ),
                                    child: Icon(Icons.delete_outline, color: Colors.red[400], size: 18),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  if (done.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'EFFECTUES (${done.length})',
                      style: const TextStyle(color: Colors.grey, fontSize: 11, letterSpacing: 2),
                    ),
                    const SizedBox(height: 10),
                    ...done.map((reminder) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.black.withOpacity(0.05)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.check_circle, color: Colors.green, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              reminder['label'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.grey, decoration: TextDecoration.lineThrough),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _delete(reminder['id']),
                            child: const Icon(Icons.close, color: Colors.grey, size: 18),
                          ),
                        ],
                      ),
                    )),
                  ],
                ],
              ),
            ),
    );
  }
}
