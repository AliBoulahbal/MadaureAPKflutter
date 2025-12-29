import 'package:flutter/material.dart';
import 'package:madaure/globals.dart';
import 'package:madaure/models/user.dart';
import 'package:madaure/widgets/logout_dialog.dart';
import 'package:madaure/screens/add_delivery_screen.dart';
import 'package:madaure/screens/add_school_screen.dart';
import 'package:madaure/screens/add_payment_screen.dart';
import 'package:madaure/screens/payments_list_screen.dart';
import 'package:intl/intl.dart';

class DistributorDashboardScreen extends StatefulWidget {
final User? user;
const DistributorDashboardScreen({super.key, this.user});

@override
State<DistributorDashboardScreen> createState() => _DistributorDashboardScreenState();
}

class _DistributorDashboardScreenState extends State<DistributorDashboardScreen> {
Map<String, dynamic>? _dashboardData;
Map<String, dynamic> _mainStats = {};
Map<String, dynamic> _distributorInfo = {};
List<dynamic> _recentDeliveries = [];
List<dynamic> _recentPayments = [];
List<dynamic> _recentSchools = [];
Map<String, dynamic> _periodStats = {};
Map<String, dynamic> _forecast = {};

bool _isLoading = true;
String? _errorMessage;
String _selectedPeriod = 'month';

@override
void initState() {
super.initState();
_loadDashboardData();
}

// --- Formatage des valeurs ---
String _formatValue(dynamic value, {bool isCurrency = false}) {
if (value == null) return isCurrency ? "0 DA" : "0";

num? numericValue;

if (value is num) {
numericValue = value;
} else if (value is String) {
String cleaned = value.toString().replaceAll(' DA', '').replaceAll('DA', '').trim();
numericValue = num.tryParse(cleaned);
if (numericValue == null) return value.toString();
} else {
return value.toString();
}

if (isCurrency) {
return "${numericValue!.toStringAsFixed(0)} DA";
} else {
return numericValue!.toStringAsFixed(0);
}
}

String _formatPercentage(dynamic value) {
if (value == null) return "0%";

try {
double? numericValue;

if (value is num) {
numericValue = value.toDouble();
} else if (value is String) {
String cleaned = value.replaceAll('%', '').trim();
numericValue = double.tryParse(cleaned);
}

if (numericValue == null) {
return "$value%";
}

return "${numericValue.toStringAsFixed(1)}%";
} catch (e) {
return "$value%";
}
}

Future<void> _loadDashboardData() async {
print('🔍 Début du chargement du dashboard');

if (!mounted) return;

setState(() {
_isLoading = true;
_errorMessage = null;
});

try {
print('🔍 Appel de apiService.fetchDistributorDashboard()');
final response = await apiService.fetchDistributorDashboard();

print('🔍 Réponse reçue: ${response['success']}');

if (mounted) {
print('🔍 Mise à jour de l\'état');

if (response['success'] == true) {
final data = response['data'] as Map<String, dynamic>? ?? {};

// Extraction correcte des données
setState(() {
_dashboardData = data;
_mainStats = data['main_stats'] as Map<String, dynamic>? ?? {};
_distributorInfo = data['distributor_info'] as Map<String, dynamic>? ?? {};
_recentDeliveries = data['recent_deliveries'] as List<dynamic>? ?? [];
_recentPayments = data['recent_payments'] as List<dynamic>? ?? [];
_recentSchools = data['recent_schools'] as List<dynamic>? ?? [];
_periodStats = data['period_stats'] as Map<String, dynamic>? ?? {};
_forecast = data['forecast'] as Map<String, dynamic>? ?? {};
_isLoading = false;
});

// Afficher les données pour débogage
print('=== DÉBOGAGE DASHBOARD ===');
print('Main stats: $_mainStats');
print('Distributor info: $_distributorInfo');
print('Recent deliveries: ${_recentDeliveries.length}');
print('Recent payments: ${_recentPayments.length}');
print('Recent schools: ${_recentSchools.length}');
print('Period stats: $_periodStats');
print('=== FIN DÉBOGAGE ===');
} else {
throw Exception(response['message']?.toString() ?? 'Erreur inconnue');
}
}
} catch (e) {
print('❌ Erreur dans _loadDashboardData: $e');
if (mounted) {
setState(() {
_errorMessage = e.toString();
_isLoading = false;
});
}
}
}

// --- Gérer la déconnexion ---
Future<void> _handleLogout() async {
final result = await showDialog<bool>(
context: context,
builder: (context) => LogoutDialog(
title: 'Déconnexion Distributeur',
message: 'Voulez-vous vous déconnecter de votre compte distributeur ?',
userRole: 'distributeur',
onLogout: () async {
try {
await apiService.logout();
} catch (e) {
print('⚠️ Erreur logout: $e');
}
},
),
);

if (result == true && mounted) {
// Rediriger vers l'écran de login
Navigator.pushReplacementNamed(context, '/login');
}
}

// --- Sélecteur de période ---
Widget _buildPeriodSelector() {
return Padding(
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
child: Row(
children: [
const Text('Période: ', style: TextStyle(fontWeight: FontWeight.w500)),
const SizedBox(width: 10),
ChoiceChip(
label: const Text('Jour'),
selected: _selectedPeriod == 'day',
onSelected: (selected) {
setState(() {
_selectedPeriod = 'day';
});
},
),
const SizedBox(width: 8),
ChoiceChip(
label: const Text('Semaine'),
selected: _selectedPeriod == 'week',
onSelected: (selected) {
setState(() {
_selectedPeriod = 'week';
});
},
),
const SizedBox(width: 8),
ChoiceChip(
label: const Text('Mois'),
selected: _selectedPeriod == 'month',
onSelected: (selected) {
setState(() {
_selectedPeriod = 'month';
});
},
),
const SizedBox(width: 8),
ChoiceChip(
label: const Text('Année'),
selected: _selectedPeriod == 'year',
onSelected: (selected) {
setState(() {
_selectedPeriod = 'year';
});
},
),
],
),
);
}

@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(
title: Text('Tableau de Bord ${widget.user?.name ?? 'Distributeur'}'),
actions: [
IconButton(
icon: const Icon(Icons.refresh),
onPressed: _loadDashboardData,
tooltip: 'Actualiser',
),
IconButton(
icon: const Icon(Icons.logout),
onPressed: _handleLogout,
tooltip: 'Déconnexion',
),
],
backgroundColor: Colors.blue.shade800,
),
body: RefreshIndicator(
onRefresh: _loadDashboardData,
child: _isLoading
? const Center(child: CircularProgressIndicator())
    : _errorMessage != null
? Center(
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
const Icon(Icons.error_outline, color: Colors.red, size: 40),
const SizedBox(height: 10),
Text('Erreur: $_errorMessage'),
ElevatedButton(
onPressed: _loadDashboardData,
child: const Text("Réessayer"),
),
],
),
)
    : CustomScrollView(
slivers: [
// 1. Header profil
SliverToBoxAdapter(child: _buildHeader()),

// 2. Sélecteur de période
SliverToBoxAdapter(child: _buildPeriodSelector()),

// 3. Statistiques principales
SliverToBoxAdapter(child: _buildMainStatsCard()),

// 4. Boutons d'actions rapides
SliverToBoxAdapter(child: _buildQuickActions()),

// 5. Statistiques de période
SliverToBoxAdapter(child: _buildPeriodStatsCard()),

// 6. Livraisons récentes
if (_recentDeliveries.isNotEmpty)
SliverToBoxAdapter(
child: Padding(
padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
child: Text(
'LIVRAISONS RÉCENTES',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.grey[700],
letterSpacing: 1.1,
),
),
),
),
_buildRecentDeliveriesList(),

// 7. Paiements récents
if (_recentPayments.isNotEmpty)
SliverToBoxAdapter(
child: Padding(
padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
child: Text(
'PAIEMENTS RÉCENTS',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.grey[700],
letterSpacing: 1.1,
),
),
),
),
_buildRecentPaymentsList(),

