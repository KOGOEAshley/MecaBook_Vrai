import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'OWNER';
  bool _loading = false;
  String _error = '';

  final List<Map<String, String>> _roles = [
    {'value': 'OWNER', 'label': '🚗 Propriétaire', 'desc': 'Je gère mes véhicules'},
    {'value': 'MECHANIC', 'label': '🔧 Mécanicien', 'desc': 'Je fais des interventions'},
    {'value': 'BOTH', 'label': '🚗🔧 Les deux', 'desc': 'Propriétaire et mécanicien'},
  ];

  Future<void> _register() async {
    setState(() { _loading = true; _error = ''; });
    try {
      final data = await AuthService.register(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        role: _selectedRole,
      );
      if (mounted) {
        context.go('/verify-otp', extra: {
          'user_id': data['user_id'],
          'email': _emailController.text,
        });
      }
    } catch (e) {
      setState(() { _error = 'Erreur lors de l\'inscription'; });
    } finally {
      setState(() { _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8782A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.speed, color: Colors.white, size: 36),
              ),
              const SizedBox(height: 16),
              RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(text: 'Méca', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
                    TextSpan(text: 'Book', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFFE8782A))),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text('Créez votre compte', style: TextStyle(color: Colors.grey, fontSize: 14)),
              const SizedBox(height: 32),

              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_error.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(_error, style: const TextStyle(color: Colors.red, fontSize: 13)),
                      ),

                    _buildTextField('Nom complet', _nameController, 'Amadou Traoré'),
                    const SizedBox(height: 16),
                    _buildTextField('Email', _emailController, 'votre@email.com', keyboardType: TextInputType.emailAddress),
                    const SizedBox(height: 16),
                    _buildTextField('Mot de passe', _passwordController, '••••••••', obscure: true),
                    const SizedBox(height: 20),

                    const Text('Je suis', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 10),
                    ..._roles.map((role) => GestureDetector(
                      onTap: () => setState(() => _selectedRole = role['value']!),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _selectedRole == role['value']
                              ? const Color(0xFFE8782A).withOpacity(0.1)
                              : Colors.white.withOpacity(0.03),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _selectedRole == role['value']
                                ? const Color(0xFFE8782A)
                                : Colors.white.withOpacity(0.1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selectedRole == role['value']
                                      ? const Color(0xFFE8782A)
                                      : Colors.grey,
                                  width: 2,
                                ),
                              ),
                              child: _selectedRole == role['value']
                                  ? Center(
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFFE8782A),
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(role['label']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                Text(role['desc']!, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )),

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE8782A),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _loading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Créer mon compte', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Déjà un compte ? ', style: TextStyle(color: Colors.grey)),
                  GestureDetector(
                    onTap: () => context.go('/login'),
                    child: const Text('Se connecter', style: TextStyle(color: Color(0xFFE8782A), fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, String hint,
      {bool obscure = false, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[600]),
            filled: true,
            fillColor: Colors.white.withOpacity(0.05),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8782A))),
          ),
        ),
      ],
    );
  }
}