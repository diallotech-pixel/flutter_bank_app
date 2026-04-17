import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/admin_viewmodel.dart';
import '../../models/account_model.dart';
import '../../utils/app_constants.dart';

/// Vue de gestion des comptes clients pour l'administrateur.
///
/// Permet de visualiser, rechercher, suspendre, réactiver
/// et supprimer les comptes clients.
/// Observe le AdminViewModel — aucune logique métier.
class AdminAccountsView extends StatefulWidget {
  const AdminAccountsView({super.key});

  @override
  State<AdminAccountsView> createState() => _AdminAccountsViewState();
}

class _AdminAccountsViewState extends State<AdminAccountsView> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _filter = 'all'; // 'all', 'active', 'inactive'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des comptes'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: () => _showCreateAccountDialog(context),
            tooltip: 'Créer un compte',
          ),
        ],
      ),
      body: Consumer<AdminViewModel>(
        builder: (context, vm, _) {
          // Appliquer recherche et filtre
          List<AccountModel> accounts;
          if (_searchQuery.isNotEmpty) {
            accounts = vm.searchAccounts(_searchQuery);
          } else if (_filter == 'active') {
            accounts = vm.getFilteredAccounts(isActive: true);
          } else if (_filter == 'inactive') {
            accounts = vm.getFilteredAccounts(isActive: false);
          } else {
            accounts = vm.clientAccounts;
          }

          return Column(
            children: [
              // ── Barre de recherche ──
              Padding(
                padding: const EdgeInsets.all(AppConstants.paddingMedium),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                      decoration: InputDecoration(
                        hintText: 'Rechercher par nom, email ou n° compte...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // ── Filtres ──
                    Row(
                      children: [
                        _FilterChip(
                          label: 'Tous (${vm.totalClients})',
                          isSelected: _filter == 'all',
                          onTap: () => setState(() => _filter = 'all'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Actifs (${vm.accountStatusCounts['active'] ?? 0})',
                          isSelected: _filter == 'active',
                          onTap: () => setState(() => _filter = 'active'),
                          color: AppConstants.successColor,
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Suspendus (${vm.accountStatusCounts['inactive'] ?? 0})',
                          isSelected: _filter == 'inactive',
                          onTap: () => setState(() => _filter = 'inactive'),
                          color: AppConstants.errorColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Liste des comptes ──
              Expanded(
                child: accounts.isEmpty
                    ? const Center(
                        child: Text(
                          'Aucun compte trouvé.',
                          style: TextStyle(color: AppConstants.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.paddingMedium),
                        itemCount: accounts.length,
                        itemBuilder: (context, index) {
                          final account = accounts[index];
                          return _AccountCard(
                            account: account,
                            onSuspend: () => _confirmAction(
                              context,
                              'Suspendre le compte de ${account.fullName} ?',
                              () => vm.suspendAccount(account.uid),
                            ),
                            onReactivate: () => _confirmAction(
                              context,
                              'Réactiver le compte de ${account.fullName} ?',
                              () => vm.reactivateAccount(account.uid),
                            ),
                            onDelete: () => _confirmAction(
                              context,
                              'Supprimer définitivement le compte de ${account.fullName} ?\n\nCette action est irréversible.',
                              () => vm.deleteAccount(account.uid),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmAction(
      BuildContext context, String message, Future<bool> Function() action) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmation'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.errorColor,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await action();
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  void _showCreateAccountDialog(BuildContext context) {
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final balanceCtrl = TextEditingController(text: '0');
    String accountType = 'standard';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Créer un compte client'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nom complet'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordCtrl,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Mot de passe'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balanceCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Solde initial (FCFA)'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: accountType,
                  decoration:
                      const InputDecoration(labelText: 'Type de compte'),
                  items: const [
                    DropdownMenuItem(value: 'standard', child: Text('Standard')),
                    DropdownMenuItem(value: 'premium', child: Text('Premium')),
                    DropdownMenuItem(value: 'business', child: Text('Business')),
                  ],
                  onChanged: (v) {
                    setDialogState(() => accountType = v!);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final vm = context.read<AdminViewModel>();
                final success = await vm.createClientAccount(
                  email: emailCtrl.text,
                  password: passwordCtrl.text,
                  fullName: nameCtrl.text,
                  accountType: accountType,
                  initialBalance:
                      double.tryParse(balanceCtrl.text) ?? 0,
                );
                if (success && ctx.mounted) {
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carte d'un compte client avec actions.
class _AccountCard extends StatelessWidget {
  final AccountModel account;
  final VoidCallback onSuspend;
  final VoidCallback onReactivate;
  final VoidCallback onDelete;

  const _AccountCard({
    required this.account,
    required this.onSuspend,
    required this.onReactivate,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── En-tête ──
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: account.isActive
                      ? AppConstants.primaryColor.withOpacity(0.1)
                      : AppConstants.errorColor.withOpacity(0.1),
                  child: Text(
                    account.fullName.isNotEmpty
                        ? account.fullName[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      color: account.isActive
                          ? AppConstants.primaryColor
                          : AppConstants.errorColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        account.email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppConstants.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: account.isActive
                        ? AppConstants.successColor.withOpacity(0.1)
                        : AppConstants.errorColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    account.isActive ? 'Actif' : 'Suspendu',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: account.isActive
                          ? AppConstants.successColor
                          : AppConstants.errorColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // ── Détails ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _MiniInfo('N° compte', account.accountNumber),
                _MiniInfo('Type', account.accountType.toUpperCase()),
                _MiniInfo(
                  'Solde',
                  '${account.balance.toStringAsFixed(2)} FCFA',
                ),
              ],
            ),
            const SizedBox(height: 12),
            // ── Actions ──
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (account.isActive)
                  TextButton.icon(
                    onPressed: onSuspend,
                    icon: const Icon(Icons.pause_circle_outline, size: 18),
                    label: const Text('Suspendre', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppConstants.warningColor,
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: onReactivate,
                    icon: const Icon(Icons.play_circle_outline, size: 18),
                    label: const Text('Réactiver', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppConstants.successColor,
                    ),
                  ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Supprimer', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppConstants.errorColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniInfo extends StatelessWidget {
  final String label;
  final String value;

  const _MiniInfo(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppConstants.textSecondary),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

/// Chip de filtre.
class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? color;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? AppConstants.primaryColor;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? chipColor.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? chipColor : AppConstants.dividerColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? chipColor : AppConstants.textSecondary,
          ),
        ),
      ),
    );
  }
}
