import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../viewmodels/client_viewmodel.dart';
import '../../models/notification_model.dart';
import '../../utils/app_constants.dart';

/// Vue des notifications du client.
///
/// Affiche les notifications push en temps réel (crédits, débits).
/// Observe le ClientViewModel — aucune logique métier.
class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        automaticallyImplyLeading: false,
        actions: [
          Consumer<ClientViewModel>(
            builder: (context, vm, _) {
              if (vm.unreadNotificationsCount == 0) {
                return const SizedBox.shrink();
              }
              return TextButton.icon(
                onPressed: () => vm.markAllNotificationsAsRead(),
                icon: const Icon(Icons.done_all, color: Colors.white, size: 18),
                label: const Text(
                  'Tout lire',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<ClientViewModel>(
        builder: (context, vm, _) {
          if (vm.notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: AppConstants.textSecondary,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucune notification',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppConstants.textSecondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Vous serez notifié lors des crédits sur votre compte.',
                    style: TextStyle(fontSize: 13, color: AppConstants.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            itemCount: vm.notifications.length,
            itemBuilder: (context, index) {
              final notification = vm.notifications[index];
              return _NotificationCard(
                notification: notification,
                onTap: () {
                  if (!notification.isRead) {
                    vm.markNotificationAsRead(notification.id);
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

/// Carte d'une notification individuelle.
class _NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy à HH:mm');
    final isCredit = notification.type == 'credit';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: notification.isRead ? null : AppConstants.primaryColor.withOpacity(0.03),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusSmall),
        side: notification.isRead
            ? BorderSide.none
            : BorderSide(color: AppConstants.primaryColor.withOpacity(0.15)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: _getIconColor(isCredit).withOpacity(0.1),
          child: Icon(
            _getIcon(notification.type),
            color: _getIconColor(isCredit),
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                notification.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      notification.isRead ? FontWeight.w400 : FontWeight.w600,
                ),
              ),
            ),
            if (!notification.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppConstants.primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              notification.body,
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              dateFormat.format(notification.createdAt),
              style: const TextStyle(
                fontSize: 11,
                color: AppConstants.textSecondary,
              ),
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'credit':
        return Icons.arrow_downward;
      case 'debit':
        return Icons.arrow_upward;
      case 'alert':
        return Icons.warning_amber;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _getIconColor(bool isCredit) {
    return isCredit ? AppConstants.successColor : AppConstants.warningColor;
  }
}
