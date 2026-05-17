import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/verify_otp_screen.dart';
import 'screens/owner/dashboard_screen.dart';
import 'screens/owner/add_vehicle_screen.dart';
import 'screens/owner/vehicle_detail_screen.dart';
import 'screens/owner/historique_screen.dart';
import 'screens/owner/profil_screen.dart';
import 'screens/owner/reminders_screen.dart';
import 'screens/owner/pending_repairs_screen.dart';
import 'screens/mechanic/mechanic_dashboard_screen.dart';

void main() {
  runApp(const MecaBookApp());
}

class MecaBookApp extends StatelessWidget {
  const MecaBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'MécaBook',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE8782A),
          primary: const Color(0xFFE8782A),
        ),
        fontFamily: 'Sora',
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F3EF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0A0F1A),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      routerConfig: _router,
    );
  }
}

final GoRouter _router = GoRouter(
  initialLocation: '/',
  redirect: (context, state) async {
    final isAuthenticated = await AuthService.isAuthenticated();
    final isAuthRoute = state.matchedLocation == '/login' ||
        state.matchedLocation == '/register' ||
        state.matchedLocation == '/verify-otp';

    if (!isAuthenticated && !isAuthRoute) return '/login';
    if (isAuthenticated && isAuthRoute) return '/';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
    GoRoute(
  path: '/verify-otp',
  builder: (context, state) {
    final extra = state.extra as Map<String, dynamic>?;
    return VerifyOtpScreen(
      userId: extra?['user_id']?.toString() ?? '',
      email: extra?['email']?.toString() ?? '',
    );
  },
),
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/vehicles/add',
      builder: (context, state) => const AddVehicleScreen(),
    ),
    GoRoute(
      path: '/vehicles/:id',
      builder: (context, state) => VehicleDetailScreen(
        vehicleId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/vehicles/:id/reminders',
      builder: (context, state) => RemindersScreen(
        vehicleId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/historique',
      builder: (context, state) => const HistoriqueScreen(),
    ),
    GoRoute(
      path: '/profil',
      builder: (context, state) => const ProfilScreen(),
    ),
    GoRoute(
      path: '/repairs/pending',
      builder: (context, state) => const PendingRepairsScreen(),
    ),
  ],
);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String _activeMode = 'OWNER';
  bool _isMixed = false;

  @override
  void initState() {
    super.initState();
    _loadMode();
  }

  Future<void> _loadMode() async {
    final user = await AuthService.getUser();
    final mode = await AuthService.getActiveMode();
    setState(() {
      _activeMode = mode;
      _isMixed = user != null &&
          (user['roles'] as List?)?.contains('OWNER') == true &&
          (user['roles'] as List?)?.contains('MECHANIC') == true;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_isMixed && _activeMode == 'MECHANIC') {
      return const MechanicDashboardScreen();
    }

    if (!_isMixed) {
      return FutureBuilder<Map<String, dynamic>?>(
        future: AuthService.getUser(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
          final user = snapshot.data!;
          final role = user['role'] ?? 'OWNER';
          if (role == 'MECHANIC') return const MechanicDashboardScreen();
          return const DashboardScreen();
        },
      );
    }

    return const DashboardScreen();
  }
}