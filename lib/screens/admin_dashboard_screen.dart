import 'package:flutter/material.dart';
import 'package:madaure/globals.dart';
import 'package:madaure/models/user.dart';
import 'package:madaure/widgets/logout_dialog.dart';

// --- IMPORTS DES ÉCRANS D'ACTION ---
import 'package:madaure/screens/add_delivery_screen.dart';
import 'package:madaure/screens/add_payment_screen.dart';
// Assurez-vous d'avoir créé ces fichiers dans le dossier screens/admin/
import 'package:madaure/screens/admin/add_school_screen.dart';
import 'package:madaure/screens/admin/add_kiosk_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
final User? user;
const AdminDashboardScreen({super.key, this.user});

@override
State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
// Données du dashboard
Map<String, dynamic>? _data;
List<dynamic> _topDistributors = [];
List<dynamic> _topSchools = [];
List<dynamic> _recentDeliveries = [];
List<dynamic> _wilayaStats = [];

bool _isLoading = true;
String? _errorMessage;

@override
void initState() {
super.initState();
_loadDashboardData();
}

Future<void> _loadDashboardData() async {
if (!mounted) return;
setState(() {
_isLoading = true;
_errorMessage = null;
});

try {
final response = await apiService.fetchAdminDashboard();

if (mounted) {
setState(() {
// Le backend Laravel renvoie les données directement ou dans 'data'
_data = response;

// Extraire les sections spécifiques
_topDistributors = _data?['topDistributors'] ?? [];
_topSchools = _data?['topSchools'] ?? [];
_recentDeliveries = _data?['recentDeliveries'] ?? [];
_wilayaStats = _data?['wilayaStats'] ?? [];

_isLoading = false;
});
}
} catch (e) {
print("❌ Erreur chargement dashboard admin: $e");
if (mounted) {
setState(() {
_errorMessage = e.toString();
_isLoading = false;
});
}
}
}

// Navigation vers les écrans d'ajout avec rafraîchissement au retour
void _navigateToAdd(Widget screen) async {
final result = await Navigator.push(
context,
MaterialPageRoute(builder: (context) => screen),
);
// Si l'écran retourne "true" (succès), on recharge les données
if (result == true) {
_loadDashboardData();
}
}

// Méthode utilitaire pour formater les valeurs
String _formatValue(dynamic value, {bool isCurrency = false}) {
if (value == null) return isCurrency ? "0 DA" : "0";

num? numericValue;
if (value is num) {
numericValue = value;
} else if (value is String) {
if (value.isEmpty) return isCurrency ? "0 DA" : "0";
try {
numericValue = num.tryParse(value);
} catch (e) {
return value;
}
if (numericValue == null) return value;
} else {
return value.toString();
}

if (isCurrency) {
// Formatage simple pour l'argent (milliers séparés par espace si besoin, ici simple)
return "${numericValue!.toStringAsFixed(0)} DA";
} else {
return numericValue!.toStringAsFixed(0);
}
}

