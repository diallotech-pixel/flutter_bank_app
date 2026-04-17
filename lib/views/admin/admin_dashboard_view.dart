import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/admin_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../utils/app_constants.dart';
import 'admin_accounts_view.dart';
import 'admin_transactions_view.dart';
import 'admin_stats_view.dart';

/// Vue principale du tableau de bord administrateur.
///
/// Affiche un récapitulatif des comptes et transactions,
/// avec navigation vers la gestion détaillée.
/// Observe le AdminViewModel — aucune logique métier.
class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key});

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminViewModel>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _AdminHomeTab(),
      const AdminAccountsView(),
      const AdminTransactionsView(),
      const AdminStatsView(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outlined),
            activeIcon: Icon(Icons.people),
            label: 'Comptes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.swap_horiz),
            activeIcon: Icon(Icons.swap_horiz),
            label: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart),
            label: 'Statistiques',
          ),
        ],
      ),
    );
  }
}

/// Onglet d'accueil admin avec KPIs.
class _AdminHomeTab extends StatelessWidget {
  const _AdminHomeTab();

  @override
  Widget build(BuildContext context) {
    return Consumer2<AdminViewModel, AuthViewModel>(
      builder: (context, adminVm, authVm, _) {
        return CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 140,
              pinned: true,
              backgroundColor: AppConstants.primaryDark,
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => adminVm.refreshStatistics(),
                  tooltip: 'Rafraîchir',
                ),
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: () => authVm.signOut(),
                  tooltip: 'Déconnexion',
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppConstants.primaryDark, AppConstants.primaryColor],
                    ),
                  ),
                  child: const SafeArea(
                    child: Padding(
                      padding: EdgeInsets.all(AppConstants.paddingLarge),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'Administration',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tableau de bord de gestion',
                            style: TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: adminVm.isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(AppConstants.paddingMedium),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── KPIs ──
                          _buildKpiGrid(adminVm),

                          const SizedBox(height: 24),

                          // ── Messages ──
                          if (adminVm.errorMessage != null)
                            _buildMessageBanner(
                                adminVm.errorMessage!, false),
                          if (adminVm.successMessage != null)
                            _buildMessageBanner(
                                adminVm.successMessage!, true),

                          // ── Transactions récentes ──
                          const Text(
                            'Dernières transactions',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppConstants.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildRecentTransactions(adminVm),
                        ],
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildKpiGrid(AdminViewModel vm) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _KpiCard(
          icon: Icons.people,
          label: 'Total clients',
          value: '${vm.totalClients}',
          color: AppConstants.primaryColor,
          subtitle:
              '${vm.accountStatusCounts['active'] ?? 0} actifs, ${vm.accountStatusCounts['inactive'] ?? 0} suspendus',
        ),
        _KpiCard(
          icon: Icons.account_balance_wallet,
          label: 'Solde total',
          value: vm.formattedTotalBalance,
          color: AppConstants.accentColor,
        ),
        _KpiCard(
          icon: Icons.swap_horiz,
          label: 'Volume transactions',
          value: vm.formattedTransactionVolume,
          color: AppConstants.warningColor,
        ),
        _KpiCard(
          icon: Icons.monetization_on,
          label: 'Frais perçus',
          value: vm.formattedTotalFees,
          color: AppConstants.successColor,
        ),
      ],
    );
  }

  Widget _buildRecentTransactions(AdminViewModel vm) {
    if (vm.recentTransactions.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Aucune transaction récente.',
              style: TextStyle(color: AppConstants.textSecondary),
            ),
          ),
        ),
      );
    }

    return Column(
      children: vm.recentTransactions.take(5).map((txn) {
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFEBF5FB),
              child: Icon(Icons.swap_horiz, color: AppConstants.primaryColor, size: 20),
            ),
            title: Text(
              '${txn.senderName} → ${txn.receiverName}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              '${txn.amount.toStringAsFixed(2)} FCFA • Frais : ${txn.fee.toStringAsFixed(2)} FCFA',
              style: const TextStyle(fontSize: 11),
            ),
            trailing: Text(
              txn.status.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: txn.status == 'completed'
                    ? AppConstants.successColor
                    : AppConstants.warningColor,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMessageBanner(String message, bool isSuccess) {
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
            color: isSuccess ? AppConstants.successColor : AppConstants.errorColor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isSuccess ? AppConstants.successColor : AppConstants.errorColor,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte KPI individuelle.
class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String? subtitle;

  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppConstants.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: const TextStyle(fontSize: 10, color: AppConstants.textSecondary),
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}
