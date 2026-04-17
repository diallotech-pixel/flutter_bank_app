import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/account_model.dart';
import '../models/transaction_model.dart';
import '../models/notification_model.dart';
import '../services/account_service.dart';
import '../services/transaction_service.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';
import '../patterns/transfer_fee_strategy.dart';

/// ViewModel pour l'espace client.
///
/// Gère l'état du compte, l'historique des transactions,
/// les notifications et la logique de présentation.
/// Aucune dépendance vers dart:ui ou les widgets Flutter.
class ClientViewModel extends ChangeNotifier implements TransactionObserver {
  final AccountService _accountService = AccountService();
  final TransactionService _transactionService = TransactionService();
  final NotificationService _notificationService = NotificationService();
  final AuthService _authService = AuthService.instance;

  // ── État ──
  AccountModel? _account;
  List<TransactionModel> _transactions = [];
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  // ── Subscriptions ──
  StreamSubscription? _accountSub;
  StreamSubscription? _transactionsSub;
  StreamSubscription? _notificationsSub;

  // ── Getters ──
  AccountModel? get account => _account;
  List<TransactionModel> get transactions => _transactions;
  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  /// Solde formaté pour l'affichage.
  String get formattedBalance {
    if (_account == null) return '0.00 FCFA';
    return '${_account!.balance.toStringAsFixed(2)} FCFA';
  }

  /// Nombre de notifications non lues.
  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  /// Frais actuels selon le type de compte.
  String get currentFeeInfo {
    if (_account == null) return '';
    final strategy =
        TransferFeeContext.getStrategyForAccountType(_account!.accountType);
    return '${strategy.feePercentage}% (${strategy.strategyName})';
  }

  // ──────────────────────────────────────────────
  // Initialisation
  // ──────────────────────────────────────────────

  /// Initialise le ViewModel et démarre les streams temps réel.
  void initialize() {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;

    // S'enregistrer comme observateur (Pattern Observateur)
    _notificationService.addObserver(this);

    // Stream du compte (temps réel)
    _accountSub = _accountService.getAccountStream(uid).listen((account) {
      _account = account;
      notifyListeners();
    });

    // Stream des transactions
    _transactionsSub =
        _transactionService.getTransactionsStream(uid).listen((txns) {
      _transactions = txns;
      notifyListeners();
    });

    // Stream des notifications
    _notificationsSub =
        _notificationService.getNotificationsStream(uid).listen((notifs) {
      _notifications = notifs;
      notifyListeners();
    });
  }

  // ──────────────────────────────────────────────
  // Transfert d'argent
  // ──────────────────────────────────────────────

  /// Effectue un transfert vers un autre compte.
  Future<bool> transfer({
    required String receiverAccountNumber,
    required double amount,
    String? description,
  }) async {
    _setLoading(true);
    _clearMessages();

    try {
      if (_account == null) {
        _setError('Compte non chargé.');
        return false;
      }

      // Validation
      if (receiverAccountNumber.trim().isEmpty) {
        _setError('Numéro de compte destinataire requis.');
        return false;
      }
      if (amount <= 0) {
        _setError('Le montant doit être supérieur à 0.');
        return false;
      }

      await _transactionService.transferMoney(
        sender: _account!,
        receiverAccountNumber: receiverAccountNumber.trim(),
        amount: amount,
        description: description,
      );

      _successMessage = 'Transfert de ${amount.toStringAsFixed(2)} FCFA effectué avec succès.';
      notifyListeners();
      return true;
    } on Exception catch (e) {
      _setError(e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Calcule un aperçu des frais pour un montant donné.
  Map<String, double> calculateFeePreview(double amount) {
    if (_account == null || amount <= 0) {
      return {'fee': 0, 'total': 0};
    }

    final strategy =
        TransferFeeContext.getStrategyForAccountType(_account!.accountType);
    final context = TransferFeeContext(strategy);
    final fee = context.calculateFee(amount);

    return {
      'fee': fee,
      'total': amount + fee,
      'percentage': strategy.feePercentage,
    };
  }

  // ──────────────────────────────────────────────
  // Notifications
  // ──────────────────────────────────────────────

  /// Marque une notification comme lue.
  Future<void> markNotificationAsRead(String notificationId) async {
    await _notificationService.markAsRead(notificationId);
  }

  /// Marque toutes les notifications comme lues.
  Future<void> markAllNotificationsAsRead() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;
    await _notificationService.markAllAsRead(uid);
  }

  // ── Pattern Observateur : callbacks ──

  @override
  void onCreditReceived(NotificationModel notification) {
    // Géré automatiquement par le stream Firestore
  }

  @override
  void onDebitProcessed(NotificationModel notification) {
    // Géré automatiquement par le stream Firestore
  }

  // ──────────────────────────────────────────────
  // Logique de présentation
  // ──────────────────────────────────────────────

  /// Détermine si une transaction est un crédit ou débit pour l'utilisateur.
  bool isCredit(TransactionModel transaction) {
    return transaction.receiverUid == _account?.uid;
  }

  /// Formate le montant d'une transaction avec signe.
  String formatTransactionAmount(TransactionModel transaction) {
    final sign = isCredit(transaction) ? '+' : '-';
    final amount = isCredit(transaction)
        ? transaction.amount
        : transaction.totalDebited;
    return '$sign${amount.toStringAsFixed(2)} FCFA';
  }

  /// Retourne le libellé d'une transaction.
  String getTransactionLabel(TransactionModel transaction) {
    if (isCredit(transaction)) {
      return 'Reçu de ${transaction.senderName}';
    }
    return 'Envoyé à ${transaction.receiverName}';
  }

  // ──────────────────────────────────────────────
  // Gestion d'état interne
  // ──────────────────────────────────────────────

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    _isLoading = false;
    notifyListeners();
  }

  void _clearMessages() {
    _errorMessage = null;
    _successMessage = null;
  }

  /// Efface les messages d'erreur/succès.
  void clearMessages() {
    _clearMessages();
    notifyListeners();
  }

  /// Libère les ressources (streams, observateurs).
  @override
  void dispose() {
    _accountSub?.cancel();
    _transactionsSub?.cancel();
    _notificationsSub?.cancel();
    _notificationService.removeObserver(this);
    super.dispose();
  }
}