// Méthode pour gérer la déconnexion
Future<void> _handleLogout() async {
final result = await showDialog<bool>(
context: context,
builder: (context) => LogoutDialog(
title: 'Déconnexion Administrateur',
message: 'Voulez-vous vous déconnecter de votre compte administrateur ?',
userRole: 'admin',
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

@override
Widget build(BuildContext context) {
return Scaffold(
backgroundColor: Colors.grey[50],
appBar: AppBar(
title: const Text('Tableau de Bord Admin'),
centerTitle: true,
elevation: 0,
backgroundColor: Colors.indigo,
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
),
body: _isLoading
? const Center(child: CircularProgressIndicator())
    : _errorMessage != null
? Center(
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
const Icon(Icons.error_outline, color: Colors.red, size: 50),
const SizedBox(height: 16),
Text(
'Erreur de chargement',
style: TextStyle(
fontSize: 18,
color: Colors.grey[700],
fontWeight: FontWeight.bold,
),
),
const SizedBox(height: 10),
Padding(
padding: const EdgeInsets.symmetric(horizontal: 32),
child: Text(
_errorMessage!,
textAlign: TextAlign.center,
style: TextStyle(color: Colors.grey[600]),
),
),
const SizedBox(height: 20),
ElevatedButton(
onPressed: _loadDashboardData,
child: const Text('Réessayer'),
),
],
),
)
    : RefreshIndicator(
onRefresh: _loadDashboardData,
child: ListView(
padding: const EdgeInsets.all(16),
children: [
// 1. CARTE D'ACCUEIL ADMIN
_buildAdminWelcomeCard(),
const SizedBox(height: 20),

// 2. ACTIONS RAPIDES (NOUVEAU)
_buildQuickActions(),
const SizedBox(height: 20),

// 3. STATISTIQUES GLOBALES
_buildGlobalStatsCard(),
const SizedBox(height: 20),

// 4. STATS PAR CATÉGORIES
_buildCategoryStatsGrid(),
const SizedBox(height: 20),

// 5. TOP DISTRIBUTEURS
if (_topDistributors.isNotEmpty) ...[
_buildSectionTitle('TOP DISTRIBUTEURS'),
const SizedBox(height: 10),
_buildTopDistributorsList(),
const SizedBox(height: 20),
],

// 6. TOP ÉCOLES
if (_topSchools.isNotEmpty) ...[
_buildSectionTitle('TOP ÉCOLES'),
const SizedBox(height: 10),
_buildTopSchoolsList(),
const SizedBox(height: 20),
],

// 7. DERNIÈRES LIVRAISONS
if (_recentDeliveries.isNotEmpty) ...[
_buildSectionTitle('DERNIÈRES LIVRAISONS'),
const SizedBox(height: 10),
_buildRecentDeliveriesList(),
const SizedBox(height: 20),
],

// 8. STATISTIQUES PAR WILAYA
if (_wilayaStats.isNotEmpty) ...[
_buildSectionTitle('DISTRIBUTION PAR WILAYA'),
const SizedBox(height: 10),
_buildWilayaStatsList(),
const SizedBox(height: 20),
],

const SizedBox(height: 40),
],
),
),
);
}

// --- WIDGETS ---

// 1. Carte de bienvenue
Widget _buildAdminWelcomeCard() {
final adminName = widget.user?.name ?? 'Administrateur';
final role = widget.user?.role ?? 'admin';

return Card(
elevation: 4,
shadowColor: Colors.indigo.withOpacity(0.3),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
color: Colors.indigo,
child: Padding(
padding: const EdgeInsets.all(20),
child: Column(
children: [
Row(
children: [
Container(
padding: const EdgeInsets.all(2),
decoration: const BoxDecoration(
color: Colors.white,
shape: BoxShape.circle,
),
child: const CircleAvatar(
radius: 28,
backgroundColor: Colors.indigoAccent,
child: Icon(Icons.admin_panel_settings, size: 30, color: Colors.white),
),
),
const SizedBox(width: 16),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Bonjour, $adminName',
style: const TextStyle(
fontSize: 20,
fontWeight: FontWeight.bold,
color: Colors.white,
),
),
const SizedBox(height: 4),
Container(
padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
decoration: BoxDecoration(
color: Colors.white.withOpacity(0.2),
borderRadius: BorderRadius.circular(4),
),
child: Text(
role.toUpperCase(),
style: const TextStyle(
fontSize: 10,
color: Colors.white,
letterSpacing: 1.2,
fontWeight: FontWeight.bold,
),
),
),
],
),
),
],
),
],
),
),
);
}

// 2. Actions Rapides (NOUVEAU)
Widget _buildQuickActions() {
return Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
_buildSectionTitle('ACTIONS RAPIDES'),
const SizedBox(height: 12),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Expanded(
child: _buildActionButton(
icon: Icons.school,
label: 'Nouvelle\nÉcole',
color: Colors.purple,
onTap: () => _navigateToAdd(const AddSchoolScreen()),
),
),
const SizedBox(width: 8),
Expanded(
child: _buildActionButton(
icon: Icons.store,
label: 'Nouveau\nKiosque',
color: Colors.orange,
onTap: () => _navigateToAdd(const AddKioskScreen()),
),
),
const SizedBox(width: 8),
Expanded(
child: _buildActionButton(
icon: Icons.local_shipping,
label: 'Nouvelle\nLivraison',
color: Colors.blue,
onTap: () => _navigateToAdd(const AddDeliveryScreen()),
),
),
const SizedBox(width: 8),
Expanded(
child: _buildActionButton(
icon: Icons.attach_money,
label: 'Nouveau\nPaiement',
color: Colors.green,
onTap: () => _navigateToAdd(const AddPaymentScreen()),
),
),
],
),
],
);
}

