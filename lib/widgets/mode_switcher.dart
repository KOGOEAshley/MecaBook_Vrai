import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

class ModeSwitcher extends StatefulWidget {
  final VoidCallback onModeChanged;
  const ModeSwitcher({super.key, required this.onModeChanged});

  @override
  State<ModeSwitcher> createState() => _ModeSwitcherState();
}

class _ModeSwitcherState extends State<ModeSwitcher> {
  String _activeMode = 'OWNER';
  bool _isMixed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = await AuthService.getUser();
    final mode = await AuthService.getActiveMode();
    setState(() {
      _activeMode = mode;
      _isMixed = user != null &&
          (user['roles'] as List?)?.contains('OWNER') == true &&
          (user['roles'] as List?)?.contains('MECHANIC') == true;
    });
  }

  Future<void> _switch(String mode) async {
    await AuthService.setActiveMode(mode);
    setState(() => _activeMode = mode);
    widget.onModeChanged();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isMixed) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTab('OWNER', '🚗'),
          _buildTab('MECHANIC', '🔧'),
        ],
      ),
    );
  }

  Widget _buildTab(String mode, String emoji) {
    final isActive = _activeMode == mode;
    return GestureDetector(
      onTap: () => _switch(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFE8782A) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}