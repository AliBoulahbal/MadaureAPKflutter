import 'package:flutter/material.dart';
import 'package:madaure/globals.dart';

class LoginScreen extends StatefulWidget {
final VoidCallback onLoginSuccess;

const LoginScreen({super.key, required this.onLoginSuccess});

@override
State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
final _formKey = GlobalKey<FormState>();
final _emailController = TextEditingController();
final _passwordController = TextEditingController();

bool _isLoading = false;
String? _errorMessage;
bool _obscurePassword = true;

@override
void dispose() {
_emailController.dispose();
_passwordController.dispose();
super.dispose();
}

Future<void> _login() async {
if (!_formKey.currentState!.validate()) return;

setState(() {
_isLoading = true;
_errorMessage = null;
});

try {
final email = _emailController.text.trim();
final password = _passwordController.text;

await apiService.login(email, password, 'flutter-app');

widget.onLoginSuccess();

// Afficher un message de succès
if (mounted) {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('Connexion réussie !'),
backgroundColor: Colors.green,
duration: Duration(seconds: 2),
),
);
}

} catch (e) {
setState(() {
_errorMessage = e.toString().replaceAll('Exception: ', '');
_isLoading = false;
});

ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text('Erreur: $_errorMessage'),
backgroundColor: Colors.red,
duration: const Duration(seconds: 3),
),
);
}
}

@override
Widget build(BuildContext context) {
return Scaffold(
body: Container(
decoration: const BoxDecoration(
gradient: LinearGradient(
begin: Alignment.topCenter,
end: Alignment.bottomCenter,
colors: [Colors.blue, Colors.lightBlueAccent],
),
),
child: Center(
child: SingleChildScrollView(
padding: const EdgeInsets.all(20.0),
child: Card(
elevation: 8,
shape: const RoundedRectangleBorder(
borderRadius: BorderRadius.all(Radius.circular(16)),
),
child: Padding(
padding: const EdgeInsets.all(30.0),
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
// Logo/Icon
const CircleAvatar(
radius: 50,
backgroundColor: Colors.blue,
child: Icon(
Icons.person,
size: 50,
color: Colors.white,
),
),

const SizedBox(height: 30),

// Titre
const Text(
'Madaure Distribution',
style: TextStyle(
fontSize: 24,
fontWeight: FontWeight.bold,
color: Colors.blue,
),
),

const SizedBox(height: 10),

const Text(
'Connexion Distributeur',
style: TextStyle(
fontSize: 16,
color: Colors.grey,
),
),

const SizedBox(height: 30),

// Formulaire
Form(
key: _formKey,
child: Column(
children: [
TextFormField(
controller: _emailController,
decoration: const InputDecoration(
labelText: 'Email',
prefixIcon: Icon(Icons.email),
border: OutlineInputBorder(
borderRadius: BorderRadius.all(Radius.circular(10)),
),
),
keyboardType: TextInputType.emailAddress,
validator: (value) {
if (value == null || value.isEmpty) {
return 'Veuillez entrer votre email';
}
if (!value.contains('@')) {
return 'Email invalide';
}
return null;
},
),

const SizedBox(height: 20),

TextFormField(
controller: _passwordController,
decoration: InputDecoration(
labelText: 'Mot de passe',
prefixIcon: const Icon(Icons.lock),
suffixIcon: IconButton(
icon: Icon(
_obscurePassword ? Icons.visibility : Icons.visibility_off,
),
onPressed: () {
setState(() {
_obscurePassword = !_obscurePassword;
});
},
),
border: const OutlineInputBorder(
borderRadius: BorderRadius.all(Radius.circular(10)),
),
),
obscureText: _obscurePassword,
validator: (value) {
if (value == null || value.isEmpty) {
return 'Veuillez entrer votre mot de passe';
}
if (value.length < 6) {
return 'Le mot de passe doit contenir au moins 6 caractères';
}
return null;
},
),
],
),
),

// Message d'erreur
if (_errorMessage != null) ...[
const SizedBox(height: 20),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.red.shade50,
borderRadius: const BorderRadius.all(Radius.circular(8)),
border: Border.all(color: Colors.red.shade200),
),
child: Row(
children: [
const Icon(Icons.error, color: Colors.red),
const SizedBox(width: 10),
Expanded(
child: Text(
_errorMessage!,
style: const TextStyle(color: Colors.red),
),
),
],
),
),
],

const SizedBox(height: 30),

// Bouton de connexion
SizedBox(
width: double.infinity,
height: 50,
child: ElevatedButton(
onPressed: _isLoading ? null : _login,
style: ElevatedButton.styleFrom(
backgroundColor: Colors.blue,
foregroundColor: Colors.white,
shape: const RoundedRectangleBorder(
borderRadius: BorderRadius.all(Radius.circular(10)),
),
elevation: 4,
),
child: _isLoading
? const SizedBox(
height: 20,
width: 20,
child: CircularProgressIndicator(
strokeWidth: 2,
valueColor: AlwaysStoppedAnimation(Colors.white),
),
)
    : const Text(
'Se connecter',
style: TextStyle(fontSize: 16),
),
),
),

const SizedBox(height: 20),

// Lien d'aide
TextButton(
onPressed: () {
showDialog(
context: context,
builder: (context) => AlertDialog(
title: const Text('Aide'),
content: const Text(
'Si vous avez oublié vos identifiants, '
'contactez l\'administrateur système.\n\n'
'Email: admin@example.com\n'
'Téléphone: 0770 00 00 00',
),
actions: [
TextButton(
onPressed: () => Navigator.pop(context),
child: const Text('OK'),
),
],
),
);
},
child: const Text(
'Besoin d\'aide ?',
style: TextStyle(color: Colors.blue),
),
),
],
),
),
),
),
),
),
);
}
}
