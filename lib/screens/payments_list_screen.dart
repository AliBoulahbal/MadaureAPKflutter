import 'package:flutter/material.dart';
import 'package:madaure/globals.dart';
import 'package:madaure/models/payment.dart';
import 'package:madaure/widgets/loading_widget.dart';
import 'add_payment_screen.dart';
import 'package:intl/intl.dart';

class PaymentsListScreen extends StatefulWidget {
  const PaymentsListScreen({super.key});

  @override
  State<PaymentsListScreen> createState() => _PaymentsListScreenState();
}

class _PaymentsListScreenState extends State<PaymentsListScreen> {
  List<Payment> _payments = [];
  List<Payment> _filteredPayments = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String _filterStatus = 'all'; // 'all', 'paid', 'pending', 'cancelled'
  String _filterMethod = 'all'; // 'all', 'cash', 'check', 'bank_transfer'
  DateTimeRange? _dateRange;
  String _searchQuery = '';
  double _totalAmount = 0.0;
  double _paidAmount = 0.0;
  double _pendingAmount = 0.0;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    if (!_isRefreshing) {
      setState(() => _isLoading = true);
    }

    try {
      final data = await apiService.fetchPayments();
      print('📊 Données paiements reçues: ${data.runtimeType}');

      if (data is Map<String, dynamic>) {
        // Structure API Laravel typique
        if (data.containsKey('data') && data['data'] is List) {
          final paymentsData = data['data'] as List<dynamic>;
          final List<Payment> payments = [];

          for (var item in paymentsData) {
            try {
              if (item is Map<String, dynamic>) {
                payments.add(Payment.fromJson(item));
              }
            } catch (e) {
              print('❌ Erreur parsing paiement: $e, item: $item');
            }
          }

          _calculateStatistics(payments);

          setState(() {
            _payments = payments;
            _filteredPayments = payments;
            _totalCount = payments.length;
            _isLoading = false;
            _isRefreshing = false;
          });
        } else if (data.containsKey('payments') && data['payments'] is List) {
          // Autre structure possible
          final paymentsData = data['payments'] as List<dynamic>;
          final List<Payment> payments = [];

          for (var item in paymentsData) {
            try {
              if (item is Map<String, dynamic>) {
                payments.add(Payment.fromJson(item));
              }
            } catch (e) {
              print('❌ Erreur parsing paiement: $e');
            }
          }

          _calculateStatistics(payments);

          setState(() {
            _payments = payments;
            _filteredPayments = payments;
            _totalCount = payments.length;
            _isLoading = false;
            _isRefreshing = false;
          });
        } else {
          // Si la réponse est directement une Map avec les données
          try {
            // Essayer de créer un Payment directement depuis la Map
            final payment = Payment.fromJson(data);
            _calculateStatistics([payment]);

            setState(() {
              _payments = [payment];
              _filteredPayments = [payment];
              _totalCount = 1;
              _isLoading = false;
              _isRefreshing = false;
            });
          } catch (e) {
            print('❌ Format de données non supporté: $data');
            setState(() {
              _isLoading = false;
              _isRefreshing = false;
            });
          }
        }
      } else if (data is List) {
        // Si l'API retourne directement une liste
        final List<Payment> payments = [];

        for (var item in data) {
          try {
            if (item is Map<String, dynamic>) {
              payments.add(Payment.fromJson(item));
            }
          } catch (e) {
            print('❌ Erreur parsing paiement: $e');
          }
        }

        _calculateStatistics(payments);

        setState(() {
          _payments = payments;
          _filteredPayments = payments;
          _totalCount = payments.length;
          _isLoading = false;
          _isRefreshing = false;
        });
      } else {
        print('❌ Type de données non supporté: ${data.runtimeType}');
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    } catch (e) {
      print('❌ Erreur chargement paiements: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de chargement: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _calculateStatistics(List<Payment> payments) {
    double total = 0.0;
    double paid = 0.0;
    double pending = 0.0;

    for (var payment in payments) {
      final amount = payment.amount;
      total += amount;

      final status = payment.status?.toLowerCase() ?? '';
      if (status == 'paid' || status == 'payé') {
        paid += amount;
      } else if (status == 'pending' || status == 'en attente') {
        pending += amount;
      }
    }

    setState(() {
      _totalAmount = total;
      _paidAmount = paid;
      _pendingAmount = pending;
      _totalCount = payments.length;
    });
  }

  void _applyFilters() {
    List<Payment> filtered = _payments;

    // Appliquer la recherche
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((p) {
        return (p.note?.toLowerCase().contains(query) ?? false) ||
            (p.deliveryId.toString().contains(query)) ||
            (p.id.toString().contains(query)) ||
            (p.method.toLowerCase().contains(query));
      }).toList();
    }

    // Filtrer par statut
    if (_filterStatus != 'all') {
      filtered = filtered.where((p) {
        final status = p.status?.toLowerCase() ?? '';
        if (_filterStatus == 'paid') {
          return status == 'paid' || status == 'payé';
        } else if (_filterStatus == 'pending') {
          return status == 'pending' || status == 'en attente';
        } else if (_filterStatus == 'cancelled') {
          return status == 'cancelled' || status == 'canceled' || status == 'annulé';
        }
        return true;
      }).toList();
    }

    // Filtrer par méthode
    if (_filterMethod != 'all') {
      filtered = filtered.where((p) {
        final method = p.method.toLowerCase();
        if (_filterMethod == 'cash') {
          return method.contains('cash') || method.contains('espèce');
        } else if (_filterMethod == 'check') {
          return method.contains('check') || method.contains('chèque');
        } else if (_filterMethod == 'bank_transfer') {
          return method.contains('bank') || method.contains('virement') || method.contains('transfer');
        }
        return true;
      }).toList();
    }

    // Filtrer par date
    if (_dateRange != null) {
      filtered = filtered.where((p) {
        if (p.paymentDate.isEmpty) return false;

        try {
          final paymentDate = DateTime.parse(p.paymentDate);
          return paymentDate.isAfter(_dateRange!.start) &&
              paymentDate.isBefore(_dateRange!.end.add(const Duration(days: 1)));
        } catch (e) {
          return false;
        }
      }).toList();
    }

    // Trier par date (plus récent d'abord)
    filtered.sort((a, b) {
      try {
        final dateA = DateTime.parse(a.paymentDate);
        final dateB = DateTime.parse(b.paymentDate);
        return dateB.compareTo(dateA);
      } catch (e) {
        return 0;
      }
    });

    setState(() {
      _filteredPayments = filtered;
    });
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _dateRange ?? DateTimeRange(
        start: DateTime.now().subtract(const Duration(days: 30)),
        end: DateTime.now(),
      ),
      helpText: 'Sélectionnez une période',
    );

    if (picked != null) {
      setState(() {
        _dateRange = picked;
      });
      _applyFilters();
    }
  }

