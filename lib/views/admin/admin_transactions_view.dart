import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../viewmodels/admin_viewmodel.dart';
import '../../utils/app_constants.dart';

/// Vue de supervision des transactions pour l'administrateur.
///
/// Affiche toutes les transactions récentes avec détails.
/// Observe le AdminViewModel — aucune logique métier.
class AdminTransactionsView extends StatelessWidget {
  const AdminTransactionsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        automaticallyImplyLeading: false,
        actions: [
          Consumer<AdminViewModel>(
            builder: (context, vm, _) {
              return IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => vm.refreshStatistics(),
              );
            },
          ),
        ],
      ),
      body: Consumer<AdminViewModel>(
        builder: (context, vm, _) {
          if (vm.isLoading && vm.recentTransactions.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (vm.recentTransactions.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.swap_horiz, size: 64, color: AppConstants.textSecondary),
                  SizedBox(height: 16),
                  Text(
                    'Aucune transaction',
                    style: TextStyle(fontSize: 16, color: AppConstants.textSecondary),
                  ),
                ],
              ),
            );
          }

          final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

          return ListView.builder(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            itemCount: vm.recentTransactions.length,
            itemBuilder: (context, index) {
              final txn = vm.recentTransactions[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                    child: const Icon(
                      Icons.swap_horiz,
                      color: AppConstants.primaryColor,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    '${txn.senderName} → ${txn.receiverName}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    dateFormat.format(txn.timestamp),
                    style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
                  ),
                  trailing: Text(
                    '${txn.amount.toStringAsFixed(2)} FCFA',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppConstants.primaryColor,
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        children: [
                          const Divider(),
                          _Row('ID', txn.id),
                          _Row('Expéditeur', '${txn.senderName} (${txn.senderAccountNumber})'),
                          _Row('Destinataire', '${txn.receiverName} (${txn.receiverAccountNumber})'),
                          _Row('Montant', '${txn.amount.toStringAsFixed(2)} FCFA'),
                          _Row('Frais', '${txn.fee.toStringAsFixed(2)} FCFA'),
                          _Row('Total débité', '${txn.totalDebited.toStringAsFixed(2)} FCFA'),
                          _Row('Statut', txn.status.toUpperCase()),
                          if (txn.description != null && txn.description!.isNotEmpty)
                            _Row('Description', txn.description!),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;

  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppConstants.textSecondary)),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
