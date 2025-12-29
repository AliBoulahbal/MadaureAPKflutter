import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import '../models/user.dart';
import '../models/delivery.dart';
import '../models/school.dart';
import '../models/payment.dart';

class ApiService {
// Configuration
final String baseUrl = "https://app.charisma-editions.com/api/v1";
String? _token;

// Cookies stockés
Map<String, String> _cookies = {};

// --- INITIALISATION ---
bool get isAuthenticated => _token != null && _token!.isNotEmpty;

Future<void> initToken() async {
try {
final prefs = await SharedPreferences.getInstance();
_token = prefs.getString('token');
print('🔑 Token initialisé: ${_token != null ? "Présent" : "Absent"}');
if (_token != null) {
print('🔍 Token stocké: $_token');
}
} catch (e) {
print('❌ Erreur initToken: $e');
_token = null;
}
}

// --- LOGIQUE DE REQUÊTE DE BASE ---
Future<http.Response> _makeRequest(String method, String endpoint, dynamic body) async {
final url = Uri.parse('$baseUrl/$endpoint');

final Map<String, String> headers = {
'Content-Type': 'application/json',
'Accept': 'application/json',
'X-Requested-With': 'XMLHttpRequest',
};

// APPROCHE 1: Essayer avec le token Bearer
if (_token != null && _token!.isNotEmpty) {
headers['Authorization'] = 'Bearer $_token';
print('🔑 Envoi du token Bearer');
}

// APPROCHE 2: Ajouter les cookies si disponibles
if (_cookies.isNotEmpty) {
final cookieString = _cookies.entries
    .map((entry) => '${entry.key}=${entry.value}')
    .join('; ');
headers['Cookie'] = cookieString;
print('🍪 Envoi des cookies: $cookieString');
}

try {
print("🌐 API Request: $method $url");

http.Response response;
if (method == 'POST') {
response = await http.post(
url,
headers: headers,
body: jsonEncode(body)
).timeout(const Duration(seconds: 30));
} else if (method == 'PUT') {
response = await http.put(
url,
headers: headers,
body: jsonEncode(body)
).timeout(const Duration(seconds: 30));
} else if (method == 'DELETE') {
response = await http.delete(
url,
headers: headers
).timeout(const Duration(seconds: 30));
} else {
response = await http.get(
url,
headers: headers
).timeout(const Duration(seconds: 30));
}

print("📡 API Response (${response.statusCode})");

// Extraire et sauvegarder les cookies de la réponse
_extractCookies(response);

if (response.statusCode == 401) {
print('⚠️ Body de l\'erreur 401: ${response.body}');

// ESSAI ALTERNATIF: Utiliser une approche différente
return await _tryAlternativeAuth(method, url, body);
}

if (response.statusCode >= 400) {
try {
final errorData = jsonDecode(response.body);
throw Exception(errorData['message'] ?? 'Erreur serveur (${response.statusCode})');
} catch (e) {
throw Exception('Erreur serveur (${response.statusCode})');
}
}

return response;
} catch (e) {
print("❌ API error: $e");
rethrow;
}
}

// Méthode alternative pour l'authentification
Future<http.Response> _tryAlternativeAuth(String method, Uri url, dynamic body) async {
print('🔄 Tentative avec approche alternative...');

// Essayer plusieurs combinaisons d'headers
final headersOptions = [
// Option 1: Token seul (sans Bearer)
    {
'Accept': 'application/json',
'Authorization': _token ?? '',
},
// Option 2: Avec X-CSRF-TOKEN (si nous l'avons)
    {
'Accept': 'application/json',
'X-CSRF-TOKEN': _cookies['XSRF-TOKEN'] ?? '',
'Authorization': 'Bearer $_token',
},
// Option 3: Headers minimaux
    {
'Accept': 'application/json',
},
];

for (var headers in headersOptions) {
try {
print('🔧 Test avec headers: $headers');

http.Response response;
if (method == 'GET') {
response = await http.get(url, headers: headers).timeout(const Duration(seconds: 10));
} else if (method == 'POST') {
response = await http.post(url, headers: headers, body: jsonEncode(body))
    .timeout(const Duration(seconds: 10));
} else {
continue;
}

print('🔄 Réponse alternative: ${response.statusCode}');

if (response.statusCode == 200) {
print('✅ Approche alternative réussie!');
return response;
}
} catch (e) {
print('⚠️ Échec tentative: $e');
}
}

throw Exception('Session expirée. Veuillez vous reconnecter.');
}

// Extraire les cookies de la réponse
void _extractCookies(http.Response response) {
final cookiesHeader = response.headers['set-cookie'];
if (cookiesHeader != null) {
print('🍪 Cookies reçus: $cookiesHeader');

// Parser les cookies
final cookieParts = cookiesHeader.split('; ');
for (var part in cookieParts) {
if (part.contains('=')) {
final keyValue = part.split('=');
if (keyValue.length == 2) {
_cookies[keyValue[0]] = keyValue[1];
}
}
}

print('📋 Cookies stockés: $_cookies');
}
}

// --- AUTHENTIFICATION ---
Future<Map<String, dynamic>> login(String email, String password, [String? device]) async {
try {
print('🔐 Tentative de connexion...');

// Nettoyer les anciens cookies
_cookies.clear();

final response = await http.post(
Uri.parse('$baseUrl/login'),
headers: {
'Content-Type': 'application/json',
'Accept': 'application/json',
},
body: jsonEncode({
'email': email.trim(),
'password': password,
'device_name': device ?? 'flutter-mobile',
}),
).timeout(const Duration(seconds: 30));

print("📡 Login Response (${response.statusCode})");
print("📋 Response body: ${response.body}");

// Extraire les cookies de la réponse de login
_extractCookies(response);

final data = jsonDecode(response.body) as Map<String, dynamic>;

if (response.statusCode == 200) {
if (data['token'] != null) {
final token = data['token'] as String;
final prefs = await SharedPreferences.getInstance();
await prefs.setString('token', token);
_token = token;

print('✅ Connexion réussie');
print('🔑 Token reçu: $token');

return data;
} else {
throw Exception('Token non trouvé dans la réponse');
}
} else if (response.statusCode == 401) {
throw Exception('Email ou mot de passe incorrect');
} else if (response.statusCode == 422) {
final errors = data['errors'] ?? data['message'];
throw Exception(errors.toString());
} else {
throw Exception(data['message'] ?? 'Erreur de connexion (${response.statusCode})');
}
} catch (e) {
print('❌ Erreur login: $e');
rethrow;
}
}

// --- MÉTHODES D'AUTHENTIFICATION ---
Future<Map<String, dynamic>> fetchUserProfile() async {
try {
final response = await _makeRequest('GET', 'auth/user', null);

if (response.statusCode == 200) {
final data = jsonDecode(response.body) as Map<String, dynamic>;
return data;
}

throw Exception('Impossible de charger le profil utilisateur');
} catch (e) {
print('❌ Erreur fetchUserProfile: $e');
rethrow;
}
}

// --- DÉCONNEXION AMÉLIORÉE ---
Future<void> logout() async {
print('🚪 Début de la déconnexion...');

try {
// Essayer de faire le logout API seulement si nous avons un token
if (_token != null && _token!.isNotEmpty) {
try {
print('🌐 Appel API de déconnexion...');
await _makeRequest('POST', 'auth/logout', null).timeout(const Duration(seconds: 5));
print('✅ Déconnexion API réussie');
} catch (e) {
print('⚠️ Erreur lors du logout API: $e');
// Continuer quand même à nettoyer localement
}
} else {
print('ℹ️ Aucun token trouvé, nettoyage local seulement');
}
} finally {
// Toujours nettoyer le token localement
await _clearToken();
}
}

Future<void> _clearToken() async {
try {
final prefs = await SharedPreferences.getInstance();
await prefs.remove('token');
_token = null;
_cookies.clear();
print('🗑️ Token et cookies supprimés localement');
} catch (e) {
print('❌ Erreur suppression token local: $e');
}
}

// --- DASHBOARDS ---
Future<Map<String, dynamic>> fetchDistributorDashboard() async {
try {
final response = await _makeRequest('GET', 'dashboard/distributor-stats', null);
final data = jsonDecode(response.body) as Map<String, dynamic>;

if (data['success'] == true) {
print('✅ Dashboard distributeur chargé avec succès');
return data;
} else {
throw Exception(data['message'] ?? 'Format de réponse incorrect');
}
} catch (e) {
print('❌ Erreur fetchDistributorDashboard: $e');
rethrow;
}
}

Future<Map<String, dynamic>> fetchAdminDashboard() async {
try {
final response = await _makeRequest('GET', 'dashboard/admin-dashboard', null);

if (response.statusCode == 200) {
final Map<String, dynamic> data = jsonDecode(response.body);

if (data['success'] == true) {
final Map<String, dynamic> dashboardData = data['data'] as Map<String, dynamic>;
return dashboardData;
} else {
throw Exception('Format de réponse incorrect');
}
} else {
throw Exception('Erreur serveur: ${response.statusCode}');
}
} catch (e) {
print('💥 ERREUR fetchAdminDashboard: $e');
rethrow;
}
}

Future<Map<String, dynamic>> fetchAdminDashboardComplete() async {
try {
final response = await _makeRequest('GET', 'dashboard/admin-stats', null);
final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
return data;
} catch (e) {
print('❌ Erreur fetchAdminDashboardComplete: $e');
rethrow;
}
}

// --- ÉCOLES ---
Future<dynamic> fetchSchools() async {
try {
final response = await _makeRequest('GET', 'schools', null);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur fetchSchools: $e');
throw Exception('Impossible de charger les écoles');
}
}

Future<List<String>> fetchWilayas() async {
try {
final response = await _makeRequest('GET', 'schools/wilayas', null);

if (response.statusCode == 200) {
final dynamic data = jsonDecode(response.body);

if (data is Map && data.containsKey('wilayas')) {
return List<String>.from(data['wilayas'] as List);
} else if (data is List) {
return List<String>.from(data as List);
} else if (data is Map && data.containsKey('data')) {
return List<String>.from(data['data'] as List);
}
}

throw Exception('Format de réponse invalide pour les wilayas');
} catch (e) {
print('❌ Erreur fetchWilayas: $e');
rethrow;
}
}

Future<List<String>> getCommunesByWilaya(String wilaya) async {
try {
final response = await _makeRequest('GET', 'schools/communes/$wilaya', null);

if (response.statusCode == 200) {
final dynamic data = jsonDecode(response.body);

if (data is Map && data.containsKey('communes')) {
return List<String>.from(data['communes'] as List);
} else if (data is List) {
return List<String>.from(data as List);
} else if (data is Map && data.containsKey('data')) {
return List<String>.from(data['data'] as List);
}
}

throw Exception('Format de réponse invalide pour les communes');
} catch (e) {
print('❌ Erreur getCommunesByWilaya: $e');
rethrow;
}
}

Future<dynamic> addSchool(Map<String, dynamic> schoolData) async {
try {
final response = await _makeRequest('POST', 'schools', schoolData);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur addSchool: $e');
rethrow;
}
}

// --- LIVRAISONS ---
Future<List<Delivery>> fetchDeliveries() async {
try {
final response = await _makeRequest('GET', 'deliveries', null);
final data = jsonDecode(response.body) as Map<String, dynamic>;

if (data['success'] == true && data.containsKey('deliveries')) {
final deliveriesData = data['deliveries'] as List<dynamic>;
final List<Delivery> deliveries = [];

for (var item in deliveriesData) {
try {
if (item is Map<String, dynamic>) {
final delivery = Delivery.fromJson(item);
deliveries.add(delivery);
}
} catch (e) {
print('❌ Erreur parsing livraison: $e, item: $item');
}
}

return deliveries;
} else {
throw Exception(data['message'] ?? 'Format de réponse incorrect');
}
} catch (e) {
print('❌ Erreur fetchDeliveries: $e');
throw Exception('Impossible de charger les livraisons: $e');
}
}

Future<dynamic> fetchDeliveriesRaw() async {
try {
final response = await _makeRequest('GET', 'deliveries/raw', null);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur fetchDeliveriesRaw: $e');
throw Exception('Impossible de charger les livraisons brutes');
}
}

Future<dynamic> addDelivery(Map<String, dynamic> deliveryData) async {
try {
final response = await _makeRequest('POST', 'deliveries', deliveryData);
final data = jsonDecode(response.body) as Map<String, dynamic>;

if (data['success'] == true) {
return true;
} else {
throw Exception(data['message'] ?? 'Échec de l\'enregistrement');
}
} catch (e) {
print('❌ Erreur addDelivery: $e');
rethrow;
}
}

// --- PAIEMENTS ---
Future<dynamic> fetchPayments() async {
try {
final response = await _makeRequest('GET', 'payments', null);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur fetchPayments: $e');
throw Exception('Impossible de charger les paiements');
}
}

Future<dynamic> addPayment(Map<String, dynamic> paymentData) async {
try {
final response = await _makeRequest('POST', 'payments', paymentData);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur addPayment: $e');
rethrow;
}
}

// --- GÉOLOCALISATION ---
Future<Position> getCurrentLocation() async {
try {
bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
if (!serviceEnabled) {
throw Exception('Les services de localisation sont désactivés.');
}

LocationPermission permission = await Geolocator.checkPermission();
if (permission == LocationPermission.denied) {
permission = await Geolocator.requestPermission();
if (permission == LocationPermission.denied) {
throw Exception('Les permissions de localisation ont été refusées.');
}
}

if (permission == LocationPermission.deniedForever) {
throw Exception('Les permissions de localisation sont définitivement refusées.');
}

final position = await Geolocator.getCurrentPosition(
desiredAccuracy: LocationAccuracy.medium,
);

print('📍 Position obtenue: ${position.latitude}, ${position.longitude}');
return position;
} catch (e) {
print('❌ Erreur getCurrentLocation: $e');
rethrow;
}
}

// --- UTILITAIRES ---
Future<Map<String, dynamic>> testConnection() async {
try {
final response = await _makeRequest('GET', 'test', null);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur testConnection: $e');
return {'success': false, 'message': e.toString()};
}
}

// --- MÉTHODES POUR DISTRIBUTEURS ---
Future<Map<String, dynamic>> fetchDistributorStats() async {
try {
final response = await _makeRequest('GET', 'distributors/stats', null);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur fetchDistributorStats: $e');
rethrow;
}
}

Future<dynamic> fetchDistributorDeliveries() async {
try {
final response = await _makeRequest('GET', 'deliveries/distributor', null);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur fetchDistributorDeliveries: $e');
throw Exception('Impossible de charger vos livraisons');
}
}

Future<dynamic> fetchDistributorPayments() async {
try {
final response = await _makeRequest('GET', 'payments/distributor', null);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur fetchDistributorPayments: $e');
throw Exception('Impossible de charger vos paiements');
}
}

// --- KIOSQUES ---
Future<dynamic> addKiosk(Map<String, dynamic> kioskData) async {
try {
final response = await _makeRequest('POST', 'kiosks', kioskData);
return jsonDecode(response.body);
} catch (e) {
print('❌ Erreur addKiosk: $e');
rethrow;
}
}

// --- MÉTHODE DEBUG ---
Future<Map<String, dynamic>> debugToken() async {
print('\n🔍 DEBUG COMPLET DU TOKEN 🔍');

if (_token == null) {
return {'error': 'Aucun token disponible'};
}

final results = {};

// Test 1: Vérifier le format du token
print('1. Analyse du token: $_token');
print('   Longueur: ${_token!.length} caractères');
print('   Contient "|": ${_token!.contains('|')}');
print('   Contient "Bearer": ${_token!.contains('Bearer')}');

// Test 2: Essayer différentes formulations
final testUrls = [
'https://app.charisma-editions.com/api/v1/auth/user',
'https://app.charisma-editions.com/api/v1/user',
'https://app.charisma-editions.com/api/v1/profile',
];

final headerVariations = [
{'Authorization': 'Bearer $_token'},
{'Authorization': 'Bearer $_token', 'Accept': 'application/json'},
{'Authorization': '$_token'}, // Sans Bearer
    {'Authorization': 'Bearer $_token', 'X-Requested-With': 'XMLHttpRequest'},
];

for (var url in testUrls) {
print('\n🔗 Test URL: $url');
results[url] = {};

for (var headers in headerVariations) {
try {
final variationName = headers.keys.join(',');
print('   Headers: $variationName');

final response = await http.get(
Uri.parse(url),
headers: headers,
).timeout(const Duration(seconds: 10));

print('   → Status: ${response.statusCode}');
results[url][variationName] = {
'status': response.statusCode,
'body': response.statusCode == 200 ? 'SUCCESS' : response.body,
};

if (response.statusCode == 200) {
print('   ✅ SUCCÈS!');
return {
'success': true,
'working_url': url,
'working_headers': headers,
'token': _token,
};
}
} catch (e) {
print('   → Erreur: $e');
results[url][headers.keys.join(',')] = {'error': e.toString()};
}
}
}

return {
'success': false,
'message': 'Aucune combinaison n\'a fonctionné',
'debug_results': results,
'token': _token,
};
}
}
