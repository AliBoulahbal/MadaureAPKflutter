import 'package:flutter/material.dart';
import 'package:madaure/globals.dart';
import 'package:madaure/screens/login_screen.dart';
import 'package:madaure/screens/distributor_dashboard_screen.dart';
import 'package:madaure/screens/admin_dashboard_screen.dart';
import 'package:madaure/widgets/loading_widget.dart';
import 'package:madaure/models/user.dart';

class AuthWrapper extends StatefulWidget {
const AuthWrapper({super.key});

@override
State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
bool _isLoading = true;
bool _isAuthenticated = false;
String? _userRole;
String? _errorMessage;
User? _currentUser;

@override
void initState() {
super.initState();
_checkAuthStatus();
}

Future<void> _checkAuthStatus() async {
print('🔍 Vérification de l\'authentification...');

setState(() {
_isLoading = true;
_errorMessage = null;
});

try {
await apiService.initToken();

if (apiService.isAuthenticated) {
print('✅ Token trouvé, testons le dashboard...');

// Essayer de charger le dashboard pour vérifier le token
try {
final dashboardData = await apiService.fetchDistributorDashboard();

if (dashboardData['success'] == true) {
// Token valide, extraire les infos utilisateur
_extractUserFromDashboard(dashboardData);
} else {
print('⚠️ Dashboard échoué mais token présent');
await _handleInvalidToken();
}
} catch (e) {
print('❌ Erreur test dashboard: $e');
// Essayer le dashboard admin
try {
await apiService.fetchAdminDashboard();
_currentUser = User(
id: 0,
name: 'Administrateur',
email: 'admin@system',
role: 'admin',
);

setState(() {
_isAuthenticated = true;
_userRole = 'admin';
_isLoading = false;
});
} catch (adminError) {
print('❌ Admin dashboard aussi échoué: $adminError');
await _handleInvalidToken();
}
}
} else {
print('🔒 Aucun token trouvé');
setState(() {
_isAuthenticated = false;
_isLoading = false;
});
}
} catch (e) {
print('❌ Erreur générale auth check: $e');
setState(() {
_isAuthenticated = false;
_errorMessage = 'Erreur de vérification';
_isLoading = false;
});
}
}

void _extractUserFromDashboard(Map<String, dynamic> dashboardData) {
try {
final data = dashboardData['data'] as Map<String, dynamic>?;

if (data != null && data.containsKey('distributor_info')) {
final distributorInfo = data['distributor_info'] as Map<String, dynamic>;

_currentUser = User(
id: distributorInfo['id'] is int ? distributorInfo['id'] :
distributorInfo['id'] is String ? int.tryParse(distributorInfo['id'].toString()) ?? 0 : 0,
name: distributorInfo['name']?.toString() ?? 'Distributeur',
email: distributorInfo['email']?.toString() ?? '',
phone: distributorInfo['phone']?.toString() ?? '',
wilaya: distributorInfo['wilaya']?.toString() ?? '',
role: 'distributor',
);

print('👤 Utilisateur extrait: ${_currentUser?.name}');
} else {
_currentUser = User(
id: 0,
name: 'Distributeur',
email: '',
role: 'distributor',
);
}

setState(() {
_isAuthenticated = true;
_userRole = 'distributor';
_isLoading = false;
});

print('✅ Authentification réussie');

} catch (e) {
print('❌ Erreur extraction utilisateur: $e');
// Créer un utilisateur par défaut
_currentUser = User(
id: 0,
name: 'Distributeur',
email: '',
role: 'distributor',
);

setState(() {
_isAuthenticated = true;
_userRole = 'distributor';
_isLoading = false;
});
}
}

Future<void> _handleInvalidToken() async {
print('🔄 Nettoyage token invalide...');
try {
await apiService.logout();
} catch (e) {
print('⚠️ Erreur logout: $e');
} finally {
if (mounted) {
setState(() {
_isAuthenticated = false;
_isLoading = false;
_errorMessage = 'Session expirée, veuillez vous reconnecter';
_currentUser = null;
});
}
}
}

@override
Widget build(BuildContext context) {
if (_isLoading) {
return LoadingWidget(
message: 'Vérification de l\'authentification...',
errorMessage: _errorMessage,
);
}

if (!_isAuthenticated) {
return LoginScreen(
onLoginSuccess: () {
_checkAuthStatus();
},
);
}

print('🎯 Redirection - Rôle: $_userRole, Nom: ${_currentUser?.name}');

if (_userRole == 'distributor') {
return DistributorDashboardScreen(user: _currentUser);
} else if (_userRole == 'admin') {
return AdminDashboardScreen(user: _currentUser);
}

return _buildUnknownRoleScreen();
}

Widget _buildUnknownRoleScreen() {
return Scaffold(
appBar: AppBar(title: const Text('Erreur de Rôle')),
body: Center(
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
const Icon(Icons.error, size: 60, color: Colors.orange),
const SizedBox(height: 20),
Text('Rôle inconnu: $_userRole'),
const SizedBox(height: 20),
ElevatedButton(
onPressed: _checkAuthStatus,
child: const Text('Réessayer'),
),
],
),
),
);
}
}