Widget _buildActionButton({
required IconData icon,
required String label,
required Color color,
required VoidCallback onTap,
}) {
return InkWell(
onTap: onTap,
borderRadius: BorderRadius.circular(12),
child: Container(
padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(12),
border: Border.all(color: Colors.grey.shade200),
boxShadow: [
BoxShadow(
color: Colors.grey.shade100,
blurRadius: 4,
offset: const Offset(0, 2),
),
],
),
child: Column(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Container(
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: color.withOpacity(0.1),
shape: BoxShape.circle,
),
child: Icon(icon, color: color, size: 24),
),
const SizedBox(height: 8),
Text(
label,
textAlign: TextAlign.center,
style: TextStyle(
fontSize: 11,
fontWeight: FontWeight.w600,
color: Colors.grey[800],
height: 1.2,
),
),
],
),
),
);
}

// 3. Statistiques Globales
Widget _buildGlobalStatsCard() {
final totalCards = _data?['totalCards'] ?? 0;
final totalExpected = _data?['totalExpected'] ?? 0;
final totalPaid = _data?['totalPaid'] ?? 0;
final remaining = _data?['remaining'] ?? 0;

final totalExpectedNum = totalExpected is num ? totalExpected : (num.tryParse(totalExpected.toString()) ?? 0);
final totalPaidNum = totalPaid is num ? totalPaid : (num.tryParse(totalPaid.toString()) ?? 0);

// Calcul sécurisé du pourcentage
double progress = 0.0;
if (totalExpectedNum > 0) {
progress = (totalPaidNum / totalExpectedNum).clamp(0.0, 1.0).toDouble();
}

return Card(
elevation: 3,
shadowColor: Colors.black12,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
child: Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
"VUE D'ENSEMBLE FINANCIÈRE",
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: Colors.grey,
letterSpacing: 1.0,
),
),
Icon(Icons.pie_chart, size: 16, color: Colors.grey[400]),
],
),
const SizedBox(height: 16),

Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
crossAxisAlignment: CrossAxisAlignment.end,
children: [
const Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text("Chiffre d'Affaires", style: TextStyle(color: Colors.grey)),
SizedBox(height: 4),
Text("Total attendu", style: TextStyle(fontSize: 11, color: Colors.grey)),
],
),
Text(
_formatValue(totalExpected, isCurrency: true),
style: const TextStyle(
fontSize: 22,
fontWeight: FontWeight.bold,
color: Colors.indigo,
),
),
],
),

const SizedBox(height: 16),
const Divider(),
const SizedBox(height: 16),

Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
_buildMiniStat(
title: "Cartes totales",
value: _formatValue(totalCards),
color: Colors.blue,
icon: Icons.style,
),
_buildMiniStat(
title: "Perçu",
value: _formatValue(totalPaid, isCurrency: true),
color: Colors.green,
icon: Icons.check_circle,
),
_buildMiniStat(
title: "Restant dû",
value: _formatValue(remaining, isCurrency: true),
color: Colors.orange,
icon: Icons.pending,
),
],
),

const SizedBox(height: 20),

const Text("Taux de recouvrement", style: TextStyle(color: Colors.grey, fontSize: 12)),
const SizedBox(height: 8),
ClipRRect(
borderRadius: BorderRadius.circular(4),
child: LinearProgressIndicator(
value: progress,
backgroundColor: Colors.grey[200],
color: Colors.green,
minHeight: 8,
),
),
const SizedBox(height: 8),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text(
"${(progress * 100).toStringAsFixed(1)}%",
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
),
Text(
"${_formatValue(totalPaid, isCurrency: true)} / ${_formatValue(totalExpected, isCurrency: true)}",
style: const TextStyle(fontSize: 12, color: Colors.grey),
),
],
),
],
),
),
);
}

