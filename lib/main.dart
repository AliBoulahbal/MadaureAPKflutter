import 'package:flutter/material.dart';
import 'package:madaure/screens/auth_wrapper.dart';
import 'package:madaure/screens/add_delivery_screen.dart';
import 'package:madaure/screens/add_payment_screen.dart';
import 'package:madaure/screens/add_school_screen.dart';
import 'package:madaure/screens/payments_list_screen.dart';
import 'package:madaure/screens/admin_dashboard_screen.dart';
import 'globals.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Madaure Distribution',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/add-delivery': (context) => const AddDeliveryScreen(),
        '/add-payment': (context) => const AddPaymentScreen(),
        '/add-school': (context) => const AddSchoolScreen(),
        '/payments-list': (context) => const PaymentsListScreen(),
        '/admin-dashboard': (context) => const AdminDashboardScreen(user: null),
      },
    );
  }
}