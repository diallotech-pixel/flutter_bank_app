import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../viewmodels/client_viewmodel.dart';
import '../../models/transaction_model.dart';
import '../../utils/app_constants.dart';

/// Vue de l'historique complet des transactions.
///
/// Affiche la liste des transactions en temps réel.
/// Observe le ClientViewModel — aucune logique métier.
class TransactionsView extends StatelessWidget {
  const TransactionsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des transactions'),
        automaticallyImplyLeading: false,
      ),
      body: Consumer<ClientViewModel>(
        builder: (context, vm, _) {
          if (vm.transactions.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 64,
                    color: AppConstants.textSecondary,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucune transaction',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppConstants.textSecondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Vos transactions apparaîtront ici.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppConstants.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            itemCount: vm.transactions.length,
            itemBuilder: (context, index) {
              final txn = vm.transactions[index];
              return _TransactionCard(
                transaction: txn,
                isCredit: vm.isCredit(txn),
                label: vm.getTransactionLabel(txn),
                formattedAmount: vm.formatTransactionAmount(txn),
              );
            },
          );
        },
      ),
    );
  }
}

/// Carte d'une transaction individuelle.
class _TransactionCard extends StatelessWidget {
  final TransactionModel transaction;
  final bool isCredit;
  final String label;
  final String formattedAmount;

  const _TransactionCard({
    required this.transaction,
    required this.isCredit,
    required this.label,
    required this.formattedAmount,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: isCredit
              ? AppConstants.successColor.withOpacity(0.1)
              : AppConstants.errorColor.withOpacity(0.1),
          child: Icon(
            isCredit ? Icons.arrow_downward : Icons.arrow_upward,
            color:
                isCredit ? AppConstants.successColor : AppConstants.errorColor,
            size: 20,
          ),
        ),
        title: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          dateFormat.format(transaction.timestamp),
          style: const TextStyle(fontSize: 11, color: AppConstants.textSecondary),
        ),
        trailing: Text(
          formattedAmount,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color:
                isCredit ? AppConstants.successColor : AppConstants.errorColor,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                const Divider(),
                _DetailRow('ID Transaction', transaction.id),
                _DetailRow('Expéditeur', transaction.senderName),
                _DetailRow('N° compte exp.', transaction.senderAccountNumber),
                _DetailRow('Destinataire', transaction.receiverName),
                _DetailRow('N° compte dest.', transaction.receiverAccountNumber),
                _DetailRow(
                  'Montant',
                  '${transaction.amount.toStringAsFixed(2)} FCFA',
                ),
                if (transaction.fee > 0)
                  _DetailRow(
                    'Frais',
                    '${transaction.fee.toStringAsFixed(2)} FCFA',
                  ),
                _DetailRow('Statut', transaction.status.toUpperCase()),
                if (transaction.description != null &&
                    transaction.description!.isNotEmpty)
                  _DetailRow('Description', transaction.description!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppConstants.textSecondary,
            ),
          ),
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
