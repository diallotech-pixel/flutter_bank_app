import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/client_viewmodel.dart';
import '../../utils/app_constants.dart';

/// Vue de transfert d'argent entre comptes.
///
/// Affiche le formulaire de transfert avec aperçu des frais.
/// Observe le ClientViewModel — aucune logique métier.
class TransferView extends StatefulWidget {
  const TransferView({super.key});

  @override
  State<TransferView> createState() => _TransferViewState();
}

class _TransferViewState extends State<TransferView> {
  final _accountNumberController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  Map<String, double> _feePreview = {'fee': 0, 'total': 0, 'percentage': 0};

  @override
  void dispose() {
    _accountNumberController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Effectuer un transfert'),
      ),
      body: Consumer<ClientViewModel>(
        builder: (context, vm, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.paddingLarge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Message d'erreur ──
                if (vm.errorMessage != null) _buildMessage(vm.errorMessage!, false),

                // ── Message de succès ──
                if (vm.successMessage != null) _buildMessage(vm.successMessage!, true),

                // ── Solde actuel ──
                _buildBalanceCard(vm),

                const SizedBox(height: 24),

                // ── Numéro de compte destinataire ──
                TextField(
                  controller: _accountNumberController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'N° de compte destinataire',
                    hintText: 'BK-XXXXXXXXXX',
                    prefixIcon: Icon(Icons.person_search_outlined),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Montant ──
                TextField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  onChanged: (_) => _updateFeePreview(vm),
                  decoration: const InputDecoration(
                    labelText: 'Montant (FCFA)',
                    hintText: '0.00',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Description (optionnelle) ──
                TextField(
                  controller: _descriptionController,
                  textInputAction: TextInputAction.done,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (optionnel)',
                    hintText: 'Ex : Remboursement dîner',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                ),

                const SizedBox(height: 24),

                // ── Aperçu des frais ──
                _buildFeePreview(),

                const SizedBox(height: 24),

                // ── Bouton Transférer ──
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: vm.isLoading ? null : () => _handleTransfer(vm),
                    icon: vm.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send),
                    label: Text(
                      vm.isLoading ? 'Traitement...' : 'Confirmer le transfert',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBalanceCard(ClientViewModel vm) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppConstants.primaryColor, AppConstants.primaryLight],
        ),
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Solde disponible',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
          Text(
            vm.formattedBalance,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeePreview() {
    final fee = _feePreview['fee'] ?? 0;
    final total = _feePreview['total'] ?? 0;
    final percentage = _feePreview['percentage'] ?? 0;

    if (total == 0) return const SizedBox.shrink();

    return Card(
      color: AppConstants.primaryColor.withOpacity(0.05),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusSmall),
        side: BorderSide(color: AppConstants.primaryColor.withOpacity(0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Frais de transfert',
                    style: TextStyle(color: AppConstants.textSecondary)),
                Text(
                  '${fee.toStringAsFixed(2)} FCFA (${percentage.toStringAsFixed(1)}%)',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total à débiter',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  '${total.toStringAsFixed(2)} FCFA',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppConstants.primaryColor,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage(String message, bool isSuccess) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (isSuccess ? AppConstants.successColor : AppConstants.errorColor)
            .withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusSmall),
      ),
      child: Row(
        children: [
          Icon(
            isSuccess ? Icons.check_circle : Icons.error_outline,
            color: isSuccess
                ? AppConstants.successColor
                : AppConstants.errorColor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isSuccess
                    ? AppConstants.successColor
                    : AppConstants.errorColor,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _updateFeePreview(ClientViewModel vm) {
    final amount = double.tryParse(_amountController.text) ?? 0;
    setState(() {
      _feePreview = vm.calculateFeePreview(amount);
    });
  }

  void _handleTransfer(ClientViewModel vm) async {
    vm.clearMessages();
    final amount = double.tryParse(_amountController.text) ?? 0;

    final success = await vm.transfer(
      receiverAccountNumber: _accountNumberController.text,
      amount: amount,
      description: _descriptionController.text.isNotEmpty
          ? _descriptionController.text
          : null,
    );

    if (success && mounted) {
      _accountNumberController.clear();
      _amountController.clear();
      _descriptionController.clear();
      setState(() {
        _feePreview = {'fee': 0, 'total': 0, 'percentage': 0};
      });
    }
  }
}
