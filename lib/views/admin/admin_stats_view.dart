import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../viewmodels/admin_viewmodel.dart';
import '../../utils/app_constants.dart';

/// Vue des statistiques et graphiques pour l'administrateur.
///
/// Affiche des graphiques de transactions et répartition des comptes
/// en utilisant le package fl_chart.
/// Observe le AdminViewModel — aucune logique métier.
class AdminStatsView extends StatelessWidget {
  const AdminStatsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistiques'),
        automaticallyImplyLeading: false,
        actions: [
          Consumer<AdminViewModel>(
            builder: (context, vm, _) => IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => vm.refreshStatistics(),
            ),
          ),
        ],
      ),
      body: Consumer<AdminViewModel>(
        builder: (context, vm, _) {
          if (vm.isLoading && vm.dailyTransactionStats.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Graphique des transactions quotidiennes ──
                _buildSectionTitle('Volume des transactions (7 derniers jours)'),
                const SizedBox(height: 12),
                _buildBarChart(vm),

                const SizedBox(height: 32),

                // ── Répartition des comptes ──
                _buildSectionTitle('Répartition des comptes'),
                const SizedBox(height: 12),
                _buildPieChart(vm),

                const SizedBox(height: 32),

                // ── Répartition par type de compte ──
                _buildSectionTitle('Types de comptes'),
                const SizedBox(height: 12),
                _buildAccountTypeChart(vm),

                const SizedBox(height: 32),

                // ── Récapitulatif ──
                _buildSummaryCards(vm),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppConstants.textPrimary,
      ),
    );
  }

  /// Graphique à barres : volume des transactions par jour.
  Widget _buildBarChart(AdminViewModel vm) {
    final data = vm.chartData;

    if (data.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text(
              'Pas de données de transactions.',
              style: TextStyle(color: AppConstants.textSecondary),
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: data
                      .map((d) => (d['amount'] as double))
                      .reduce((a, b) => a > b ? a : b) *
                  1.2,
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  tooltipRoundedRadius: 8,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      '${data[group.x.toInt()]['day']}\n${rod.toY.toStringAsFixed(0)} FCFA',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < data.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            data[index]['day'] as String,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppConstants.textSecondary,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 50,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        '${(value / 1000).toStringAsFixed(0)}k',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppConstants.textSecondary,
                        ),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: 1,
                getDrawingHorizontalLine: (value) {
                  return FlLine(
                    color: AppConstants.dividerColor,
                    strokeWidth: 1,
                  );
                },
              ),
              borderData: FlBorderData(show: false),
              barGroups: data.asMap().entries.map((entry) {
                return BarChartGroupData(
                  x: entry.key,
                  barRods: [
                    BarChartRodData(
                      toY: entry.value['amount'] as double,
                      color: AppConstants.primaryColor,
                      width: 20,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4)),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  /// Graphique en camembert : comptes actifs vs inactifs.
  Widget _buildPieChart(AdminViewModel vm) {
    final active = vm.accountStatusCounts['active'] ?? 0;
    final inactive = vm.accountStatusCounts['inactive'] ?? 0;
    final total = active + inactive;

    if (total == 0) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text(
              'Aucun compte client.',
              style: TextStyle(color: AppConstants.textSecondary),
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              height: 150,
              width: 150,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 30,
                  sections: [
                    PieChartSectionData(
                      value: active.toDouble(),
                      color: AppConstants.successColor,
                      title: '$active',
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      radius: 40,
                    ),
                    PieChartSectionData(
                      value: inactive.toDouble(),
                      color: AppConstants.errorColor,
                      title: '$inactive',
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      radius: 40,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LegendItem(
                  color: AppConstants.successColor,
                  label: 'Actifs ($active)',
                ),
                const SizedBox(height: 8),
                _LegendItem(
                  color: AppConstants.errorColor,
                  label: 'Suspendus ($inactive)',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Répartition par type de compte.
  Widget _buildAccountTypeChart(AdminViewModel vm) {
    final accounts = vm.clientAccounts;
    final standard = accounts.where((a) => a.accountType == 'standard').length;
    final premium = accounts.where((a) => a.accountType == 'premium').length;
    final business = accounts.where((a) => a.accountType == 'business').length;

    if (accounts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              height: 150,
              width: 150,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 30,
                  sections: [
                    if (standard > 0)
                      PieChartSectionData(
                        value: standard.toDouble(),
                        color: AppConstants.primaryColor,
                        title: '$standard',
                        titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14),
                        radius: 40,
                      ),
                    if (premium > 0)
                      PieChartSectionData(
                        value: premium.toDouble(),
                        color: AppConstants.warningColor,
                        title: '$premium',
                        titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14),
                        radius: 40,
                      ),
                    if (business > 0)
                      PieChartSectionData(
                        value: business.toDouble(),
                        color: AppConstants.accentColor,
                        title: '$business',
                        titleStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14),
                        radius: 40,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LegendItem(
                    color: AppConstants.primaryColor,
                    label: 'Standard ($standard)'),
                const SizedBox(height: 8),
                _LegendItem(
                    color: AppConstants.warningColor,
                    label: 'Premium ($premium)'),
                const SizedBox(height: 8),
                _LegendItem(
                    color: AppConstants.accentColor,
                    label: 'Business ($business)'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Cartes récapitulatives.
  Widget _buildSummaryCards(AdminViewModel vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Récapitulatif'),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _SummaryRow(
                  icon: Icons.people,
                  label: 'Total des clients',
                  value: '${vm.totalClients}',
                ),
                const Divider(),
                _SummaryRow(
                  icon: Icons.account_balance_wallet,
                  label: 'Solde total en banque',
                  value: vm.formattedTotalBalance,
                ),
                const Divider(),
                _SummaryRow(
                  icon: Icons.swap_horiz,
                  label: 'Volume total transféré',
                  value: vm.formattedTransactionVolume,
                ),
                const Divider(),
                _SummaryRow(
                  icon: Icons.monetization_on,
                  label: 'Total des frais perçus',
                  value: vm.formattedTotalFees,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppConstants.primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppConstants.textSecondary),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
