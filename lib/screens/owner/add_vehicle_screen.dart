import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_service.dart';

class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key});

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController(text: DateTime.now().year.toString());
  final _colorController = TextEditingController();
  final _plateController = TextEditingController();
  final _mileageController = TextEditingController();
  String _vehicleType = 'CAR';
  String _engineType = 'PETROL';
  bool _loading = false;
  String _error = '';

  Future<void> _submit() async {
    setState(() { _loading = true; _error = ''; });
    try {
      await ApiService.post('/vehicles', data: {
        'brand': _brandController.text,
        'model': _modelController.text,
        'year': int.parse(_yearController.text),
        'color': _colorController.text,
        'plate_number': _plateController.text,
        'current_mileage': int.parse(_mileageController.text),
        'vehicle_type': _vehicleType,
        'engine_type': _engineType,
      });
      if (mounted) context.pop();
    } catch (e) {
      setState(() { _error = 'Erreur lors de la création'; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F3EF),
      appBar: AppBar(title: const Text('Ajouter un véhicule')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.black.withOpacity(0.05)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(12)),
                  child: Text(_error, style: const TextStyle(color: Colors.red)),
                ),

              Row(children: [
                Expanded(child: _buildField('Marque *', _brandController, 'Toyota')),
                const SizedBox(width: 12),
                Expanded(child: _buildField('Modèle *', _modelController, 'Corolla')),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _buildField('Année *', _yearController, '2020', type: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _buildField('Couleur', _colorController, 'Blanc')),
              ]),
              const SizedBox(height: 14),
              _buildDropdown('Type de véhicule', _vehicleType, ['CAR', 'MOTORCYCLE', 'TRUCK', 'OTHER'],
                  ['Voiture', 'Moto', 'Camion', 'Autre'], (v) => setState(() => _vehicleType = v!)),
              const SizedBox(height: 14),
              _buildDropdown('Type de moteur', _engineType, ['PETROL', 'DIESEL', 'ELECTRIC', 'HYBRID'],
                  ['Essence', 'Diesel', 'Électrique', 'Hybride'], (v) => setState(() => _engineType = v!)),
              const SizedBox(height: 14),
              _buildField('Kilométrage actuel *', _mileageController, '47500', type: TextInputType.number),
              const SizedBox(height: 14),
              _buildField('Plaque (optionnel)', _plateController, 'BF 2847 AL'),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE8782A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Ajouter le véhicule', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, String hint, {TextInputType? type}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: type,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E5E5))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E5E5))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8782A))),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, String value, List<String> values, List<String> labels, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E5E5))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E5E5))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE8782A))),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          items: List.generate(values.length, (i) => DropdownMenuItem(value: values[i], child: Text(labels[i]))),
          onChanged: onChanged,
        ),
      ],
    );
  }
}