// 8. Écoles récentes
if (_recentSchools.isNotEmpty)
SliverToBoxAdapter(
child: Padding(
padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
child: Text(
'ÉCOLES RÉCENTES',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.grey[700],
letterSpacing: 1.1,
),
),
),
),
_buildRecentSchoolsList(),

// 9. Prévisions
if (_forecast.isNotEmpty)
SliverToBoxAdapter(child: _buildForecastCard()),

const SliverToBoxAdapter(child: SizedBox(height: 100)),
],
),
),
floatingActionButton: FloatingActionButton.extended(
onPressed: () async {
final res = await Navigator.push(
context,
MaterialPageRoute(builder: (context) => const AddDeliveryScreen()),
);
if (res == true) _loadDashboardData();
},
icon: const Icon(Icons.add_shopping_cart),
label: const Text('Nouvelle Livraison'),
backgroundColor: Colors.blue.shade800,
),
);
}

// 1. Header profil
Widget _buildHeader() {
final name = _distributorInfo['name'] ?? widget.user?.name ?? 'Distributeur';
final wilaya = _distributorInfo['wilaya'] ?? 'Non renseigné';
final email = _distributorInfo['email'] ?? widget.user?.email ?? '';
final status = _distributorInfo['status'] ?? 'active';

return Container(
padding: const EdgeInsets.all(20),
margin: const EdgeInsets.only(bottom: 5),
color: Colors.white,
child: Row(
children: [
CircleAvatar(
radius: 30,
backgroundColor: Colors.blue.shade800,
child: Text(
name.isNotEmpty ? name[0].toUpperCase() : 'D',
style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
),
),
const SizedBox(width: 15),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
name,
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 4),
Text(
'Wilaya: $wilaya',
style: TextStyle(color: Colors.grey[600], fontSize: 13),
),
if (email.isNotEmpty) ...[
const SizedBox(height: 2),
Text(
email,
style: TextStyle(color: Colors.grey[500], fontSize: 11),
),
],
const SizedBox(height: 4),
Container(
padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
decoration: BoxDecoration(
color: status == 'active' ? Colors.green.shade50 : Colors.orange.shade50,
borderRadius: BorderRadius.circular(10),
),
child: Text(
status == 'active' ? 'Actif' : 'Inactif',
style: TextStyle(
fontSize: 10,
color: status == 'active' ? Colors.green.shade800 : Colors.orange.shade800,
fontWeight: FontWeight.bold,
),
),
),
],
),
),
],
),
);
}

