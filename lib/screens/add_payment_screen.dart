import 'package:flutter/material.dart';
import 'package:madaure/globals.dart';
import 'package:madaure/models/delivery.dart';

class AddPaymentScreen extends StatefulWidget {
  const AddPaymentScreen({super.key});

  @override
  State<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends State<AddPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  List<Delivery> _deliveries = [];
  int? _selectedDeliveryId;
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadDeliveries();
  }

  Future<void> _loadDeliveries() async {
    setState(() => _isLoading = true);
    try {
      // fetchDeliveries retourne une List<Delivery>
      final List<Delivery> deliveries = await apiService.fetchDeliveries();
      print("✅ ${deliveries.length} livraisons chargées");

      // Filtrer les livraisons qui ont un solde restant
      final unpaidDeliveries = deliveries.where((delivery) {
        // Vérifier le statut de paiement et le solde restant
        final paymentStatus = (delivery.paymentStatus ?? 'unpaid').toLowerCase();
        final remainingAmount = delivery.remainingAmount;

        // Inclure seulement les livraisons non payées ou partiellement payées
        return paymentStatus != 'paid' && remainingAmount > 0;
      }).toList();

      setState(() {
        _deliveries = unpaidDeliveries;
        _isLoading = false;
      });

      print("✅ ${_deliveries.length} livraisons non payées trouvées");

      if (_deliveries.isEmpty) {
        print("ℹ️ Toutes les livraisons sont payées ou aucun solde restant");
      }

    } catch (e) {
      print("❌ Erreur chargement livraisons: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de chargement: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  // Méthode pour obtenir le nom de l'école
  String _getSchoolName(Delivery delivery) {
    // Vérifier si la livraison a un objet school
    if (delivery.school != null) {
      return delivery.school!.name;
    }

    // Sinon, essayer d'autres propriétés
    if (delivery.schoolName.isNotEmpty) {
      return delivery.schoolName;
    }

    // En dernier recours, utiliser l'ID
    return 'École #${delivery.schoolId}';
  }

  // Méthode pour obtenir la wilaya
  String _getWilaya(Delivery delivery) {
    if (delivery.wilaya != null && delivery.wilaya!.isNotEmpty) {
      return delivery.wilaya!;
    }

    if (delivery.school != null && delivery.school!.wilaya != null) {
      return delivery.school!.wilaya!;
    }

    return '';
  }

  // Méthode pour obtenir la commune
  String? _getCommune(Delivery delivery) {
    if (delivery.school != null && delivery.school!.commune != null) {
      return delivery.school!.commune;
    }
    return null;
  }

  // Méthode pour construire les items du dropdown
  List<DropdownMenuItem<int>> _buildDeliveryItems() {
    // FIX: Utilisation de crochets [] pour initialiser une liste vide
    final items = <DropdownMenuItem<int>>[];

    if (_deliveries.isEmpty) {
      items.add(
        const DropdownMenuItem<int>(
          value: -1,
          enabled: false,
          child: Text(
            "Aucune livraison avec solde restant",
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
      return items;
    }

    // Trier par date (les plus récentes d'abord)
    _deliveries.sort((a, b) {
      final dateA = a.deliveryDate?.toString() ?? '';
      final dateB = b.deliveryDate?.toString() ?? '';
      return dateB.compareTo(dateA);
    });

    for (var delivery in _deliveries) {
      try {
        final int id = delivery.id;
        final String schoolName = _getSchoolName(delivery);
        final String transactionId = delivery.transactionId ?? 'N/A';
        final String wilaya = _getWilaya(delivery);
        final String? commune = _getCommune(delivery);

        final double remainingAmount = delivery.remainingAmount;
        final double totalAmount = delivery.finalPrice;
        final double paidAmount = delivery.paidAmount;

        // Formater la date
        String formattedDate = "";
        final deliveryDate = delivery.deliveryDate?.toString();
        if (deliveryDate != null && deliveryDate.isNotEmpty) {
          try {
            formattedDate = deliveryDate.split('T')[0];
          } catch (e) {
            formattedDate = deliveryDate;
          }
        }

        if (remainingAmount > 0) {
          items.add(
            DropdownMenuItem<int>(
              value: id,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nom de l'école et wilaya
                    Text(
                      wilaya.isNotEmpty
                          ? "$schoolName ($wilaya)"
                          : schoolName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        overflow: TextOverflow.ellipsis,
                      ),
                      maxLines: 1,
                    ),

                    const SizedBox(height: 2),

                    // Commune
                    if (commune != null && commune.isNotEmpty)
                      Text(
                        "📍 $commune",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[700],
                          overflow: TextOverflow.ellipsis,
                        ),
                        maxLines: 1,
                      ),

                    const SizedBox(height: 2),

                    // Informations financières
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Total: ${totalAmount.toInt()} DA",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                "Payé: ${paidAmount.toInt()} DA",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.green[600],
                                ),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "Reste: ${remainingAmount.toInt()} DA",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 2),

                    // Date et ID de transaction
                    Row(
                      children: [
                        Text(
                          formattedDate.isNotEmpty ? "📅 $formattedDate" : "",
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[600],
                          ),
                        ),
                        const Spacer(),
                        if (transactionId != 'N/A')
                          Text(
                            "#${transactionId.length > 8 ? transactionId.substring(transactionId.length - 8) : transactionId}",
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.blue[600],
                              fontFamily: 'monospace',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }
      } catch (e) {
        print("⚠️ Erreur traitement livraison pour dropdown: $e");
        continue;
      }
    }

    return items;
  }

  // Méthode pour mettre à jour le montant lorsqu'une livraison est sélectionnée
  void _updateAmountFromSelectedDelivery(int deliveryId) {
    try {
      for (var delivery in _deliveries) {
        if (delivery.id == deliveryId) {
          final double remainingAmount = delivery.remainingAmount;

          if (remainingAmount > 0) {
            _amountController.text = remainingAmount.toStringAsFixed(0);
          } else {
            _amountController.text = '0';
          }

          return;
        }
      }
    } catch (e) {
      print("❌ Erreur lors de la récupération du montant: $e");
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez remplir tous les champs')),
      );
      return;
    }

    if (_selectedDeliveryId == null || _selectedDeliveryId == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sélectionnez une livraison valide')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final paymentAmount = double.parse(_amountController.text);

      if (paymentAmount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Le montant doit être supérieur à 0'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isSubmitting = false);
        return;
      }

      // Vérifier que le montant ne dépasse pas le solde restant
      double remainingAmount = 0;
      for (var delivery in _deliveries) {
        if (delivery.id == _selectedDeliveryId) {
          remainingAmount = delivery.remainingAmount;
          break;
        }
      }

      if (paymentAmount > remainingAmount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Le montant (${paymentAmount.toInt()} DA) dépasse le solde restant (${remainingAmount.toInt()} DA)'),
            backgroundColor: Colors.orange,
          ),
        );
        setState(() => _isSubmitting = false);
        return;
      }

      final data = {
        'delivery_id': _selectedDeliveryId,
        'amount': paymentAmount,
        'payment_method': 'cash',
        'payment_date': DateTime.now().toIso8601String(),
        'note': _noteController.text.isNotEmpty ? _noteController.text : null,
      };

      print("📤 Envoi du paiement: $data");

      final success = await apiService.addPayment(data);
      if (success != null && mounted) {
        // Recharger les données si nécessaire ou retourner true
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Paiement enregistré avec succès !'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      final errorMessage = e.toString();
      print("❌ Erreur paiement: $errorMessage");

      // Message d'erreur amélioré
      String userMessage = 'Erreur: $errorMessage';
      if (errorMessage.contains("dépasse le solde restant") || errorMessage.contains("exceeds")) {
        userMessage = 'Le montant dépasse le solde restant. Essayez un montant plus petit.';
      } else if (errorMessage.contains("not found") || errorMessage.contains("introuvable")) {
        userMessage = 'Livraison introuvable. Veuillez rafraîchir la liste.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(userMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau Paiement'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDeliveries,
            tooltip: 'Rafraîchir la liste',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),

              // En-tête
              const Text(
                "Sélectionner une livraison",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
              ),
              const SizedBox(height: 5),
              const Text(
                "Choisissez une livraison avec solde restant à payer",
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 15),

              // Sélection de la livraison
              DropdownButtonFormField<int>(
                isExpanded: true,
                value: _selectedDeliveryId,
                hint: const Text("Sélectionner une livraison"),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade400),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  prefixIcon: const Icon(Icons.local_shipping, color: Colors.blue),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
                ),
                items: _buildDeliveryItems(),
                onChanged: (val) {
                  setState(() {
                    _selectedDeliveryId = val;
                    if (val != null && val != -1) {
                      _updateAmountFromSelectedDelivery(val);
                    } else {
                      _amountController.clear();
                    }
                  });
                },
                validator: (v) {
                  if (v == null || v == -1) {
                    return 'Veuillez sélectionner une livraison';
                  }
                  return null;
                },
              ),

              if (_selectedDeliveryId != null && _selectedDeliveryId != -1)
                Padding(
                  padding: const EdgeInsets.only(top: 12.0),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue.shade700, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Le montant sera automatiquement pré-rempli avec le solde restant",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.blue.shade800,
                          ),
                          overflow: TextOverflow.visible,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 25),

              // Montant
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Montant versé (DA)",
                  hintText: "Entrez le montant du paiement",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  prefixIcon: const Icon(Icons.money, color: Colors.green),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Veuillez entrer un montant';
                  }
                  final amount = double.tryParse(v);
                  if (amount == null) {
                    return 'Montant invalide';
                  }
                  if (amount <= 0) {
                    return 'Le montant doit être supérieur à 0';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 25),

              // Note
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: "Note (optionnelle)",
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                ),
              ),

              const SizedBox(height: 30),

              // Statistiques
              if (_deliveries.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Column(
                        children: [
                          Text(
                            _deliveries.length.toString(),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                          const Text(
                            'Livraisons',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          Text(
                            "${_deliveries.fold<double>(0, (sum, delivery) => sum + (delivery.remainingAmount)).toInt()} DA",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                          const Text(
                            'Total restant',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 40),

              // Bouton de soumission
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSubmitting || _deliveries.isEmpty ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _deliveries.isNotEmpty ? Colors.green.shade700 : Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : Text(
                    _deliveries.isNotEmpty
                        ? "ENREGISTRER LE PAIEMENT"
                        : "AUCUNE LIVRAISON DISPONIBLE",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Message si aucune livraison
              if (_deliveries.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber.shade700, size: 40),
                      const SizedBox(height: 16),
                      const Text(
                        "Aucune livraison avec solde restant",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Toutes vos livraisons sont entièrement payées ou aucune livraison en attente de paiement.",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.arrow_back),
                        label: const Text("Retour au dashboard"),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.blue.shade400),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}