  void _clearDateFilter() {
    setState(() {
      _dateRange = null;
    });
    _applyFilters();
  }

  void _clearAllFilters() {
    setState(() {
      _filterStatus = 'all';
      _filterMethod = 'all';
      _dateRange = null;
      _searchQuery = '';
    });
    _applyFilters();
  }

  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Statut
            FilterChip(
              label: Text(_filterStatus == 'all' ? 'Tous statuts' : _formatStatus(_filterStatus)),
              selected: _filterStatus != 'all',
              onSelected: (selected) {
                if (!selected) {
                  setState(() => _filterStatus = 'all');
                  _applyFilters();
                } else {
                  _showStatusFilterMenu();
                }
              },
              backgroundColor: _filterStatus != 'all' ? _getStatusColor(_filterStatus).withOpacity(0.1) : null,
              selectedColor: _filterStatus != 'all' ? _getStatusColor(_filterStatus).withOpacity(0.2) : null,
            ),

            const SizedBox(width: 8),

            // Méthode
            FilterChip(
              label: Text(_filterMethod == 'all' ? 'Toutes méthodes' : _formatMethod(_filterMethod)),
              selected: _filterMethod != 'all',
              onSelected: (selected) {
                if (!selected) {
                  setState(() => _filterMethod = 'all');
                  _applyFilters();
                } else {
                  _showMethodFilterMenu();
                }
              },
              backgroundColor: _filterMethod != 'all' ? _getMethodColor(_filterMethod).withOpacity(0.1) : null,
              selectedColor: _filterMethod != 'all' ? _getMethodColor(_filterMethod).withOpacity(0.2) : null,
            ),