// 2. Statistiques principales
Widget _buildMainStatsCard() {
final totalCards = _mainStats['total_cards'] ?? 0;
final cardsDelivered = _mainStats['cards_delivered'] ?? 0;
final cardsAvailable = _mainStats['cards_available'] ?? 0;
final totalPaid = _mainStats['total_paid'] ?? 0;
final remaining = _mainStats['remaining'] ?? 0;
final paymentRate = _mainStats['payment_rate'] ?? 0;
final totalDeliveredAmount = _mainStats['total_delivered_amount'] ?? 0;
final schoolsServed = _mainStats['schools_served'] ?? 0;

return Card(
margin: const EdgeInsets.all(16),
elevation: 3,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'VUE GLOBALE',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.grey,
letterSpacing: 1.0,
),
),
const SizedBox(height: 16),

// Grille des 4 principales stats
GridView.count(
shrinkWrap: true,
physics: const NeverScrollableScrollPhysics(),
crossAxisCount: 2,
mainAxisSpacing: 12,
crossAxisSpacing: 12,
childAspectRatio: 1.8,
children: [
_buildMiniStatCard(
'Cartes Total',
_formatValue(totalCards),
Icons.style,
Colors.blue,
),
_buildMiniStatCard(
'Cartes Livrées',
_formatValue(cardsDelivered),
Icons.check_circle,
Colors.green,
),
_buildMiniStatCard(
'Montant Livré',
_formatValue(totalDeliveredAmount, isCurrency: true),
Icons.monetization_on,
Colors.purple,
),
_buildMiniStatCard(
'Taux Paiement',
_formatPercentage(paymentRate),
Icons.pie_chart,
Colors.teal,
),
],
),

const SizedBox(height: 16),
const Divider(),
const SizedBox(height: 12),

// Stats secondaires
Row(
mainAxisAlignment: MainAxisAlignment.spaceAround,
children: [
_buildSmallStat('Cartes Dispon.', _formatValue(cardsAvailable)),
_buildSmallStat('Perçu', _formatValue(totalPaid, isCurrency: true)),
_buildSmallStat('Restant Dû', _formatValue(remaining, isCurrency: true)),
_buildSmallStat('Écoles', _formatValue(schoolsServed)),
],
),
],
),
),
);
}

