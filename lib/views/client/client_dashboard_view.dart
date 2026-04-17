import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/client_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../utils/app_constants.dart';
import 'transfer_view.dart';
import 'transactions_view.dart';
import 'notifications_view.dart';

/// Vue principale de l'espace client.
///
/// Affiche le solde en temps réel, les transactions récentes,
/// et la navigation vers les fonctionnalités.
/// Observe le ClientViewModel — aucune logique métier.
class ClientDashboardView extends StatefulWidget {
  const ClientDashboardView({super.key});

  @override
  State<ClientDashboardView> createState() => _ClientDashboardViewState();
}

class _ClientDashboardViewState extends State<ClientDashboardView> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Initialiser le ViewModel après le premier build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClientViewModel>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _HomeTab(),
      const TransactionsView(),
      const NotificationsView(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: Consumer<ClientViewModel>(
        builder: (context, vm, _) {
          return BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home),
                label: 'Accueil',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long),
                label: 'Transactions',
              ),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: vm.unreadNotificationsCount > 0,
                  label: Text('${vm.unreadNotificationsCount}'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                activeIcon: Badge(
                  isLabelVisible: vm.unreadNotificationsCount > 0,
                  label: Text('${vm.unreadNotificationsCount}'),
                  child: const Icon(Icons.notifications),
                ),
                label: 'Notifications',
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Onglet Accueil avec solde et actions rapides.
class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    return Consumer2<ClientViewModel, AuthViewModel>(
      builder: (context, clientVm, authVm, _) {
        return CustomScrollView(
          slivers: [
            // ── App Bar ──
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              backgroundColor: AppConstants.primaryColor,
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: () => authVm.signOut(),
                  tooltip: 'Déconnexion',
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: _buildBalanceHeader(clientVm),
              ),
            ),

            // ── Contenu ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.paddingMedium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Actions rapides ──
                    _buildQuickActions(context),

                    const SizedBox(height: 24),

                    // ── Informations du compte ──
                    _buildAccountInfo(clientVm),

                    const SizedBox(height: 24),

                    // ── Transactions récentes ──
                    _buildRecentTransactions(clientVm),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBalanceHeader(ClientViewModel vm) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppConstants.primaryColor, AppConstants.primaryLight],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bonjour, ${vm.account?.fullName ?? ''}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Solde disponible',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                vm.formattedBalance,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionCard(
            icon: Icons.send,
            label: 'Transférer',
            color: AppConstants.primaryColor,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TransferView()),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionCard(
            icon: Icons.history,
            label: 'Historique',
            color: AppConstants.accentColor,
            onTap: () {
              // Naviguer vers l'onglet transactions
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionCard(
            icon: Icons.qr_code,
            label: 'Mon compte',
            color: AppConstants.warningColor,
            onTap: () {
              _showAccountDetails(context);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAccountInfo(ClientViewModel vm) {
    if (vm.account == null) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informations du compte',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppConstants.textPrimary,
              ),
            ),
            const Divider(),
            _InfoRow(
              label: 'N° de compte',
              value: vm.account!.accountNumber,
            ),
            _InfoRow(
              label: 'Type',
              value: vm.account!.accountType.toUpperCase(),
            ),
            _InfoRow(
              label: 'Frais de transfert',
              value: vm.currentFeeInfo,
            ),
            _InfoRow(
              label: 'Statut',
              value: vm.account!.isActive ? 'Actif' : 'Suspendu',
              valueColor: vm.account!.isActive
                  ? AppConstants.successColor
                  : AppConstants.errorColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactions(ClientViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Transactions récentes',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppConstants.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (vm.transactions.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Aucune transaction',
                  style: TextStyle(color: AppConstants.textSecondary),
                ),
              ),
            ),
          )
        else
          ...vm.transactions.take(5).map((txn) {
            final isCredit = vm.isCredit(txn);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isCredit
                      ? AppConstants.successColor.withOpacity(0.1)
                      : AppConstants.errorColor.withOpacity(0.1),
                  child: Icon(
                    isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                    color: isCredit
                        ? AppConstants.successColor
                        : AppConstants.errorColor,
                    size: 20,
                  ),
                ),
                title: Text(
                  vm.getTransactionLabel(txn),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                subtitle: Text(
                  txn.description ?? '',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  vm.formatTransactionAmount(txn),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isCredit
                        ? AppConstants.successColor
                        : AppConstants.errorColor,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  void _showAccountDetails(BuildContext context) {
    final vm = context.read<ClientViewModel>();
    if (vm.account == null) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.account_balance,
              size: 48,
              color: AppConstants.primaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              vm.account!.fullName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              vm.account!.accountNumber,
              style: const TextStyle(
                fontSize: 18,
                color: AppConstants.primaryColor,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              vm.account!.email,
              style: const TextStyle(color: AppConstants.textSecondary),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Carte d'action rapide.
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.1),
                radius: 22,
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne d'information clé-valeur.
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppConstants.textSecondary,
              fontSize: 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: valueColor ?? AppConstants.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