            const SizedBox(width: 8),

            // Date
            FilterChip(
              label: _dateRange == null
                  ? const Text('Toutes dates')
                  : Text('${DateFormat('dd/MM/yy').format(_dateRange!.start)} - ${DateFormat('dd/MM/yy').format(_dateRange!.end)}'),
              selected: _dateRange != null,
              onSelected: (selected) {
                if (!selected) {
                  _clearDateFilter();
                } else {
                  _selectDateRange(context);
                }
              },
            ),

            // Bouton effacer
            if (_filterStatus != 'all' || _filterMethod != 'all' || _dateRange != null || _searchQuery.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ActionChip(
                  label: const Text('Effacer'),
                  onPressed: _clearAllFilters,
                  backgroundColor: Colors.grey.shade200,
                  avatar: const Icon(Icons.clear, size: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showStatusFilterMenu() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Filtrer par statut',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.all_inbox, color: Colors.grey),
            title: const Text('Tous les statuts'),
            onTap: () {
              setState(() => _filterStatus = 'all');
              _applyFilters();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.check_circle, color: Colors.green),
            title: const Text('Payé'),
            onTap: () {
              setState(() => _filterStatus = 'paid');
              _applyFilters();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.pending, color: Colors.orange),
            title: const Text('En attente'),
            onTap: () {
              setState(() => _filterStatus = 'pending');
              _applyFilters();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.cancel, color: Colors.red),
            title: const Text('Annulé'),
            onTap: () {
              setState(() => _filterStatus = 'cancelled');
              _applyFilters();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showMethodFilterMenu() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Filtrer par méthode',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.all_inbox, color: Colors.grey),
            title: const Text('Toutes les méthodes'),
            onTap: () {
              setState(() => _filterMethod = 'all');
              _applyFilters();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.money, color: Colors.green),
            title: const Text('Espèce'),
            onTap: () {
              setState(() => _filterMethod = 'cash');
              _applyFilters();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.description, color: Colors.blue),
            title: const Text('Chèque'),
            onTap: () {
              setState(() => _filterMethod = 'check');
              _applyFilters();
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.account_balance, color: Colors.purple),
            title: const Text('Virement'),
            onTap: () {
              setState(() => _filterMethod = 'bank_transfer');
              _applyFilters();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Row(
              children: [
                Icon(Icons.bar_chart, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'STATISTIQUES DES PAIEMENTS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatItem('Total', '${_totalAmount.toStringAsFixed(0)} DA', Colors.blue, Icons.money),
                _buildStatItem('Payé', '${_paidAmount.toStringAsFixed(0)} DA', Colors.green, Icons.check_circle),
                _buildStatItem('En attente', '${_pendingAmount.toStringAsFixed(0)} DA', Colors.orange, Icons.pending),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatItem('Nombre', '$_totalCount', Colors.purple, Icons.list),
                _buildStatItem('Filtré', '${_filteredPayments.length}',
                    _filteredPayments.length == _payments.length ? Colors.grey : Colors.blue,
                    Icons.filter_list),
              ],
            ),
            if (_filteredPayments.length != _payments.length)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${_payments.length - _filteredPayments.length} paiements masqués par les filtres',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String title, String value, Color color, IconData icon) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentCard(Payment payment, int index) {
    Color statusColor = _getStatusColor(payment.status ?? '');
    String statusText = _formatStatus(payment.status ?? '');
    IconData statusIcon = _getStatusIcon(payment.status ?? '');

    // Formater la date
    String formattedDate = 'Date inconnue';
    if (payment.paymentDate.isNotEmpty) {
      try {
        final date = DateTime.parse(payment.paymentDate);
        formattedDate = DateFormat('dd/MM/yyyy HH:mm').format(date);
      } catch (e) {
        formattedDate = payment.paymentDate;
      }
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(statusIcon, color: statusColor, size: 24),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                '${payment.amount.toStringAsFixed(2)} DA',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.blueGrey,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                statusText,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              '📅 $formattedDate',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            Text(
              '💳 ${_formatMethod(payment.method)}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            Text(
              '📦 Livraison #${payment.deliveryId}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            if (payment.note != null && payment.note!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '📝 ${payment.note!}',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
        trailing: Icon(
          _getMethodIcon(payment.method),
          color: _getMethodColor(payment.method),
        ),
        onTap: () {
          _showPaymentDetails(payment);
        },
        onLongPress: () {
          _showPaymentOptions(payment);
        },
      ),
    );
  }

  void _showPaymentDetails(Payment payment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Détails du Paiement'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Montant', '${payment.amount.toStringAsFixed(2)} DA'),
              _buildDetailRow('Date', payment.paymentDate),
              _buildDetailRow('Méthode', _formatMethod(payment.method)),
              _buildDetailRow('Statut', _formatStatus(payment.status ?? 'Non spécifié')),
              _buildDetailRow('ID Livraison', '#${payment.deliveryId}'),
              _buildDetailRow('ID Paiement', payment.id.toString()),
              if (payment.note != null && payment.note!.isNotEmpty)
                _buildDetailRow('Note', payment.note!),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentOptions(Payment payment) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.info, color: Colors.blue),
            title: const Text('Voir les détails'),
            onTap: () {
              Navigator.pop(context);
              _showPaymentDetails(payment);
            },
          ),
          if (payment.status?.toLowerCase() == 'pending' || payment.status?.toLowerCase() == 'en attente')
            ListTile(
              leading: const Icon(Icons.check, color: Colors.green),
              title: const Text('Marquer comme payé'),
              onTap: () {
                Navigator.pop(context);
                _markAsPaid(payment);
              },
            ),
          if (payment.status?.toLowerCase() != 'cancelled' && payment.status?.toLowerCase() != 'annulé')
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: const Text('Annuler le paiement'),
              onTap: () {
                Navigator.pop(context);
                _confirmCancelPayment(payment);
              },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.close, color: Colors.grey),
            title: const Text('Fermer'),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  void _markAsPaid(Payment payment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer'),
        content: const Text('Voulez-vous marquer ce paiement comme payé?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ANNULER'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // TODO: Implémenter l'API pour mettre à jour le statut
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Fonctionnalité à implémenter avec l\'API'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            child: const Text('CONFIRMER'),
          ),
        ],
      ),
    );
  }

  void _confirmCancelPayment(Payment payment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Annuler le paiement'),
        content: const Text('Êtes-vous sûr de vouloir annuler ce paiement?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('NON'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              // TODO: Implémenter l'API pour annuler le paiement
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Fonctionnalité à implémenter avec l\'API'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('OUI, ANNULER'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Rechercher par note, ID livraison, méthode...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              setState(() => _searchQuery = '');
              _applyFilters();
            },
          )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        onChanged: (value) {
          setState(() => _searchQuery = value);
          _applyFilters();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des Paiements'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isRefreshing = true);
              _loadPayments();
            },
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: _isLoading
          ? const LoadingWidget(message: 'Chargement des paiements...')
          : Column(
        children: [
          // Barre de recherche
          _buildSearchBar(),

          // Statistiques
          if (_payments.isNotEmpty) _buildStatisticsCard(),

          // Filtres
          _buildFilterChips(),

          // Liste des paiements
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() => _isRefreshing = true);
                await _loadPayments();
              },
              child: _filteredPayments.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _searchQuery.isNotEmpty ||
                          _filterStatus != 'all' ||
                          _filterMethod != 'all' ||
                          _dateRange != null
                          ? Icons.filter_list_off
                          : Icons.payments,
                      size: 80,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _searchQuery.isNotEmpty ||
                          _filterStatus != 'all' ||
                          _filterMethod != 'all' ||
                          _dateRange != null
                          ? 'Aucun paiement ne correspond aux filtres'
                          : 'Aucun paiement enregistré',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_searchQuery.isNotEmpty ||
                        _filterStatus != 'all' ||
                        _filterMethod != 'all' ||
                        _dateRange != null)
                      TextButton(
                        onPressed: _clearAllFilters,
                        child: const Text('Effacer les filtres'),
                      ),
                  ],
                ),
              )
                  : ListView.builder(
                itemCount: _filteredPayments.length,
                itemBuilder: (context, index) {
                  return _buildPaymentCard(_filteredPayments[index], index);
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddPaymentScreen()),
          );
          if (result == true) {
            await _loadPayments();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Nouveau Paiement'),
        backgroundColor: Colors.green.shade700,
      ),
    );
  }

  // Méthodes utilitaires
  String _formatMethod(String method) {
    final lowerMethod = method.toLowerCase();
    if (lowerMethod.contains('cash') || lowerMethod.contains('espèce')) {
      return 'Espèce';
    } else if (lowerMethod.contains('check') || lowerMethod.contains('chèque')) {
      return 'Chèque';
    } else if (lowerMethod.contains('bank') || lowerMethod.contains('virement') || lowerMethod.contains('transfer')) {
      return 'Virement';
    }
    return method;
  }

  String _formatStatus(String status) {
    final lowerStatus = status.toLowerCase();
    if (lowerStatus.contains('paid') || lowerStatus.contains('payé')) {
      return 'Payé';
    } else if (lowerStatus.contains('pending') || lowerStatus.contains('en attente')) {
      return 'En attente';
    } else if (lowerStatus.contains('cancelled') || lowerStatus.contains('canceled') || lowerStatus.contains('annulé')) {
      return 'Annulé';
    }
    return status;
  }

  IconData _getMethodIcon(String method) {
    final lowerMethod = method.toLowerCase();
    if (lowerMethod.contains('cash') || lowerMethod.contains('espèce')) {
      return Icons.money;
    } else if (lowerMethod.contains('check') || lowerMethod.contains('chèque')) {
      return Icons.description;
    } else if (lowerMethod.contains('bank') || lowerMethod.contains('virement') || lowerMethod.contains('transfer')) {
      return Icons.account_balance;
    }
    return Icons.payment;
  }

  Color _getMethodColor(String method) {
    final lowerMethod = method.toLowerCase();
    if (lowerMethod.contains('cash') || lowerMethod.contains('espèce')) {
      return Colors.green;
    } else if (lowerMethod.contains('check') || lowerMethod.contains('chèque')) {
      return Colors.blue;
    } else if (lowerMethod.contains('bank') || lowerMethod.contains('virement') || lowerMethod.contains('transfer')) {
      return Colors.purple;
    }
    return Colors.grey;
  }

  Color _getStatusColor(String status) {
    final lowerStatus = status.toLowerCase();
    if (lowerStatus.contains('paid') || lowerStatus.contains('payé')) {
      return Colors.green;
    } else if (lowerStatus.contains('pending') || lowerStatus.contains('en attente')) {
      return Colors.orange;
    } else if (lowerStatus.contains('cancelled') || lowerStatus.contains('canceled') || lowerStatus.contains('annulé')) {
      return Colors.red;
    }
    return Colors.grey;
  }

  IconData _getStatusIcon(String status) {
    final lowerStatus = status.toLowerCase();
    if (lowerStatus.contains('paid') || lowerStatus.contains('payé')) {
      return Icons.check_circle;
    } else if (lowerStatus.contains('pending') || lowerStatus.contains('en attente')) {
      return Icons.pending;
    } else if (lowerStatus.contains('cancelled') || lowerStatus.contains('canceled') || lowerStatus.contains('annulé')) {
      return Icons.cancel;
    }
    return Icons.help;
  }
}