// 3. Actions rapides
Widget _buildQuickActions() {
return Padding(
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
child: Row(
mainAxisAlignment: MainAxisAlignment.spaceAround,
children: [
_actionButton(
Icons.school,
"Ajouter École",
Colors.green,
() async {
final res = await Navigator.push(
context,
MaterialPageRoute(builder: (context) => const AddSchoolScreen()),
);
if (res == true) _loadDashboardData();
},
),
_actionButton(
Icons.payment,
"Nouveau Paiement",
Colors.orange,
() async {
final res = await Navigator.push(
context,
MaterialPageRoute(builder: (context) => const AddPaymentScreen()),
);
if (res == true) _loadDashboardData();
},
),
_actionButton(
Icons.history,
"Historique Paiements",
Colors.purple,
() => Navigator.push(
context,
MaterialPageRoute(builder: (context) => const PaymentsListScreen()),
),
),
],
),
);
}

// 4. Statistiques de période
Widget _buildPeriodStatsCard() {
final deliveriesCount = _periodStats['deliveries_count'] ?? 0;
final deliveriesAmount = _periodStats['deliveries_amount'] ?? 0;
final cardsDelivered = _periodStats['cards_delivered'] ?? 0;
final paymentsCount = _periodStats['payments_count'] ?? 0;
final paymentsAmount = _periodStats['payments_amount'] ?? 0;
final newSchools = _periodStats['new_schools'] ?? 0;

return Card(
margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
elevation: 2,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(
'STATS ${_selectedPeriod.toUpperCase()}',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.grey[600],
),
),
Icon(
_getPeriodIcon(_selectedPeriod),
size: 16,
color: Colors.blue,
),
],
),
const SizedBox(height: 12),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
_buildPeriodStat('Livraisons', deliveriesCount, Icons.local_shipping),
_buildPeriodStat('Montant', deliveriesAmount, Icons.money, isCurrency: true),
_buildPeriodStat('Cartes', cardsDelivered, Icons.style),
_buildPeriodStat('Paiements', paymentsCount, Icons.payment),
],
),
const SizedBox(height: 8),
Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(Icons.school, size: 14, color: Colors.green),
const SizedBox(width: 4),
Text(
'$newSchools nouvelle(s) école(s)',
style: TextStyle(
fontSize: 12,
color: Colors.green.shade700,
fontWeight: FontWeight.w500,
),
),
],
),
],
),
),
);
}

// 5. Liste des livraisons récentes
Widget _buildRecentDeliveriesList() {
if (_recentDeliveries.isEmpty) {
return SliverToBoxAdapter(
child: Padding(
padding: const EdgeInsets.all(16),
child: Center(
child: Text(
'Aucune livraison récente',
style: TextStyle(color: Colors.grey[600]),
),
),
),
);
}

return SliverList(
delegate: SliverChildBuilderDelegate(
(context, index) {
try {
final delivery = _recentDeliveries[index];

final schoolName = delivery['school']?.toString() ?? 'École';
final date = delivery['date']?.toString() ?? '--/--/----';
final quantity = delivery['quantity'] ?? 0;
final amount = delivery['amount'] ?? 0;
final status = delivery['status']?.toString() ?? 'completed';
final paymentStatus = delivery['payment_status']?.toString() ?? 'pending';

// Convertir en nombres
double amountValue = 0;
if (amount is num) {
amountValue = amount.toDouble();
} else if (amount is String) {
amountValue = double.tryParse(amount) ?? 0;
}

int quantityValue = 0;
if (quantity is num) {
quantityValue = quantity.toInt();
} else if (quantity is String) {
quantityValue = int.tryParse(quantity) ?? 0;
}

return Card(
margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
elevation: 0,
shape: RoundedRectangleBorder(
side: BorderSide(color: Colors.grey.shade200),
borderRadius: BorderRadius.circular(12),
),
child: ListTile(
leading: Container(
padding: const EdgeInsets.all(8),
decoration: BoxDecoration(
color: _getStatusColor(status).withOpacity(0.1),
shape: BoxShape.circle,
),
child: Icon(
Icons.local_shipping,
color: _getStatusColor(status),
size: 18,
),
),
title: Text(
schoolName,
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
),
subtitle: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const SizedBox(height: 4),
Text(
'Qté: ${_formatValue(quantityValue)} • $date',
style: const TextStyle(fontSize: 11),
),
const SizedBox(height: 2),
Container(
padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
decoration: BoxDecoration(
color: _getPaymentStatusColor(paymentStatus).withOpacity(0.1),
borderRadius: BorderRadius.circular(4),
),
child: Text(
paymentStatus == 'paid' ? 'Payé' : 'En attente',
style: TextStyle(
fontSize: 9,
color: _getPaymentStatusColor(paymentStatus),
fontWeight: FontWeight.bold,
),
),
),
],
),
trailing: Column(
mainAxisAlignment: MainAxisAlignment.center,
crossAxisAlignment: CrossAxisAlignment.end,
children: [
Text(
_formatValue(amountValue, isCurrency: true),
style: const TextStyle(
fontWeight: FontWeight.bold,
color: Colors.green,
fontSize: 13,
),
),
Text(
_getStatusText(status),
style: TextStyle(
fontSize: 9,
color: _getStatusColor(status),
fontWeight: FontWeight.w500,
),
),
],
),
),
);
} catch (e) {
return Container(
padding: const EdgeInsets.all(16),
color: Colors.red.shade50,
child: Text('Erreur à l\'index $index: $e'),
);
}
},
childCount: _recentDeliveries.length,
),
);
}

