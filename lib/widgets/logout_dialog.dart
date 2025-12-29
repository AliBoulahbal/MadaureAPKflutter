import 'package:flutter/material.dart';

class LogoutDialog extends StatelessWidget {
final String title;
final String message;
final String? userRole;
final Function()? onLogout;
final Function()? onCancel;

const LogoutDialog({
super.key,
this.title = 'Déconnexion',
this.message = 'Voulez-vous vraiment vous déconnecter ?',
this.userRole,
this.onLogout,
this.onCancel,
});

@override
Widget build(BuildContext context) {
return AlertDialog(
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(16),
),
title: Row(
children: [
Container(
padding: const EdgeInsets.all(8),
decoration: BoxDecoration(
color: Colors.orange.withOpacity(0.1),
shape: BoxShape.circle,
),
child: const Icon(Icons.logout, color: Colors.orange, size: 24),
),
const SizedBox(width: 12),
Text(
title,
style: const TextStyle(
fontWeight: FontWeight.bold,
fontSize: 18,
),
),
],
),
content: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(message),
if (userRole != null) ...[
const SizedBox(height: 10),
Container(
padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
decoration: BoxDecoration(
color: Colors.grey[100],
borderRadius: BorderRadius.circular(8),
),
child: Text(
'Rôle: ${userRole!.toUpperCase()}',
style: const TextStyle(
fontSize: 12,
color: Colors.grey,
),
),
),
],
],
),
actions: [
TextButton(
onPressed: () {
if (onCancel != null) onCancel!();
Navigator.of(context).pop(false);
},
style: TextButton.styleFrom(
foregroundColor: Colors.grey,
padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
),
child: const Text('ANNULER'),
),
ElevatedButton(
style: ElevatedButton.styleFrom(
backgroundColor: Colors.orange,
foregroundColor: Colors.white,
padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(8),
),
),
onPressed: () {
if (onLogout != null) onLogout!();
Navigator.of(context).pop(true);
},
child: const Text('DÉCONNECTER'),
),
],
);
}
}