// 4. Grid de Stats par Catégorie
Widget _buildCategoryStatsGrid() {
final totalDeliveries = _data?['totalDeliveries'] ?? 0;
final distributorCount = _data?['distributorCount'] ?? 0;
final schoolCount = _data?['schoolCount'] ?? 0;
final kioskCount = _data?['kioskCount'] ?? 0;

return GridView.count(
shrinkWrap: true,
physics: const NeverScrollableScrollPhysics(),
crossAxisCount: 2,
mainAxisSpacing: 12,
crossAxisSpacing: 12,
childAspectRatio: 1.5,
children: [
_buildStatCard(
title: "Livraisons",
value: _formatValue(totalDeliveries),
icon: Icons.local_shipping,
color: Colors.blue,
subtitle: "Commandes",
),
_buildStatCard(
title: "Distributeurs",
value: _formatValue(distributorCount),
icon: Icons.people,
color: Colors.green,
subtitle: "Actifs",
),
_buildStatCard(
title: "Écoles",
value: _formatValue(schoolCount),
icon: Icons.school,
color: Colors.purple,
subtitle: "Partenaires",
),
_buildStatCard(
title: "Kiosques",
value: _formatValue(kioskCount),
icon: Icons.store,
color: Colors.orange,
subtitle: "Points vente",
),
],
);
}

// 5. Liste Top Distributeurs
Widget _buildTopDistributorsList() {
return Card(
elevation: 2,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: Padding(
padding: const EdgeInsets.all(12),
child: Column(
children: _topDistributors.map<Widget>((distributor) {
final name = distributor['user']?['name'] ?? 'Distributeur';
final wilaya = distributor['wilaya'] ?? 'N/A';
final deliveriesCount = distributor['deliveries_count'] ?? 0;
final totalDelivered = distributor['total_delivered'] ?? 0;
final totalDue = distributor['total_due'] ?? 0;

final totalDeliveredNum = totalDelivered is num ? totalDelivered : (num.tryParse(totalDelivered.toString()) ?? 0);
final totalDueNum = totalDue is num ? totalDue : (num.tryParse(totalDue.toString()) ?? 0);

return Padding(
padding: const EdgeInsets.only(bottom: 12.0),
child: Row(
children: [
Container(
width: 40,
height: 40,
decoration: BoxDecoration(
color: Colors.blue.shade50,
shape: BoxShape.circle,
),
alignment: Alignment.center,
child: Text(
"${_topDistributors.indexOf(distributor) + 1}",
style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
),
),
const SizedBox(width: 12),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
const SizedBox(height: 2),
Text("$wilaya • $deliveriesCount livr.", style: TextStyle(fontSize: 11, color: Colors.grey[600])),
],
),
),
Column(
crossAxisAlignment: CrossAxisAlignment.end,
children: [
Text(
"${totalDeliveredNum.toStringAsFixed(0)} DA",
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.green),
),
if (totalDueNum > 0)
Text(
"Reste: ${totalDueNum.toStringAsFixed(0)}",
style: const TextStyle(fontSize: 10, color: Colors.orange, fontWeight: FontWeight.bold),
),
],
),
],
),
);
}).toList(),
),
),
);
}

// 6. Liste Top Écoles
Widget _buildTopSchoolsList() {
return Card(
elevation: 2,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: Padding(
padding: const EdgeInsets.all(12),
child: Column(
children: _topSchools.map<Widget>((school) {
final name = school['name'] ?? 'École';
final wilaya = school['wilaya'] ?? 'N/A';
final totalDelivered = school['total_delivered'] ?? 0;
final totalDeliveredNum = totalDelivered is num ? totalDelivered : (num.tryParse(totalDelivered.toString()) ?? 0);

return Padding(
padding: const EdgeInsets.only(bottom: 10.0),
child: Row(
children: [
Container(
width: 36,
height: 36,
decoration: BoxDecoration(
color: Colors.purple.shade50,
shape: BoxShape.circle,
),
child: const Icon(Icons.school, size: 18, color: Colors.purple),
),
const SizedBox(width: 12),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
Text(wilaya, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
],
),
),
Text(
"${totalDeliveredNum.toStringAsFixed(0)} DA",
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.purple),
),
],
),
);
}).toList(),
),
),
);
}