// 6. Liste des paiements récents
Widget _buildRecentPaymentsList() {
if (_recentPayments.isEmpty) {
return SliverToBoxAdapter(
child: Padding(
padding: const EdgeInsets.all(16),
child: Center(
child: Text(
'Aucun paiement récent',
style: TextStyle(color: Colors.grey[600]),
),
),
),
);
}

return SliverList(
delegate: SliverChildBuilderDelegate(
(context, index) {
try {
final payment = _recentPayments[index];

final method = payment['method']?.toString() ?? 'Espèces';
final date = payment['date']?.toString() ?? '--/--/----';
final amount = payment['amount'] ?? 0;
final school = payment['school']?.toString() ?? 'École';

// Convertir en nombre
double amountValue = 0;
if (amount is num) {
amountValue = amount.toDouble();
} else if (amount is String) {
amountValue = double.tryParse(amount) ?? 0;
}

return Card(
margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
elevation: 0,
shape: RoundedRectangleBorder(
side: BorderSide(color: Colors.grey.shade200),
borderRadius: BorderRadius.circular(12),
),
child: ListTile(
leading: Container(
padding: const EdgeInsets.all(8),
decoration: BoxDecoration(
color: Colors.green.withOpacity(0.1),
shape: BoxShape.circle,
),
child: Icon(
_getPaymentMethodIcon(method),
color: Colors.green,
size: 18,
),
),
title: Text(
school,
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
),
subtitle: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const SizedBox(height: 4),
Text(
'$method • $date',
style: const TextStyle(fontSize: 11),
),
],
),
trailing: Text(
_formatValue(amountValue, isCurrency: true),
style: const TextStyle(
fontWeight: FontWeight.bold,
color: Colors.green,
fontSize: 14,
),
),
),
);
} catch (e) {
return Container(
padding: const EdgeInsets.all(16),
color: Colors.red.shade50,
child: Text('Erreur à l\'index $index: $e'),
);
}
},
childCount: _recentPayments.length,
),
);
}

// 7. Liste des écoles récentes
Widget _buildRecentSchoolsList() {
if (_recentSchools.isEmpty) {
return SliverToBoxAdapter(
child: Padding(
padding: const EdgeInsets.all(16),
child: Center(
child: Text(
'Aucune école récente',
style: TextStyle(color: Colors.grey[600]),
),
),
),
);
}

return SliverList(
delegate: SliverChildBuilderDelegate(
(context, index) {
final school = _recentSchools[index];
final name = school['name']?.toString() ?? 'École';
final wilaya = school['wilaya']?.toString() ?? 'N/A';
final manager = school['manager']?.toString() ?? '';
final totalDeliveries = school['total_deliveries'] ?? 0;
final totalAmount = school['total_amount'] ?? 0;

return Card(
margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
elevation: 0,
shape: RoundedRectangleBorder(
side: BorderSide(color: Colors.grey.shade200),
borderRadius: BorderRadius.circular(12),
),
child: ListTile(
leading: Container(
padding: const EdgeInsets.all(8),
decoration: BoxDecoration(
color: Colors.purple.withOpacity(0.1),
shape: BoxShape.circle,
),
child: const Icon(
Icons.school,
color: Colors.purple,
size: 18,
),
),
title: Text(
name.length > 25 ? "${name.substring(0, 25)}..." : name,
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
),
subtitle: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const SizedBox(height: 4),
Text(
wilaya,
style: const TextStyle(fontSize: 11),
),
if (manager.isNotEmpty) ...[
const SizedBox(height: 2),
Text(
'Resp: $manager',
style: TextStyle(
fontSize: 10,
color: Colors.grey[600],
),
),
],
const SizedBox(height: 4),
Row(
children: [
Text(
'${_formatValue(totalDeliveries)} livr.',
style: TextStyle(
fontSize: 10,
color: Colors.blue.shade700,
fontWeight: FontWeight.w500,
),
),
const SizedBox(width: 10),
Text(
_formatValue(totalAmount, isCurrency: true),
style: TextStyle(
fontSize: 10,
color: Colors.green.shade700,
fontWeight: FontWeight.w500,
),
),
],
),
],
),
),
);
},
childCount: _recentSchools.length,
),
);
}

