import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/notification_model.dart';

/// Pattern Observateur pour la gestion des notifications.
///
/// Permet aux clients d'être notifiés automatiquement
/// lorsqu'un crédit est effectué sur leur compte.
/// Utilise Firebase Cloud Messaging (FCM) pour les notifications push.

// ──────────────────────────────────────────────
// Interface Observateur
// ──────────────────────────────────────────────

/// Contrat pour les observateurs de transactions.
abstract class TransactionObserver {
  /// Appelée quand un crédit est reçu.
  void onCreditReceived(NotificationModel notification);

  /// Appelée quand un débit est effectué.
  void onDebitProcessed(NotificationModel notification);
}

// ──────────────────────────────────────────────
// Sujet Observable
// ──────────────────────────────────────────────

/// Gestionnaire central des notifications (Sujet du pattern Observateur).
///
/// Maintient une liste d'observateurs et les notifie
/// lorsqu'une transaction affecte leur compte.
class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Liste des observateurs enregistrés.
  final List<TransactionObserver> _observers = [];

  // ── Gestion des observateurs ──

  /// Enregistre un nouvel observateur.
  void addObserver(TransactionObserver observer) {
    if (!_observers.contains(observer)) {
      _observers.add(observer);
    }
  }

  /// Retire un observateur.
  void removeObserver(TransactionObserver observer) {
    _observers.remove(observer);
  }

  /// Notifie tous les observateurs d'un crédit.
  void _notifyCreditReceived(NotificationModel notification) {
    for (final observer in _observers) {
      observer.onCreditReceived(notification);
    }
  }

  /// Notifie tous les observateurs d'un débit.
  void _notifyDebitProcessed(NotificationModel notification) {
    for (final observer in _observers) {
      observer.onDebitProcessed(notification);
    }
  }

  // ── Initialisation FCM ──

  /// Initialise Firebase Cloud Messaging et demande les permissions.
  Future<void> initialize() async {
    // Demander la permission de notification
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // Récupérer le token FCM
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveTokenToFirestore(token);
      }

      // Écouter le rafraîchissement du token
      _messaging.onTokenRefresh.listen(_saveTokenToFirestore);

      // Gérer les messages en foreground
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Gérer les messages lorsque l'app est ouverte depuis une notification
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
    }
  }

  /// Sauvegarde le token FCM dans Firestore pour l'utilisateur.
  Future<void> _saveTokenToFirestore(String token) async {
    // Le token sera associé à l'utilisateur connecté
    // via le AuthService.instance.currentUser
  }

  /// Gère les messages reçus en foreground.
  void _handleForegroundMessage(RemoteMessage message) {
    final notification = NotificationModel(
      id: message.messageId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      title: message.notification?.title ?? 'Notification',
      body: message.notification?.body ?? '',
      type: message.data['type'] ?? 'system',
      data: message.data,
    );

    if (message.data['type'] == 'credit') {
      _notifyCreditReceived(notification);
    } else {
      _notifyDebitProcessed(notification);
    }
  }

  /// Gère l'ouverture de l'app depuis une notification.
  void _handleMessageOpenedApp(RemoteMessage message) {
    // Navigation vers l'écran pertinent selon le type de notification
  }

  // ── Envoi de notifications ──

  /// Crée et envoie une notification de crédit.
  ///
  /// Stocke la notification dans Firestore et notifie
  /// les observateurs locaux.
  Future<void> sendCreditNotification({
    required String userId,
    required String senderName,
    required double amount,
  }) async {
    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      title: 'Crédit reçu',
      body: 'Vous avez reçu ${amount.toStringAsFixed(2)} FCFA de $senderName.',
      type: 'credit',
      data: {'amount': amount, 'senderName': senderName},
    );

    // Stocker dans Firestore
    await _firestore
        .collection('notifications')
        .doc(notification.id)
        .set(notification.toMap());

    // Notifier les observateurs
    _notifyCreditReceived(notification);
  }

  /// Crée et envoie une notification de débit.
  Future<void> sendDebitNotification({
    required String userId,
    required String receiverName,
    required double amount,
    required double fee,
  }) async {
    final total = amount + fee;
    final notification = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      title: 'Transfert effectué',
      body:
          'Transfert de ${amount.toStringAsFixed(2)} FCFA vers $receiverName. '
          'Frais : ${fee.toStringAsFixed(2)} FCFA. Total débité : ${total.toStringAsFixed(2)} FCFA.',
      type: 'debit',
      data: {
        'amount': amount,
        'fee': fee,
        'receiverName': receiverName,
      },
    );

    await _firestore
        .collection('notifications')
        .doc(notification.id)
        .set(notification.toMap());

    _notifyDebitProcessed(notification);
  }

  // ── Lecture des notifications ──

  /// Stream des notifications d'un utilisateur (temps réel).
  Stream<List<NotificationModel>> getNotificationsStream(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromMap(doc.data()))
            .toList());
  }

  /// Marque une notification comme lue.
  Future<void> markAsRead(String notificationId) async {
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  /// Marque toutes les notifications d'un utilisateur comme lues.
  Future<void> markAllAsRead(String userId) async {
    final batch = _firestore.batch();
    final unread = await _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }
}