// 7. Liste Dernières Livraisons
Widget _buildRecentDeliveriesList() {
return Card(
elevation: 2,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: Padding(
padding: const EdgeInsets.all(12),
child: Column(
children: _recentDeliveries.map<Widget>((delivery) {
final schoolName = delivery['school']?['name'] ?? 'École';
final distributorName = delivery['distributor']?['user']?['name'] ?? 'Distributeur';
final quantity = delivery['quantity'] ?? 0;
final totalPrice = delivery['total_price'] ?? 0;
final date = delivery['delivery_date']?.toString().split('T')[0] ?? '';

final quantityNum = quantity is num ? quantity : (num.tryParse(quantity.toString()) ?? 0);
final totalPriceNum = totalPrice is num ? totalPrice : (num.tryParse(totalPrice.toString()) ?? 0);

return Container(
margin: const EdgeInsets.only(bottom: 12),
child: Row(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Container(
padding: const EdgeInsets.all(8),
decoration: BoxDecoration(
color: Colors.blue.shade50,
borderRadius: BorderRadius.circular(8),
),
child: const Icon(Icons.inventory_2, size: 16, color: Colors.blue),
),
const SizedBox(width: 12),
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(schoolName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
const SizedBox(height: 2),
Text("Par: $distributorName • $date", style: TextStyle(fontSize: 11, color: Colors.grey[600])),
],
),
),
Column(
crossAxisAlignment: CrossAxisAlignment.end,
children: [
Text(
"${quantityNum.toInt()} cartes",
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87),
),
Text(
"${totalPriceNum.toStringAsFixed(0)} DA",
style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold),
),
],
),
],
),
);
}).toList(),
),
),
);
}

// 8. Stats Wilaya
Widget _buildWilayaStatsList() {
return Card(
elevation: 2,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: Padding(
padding: const EdgeInsets.all(12),
child: Column(
children: _wilayaStats.map<Widget>((wilaya) {
final name = wilaya['wilaya'] ?? 'Inconnue';
final count = wilaya['distributor_count'] ?? 0;

return Padding(
padding: const EdgeInsets.only(bottom: 8.0),
child: Row(
children: [
const Icon(Icons.location_on, size: 16, color: Colors.orange),
const SizedBox(width: 8),
Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w500))),
Container(
padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
decoration: BoxDecoration(
color: Colors.orange.shade100,
borderRadius: BorderRadius.circular(12),
),
child: Text(
"$count distrib.",
style: TextStyle(fontSize: 11, color: Colors.orange.shade900, fontWeight: FontWeight.bold),
),
),
],
),
);
}).toList(),
),
),
);
}

// Helpers UI
Widget _buildSectionTitle(String title) {
return Row(
children: [
Container(width: 4, height: 16, decoration: BoxDecoration(color: Colors.indigo, borderRadius: BorderRadius.circular(2))),
const SizedBox(width: 8),
Text(
title,
style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[800], letterSpacing: 0.5),
),
],
);
}

Widget _buildStatCard({
required String title,
required String value,
required IconData icon,
required Color color,
required String subtitle,
}) {
return Card(
elevation: 2,
shadowColor: color.withOpacity(0.2),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
child: Padding(
padding: const EdgeInsets.all(12),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
mainAxisAlignment: MainAxisAlignment.center,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Container(
padding: const EdgeInsets.all(8),
decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
child: Icon(icon, color: color, size: 20),
),
Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
],
),
const Spacer(),
Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
Text(subtitle, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
],
),
),
);
}

Widget _buildMiniStat({
required String title,
required String value,
required Color color,
required IconData icon,
}) {
return Column(
children: [
Icon(icon, color: color, size: 20),
const SizedBox(height: 4),
Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
Text(title, style: const TextStyle(fontSize: 10, color: Colors.grey)),
],
);
}
}