// 8. Carte des prévisions
Widget _buildForecastCard() {
return Card(
margin: const EdgeInsets.all(16),
elevation: 2,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
color: Colors.blue.shade50,
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
Icon(Icons.trending_up, color: Colors.blue.shade800),
const SizedBox(width: 8),
const Text(
'PRÉVISIONS',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.blue,
letterSpacing: 1.0,
),
),
],
),
const SizedBox(height: 12),
const Text(
'Fonctionnalité à venir',
style: TextStyle(
fontSize: 14,
color: Colors.grey,
),
),
],
),
),
);
}

// --- Widgets utilitaires ---

Widget _actionButton(IconData icon, String label, Color color, VoidCallback onTap) {
return InkWell(
onTap: onTap,
borderRadius: BorderRadius.circular(15),
child: Column(
children: [
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: color.withOpacity(0.1),
borderRadius: BorderRadius.circular(15),
),
child: Icon(icon, color: color, size: 28),
),
const SizedBox(height: 6),
Text(
label,
style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
textAlign: TextAlign.center,
),
],
),
);
}

Widget _buildMiniStatCard(String title, String value, IconData icon, Color color) {
return Container(
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(12),
border: Border.all(color: color.withOpacity(0.2), width: 1),
),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(icon, size: 20, color: color),
const SizedBox(height: 6),
Text(
value,
style: TextStyle(
fontSize: 14,
fontWeight: FontWeight.bold,
color: color,
),
),
const SizedBox(height: 4),
Text(
title,
style: const TextStyle(
fontSize: 10,
color: Colors.grey,
),
textAlign: TextAlign.center,
),
],
),
);
}

Widget _buildSmallStat(String title, String value) {
return Column(
children: [
Text(
value,
style: const TextStyle(
fontSize: 13,
fontWeight: FontWeight.bold,
color: Colors.blueGrey,
),
),
Text(
title,
style: const TextStyle(
fontSize: 9,
color: Colors.grey,
),
),
],
);
}

Widget _buildPeriodStat(String title, dynamic value, IconData icon, {bool isCurrency = false}) {
return Column(
children: [
Icon(icon, size: 14, color: Colors.blue),
const SizedBox(height: 4),
Text(
isCurrency ? _formatValue(value, isCurrency: true) : _formatValue(value),
style: const TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
),
),
Text(
title,
style: const TextStyle(
fontSize: 9,
color: Colors.grey,
),
),
],
);
}

// --- Méthodes utilitaires ---

Color _getStatusColor(String status) {
switch (status.toLowerCase()) {
case 'completed':
return Colors.green;
case 'in_progress':
return Colors.orange;
case 'pending':
return Colors.blue;
default:
return Colors.grey;
}
}

String _getStatusText(String status) {
switch (status.toLowerCase()) {
case 'completed':
return 'Terminée';
case 'in_progress':
return 'En cours';
case 'pending':
return 'En attente';
default:
return status;
}
}

Color _getPaymentStatusColor(String status) {
switch (status.toLowerCase()) {
case 'paid':
return Colors.green;
case 'partially_paid':
return Colors.orange;
case 'pending':
default:
return Colors.red;
}
}

IconData _getPaymentMethodIcon(String method) {
switch (method.toLowerCase()) {
case 'cash':
case 'espèces':
return Icons.money;
case 'check':
case 'chèque':
return Icons.receipt;
case 'transfer':
case 'virement':
return Icons.account_balance;
default:
return Icons.payment;
}
}

IconData _getPeriodIcon(String period) {
switch (period) {
case 'day':
return Icons.today;
case 'week':
return Icons.calendar_view_week;
case 'month':
return Icons.calendar_view_month;
case 'year':
return Icons.calendar_today;
default:
return Icons.timeline;
}
}
}
