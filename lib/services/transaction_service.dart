import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';
import '../models/account_model.dart';
import '../patterns/transfer_fee_strategy.dart';
import 'notification_service.dart';
import 'account_service.dart';

/// Service de gestion des transactions bancaires.
///
/// Orchestre les transferts d'argent entre comptes en utilisant
/// le pattern Stratégie pour le calcul des frais et le pattern
/// Observateur pour les notifications.
class TransactionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AccountService _accountService = AccountService();
  final NotificationService _notificationService = NotificationService();
  final String _collection = 'transactions';

  // ──────────────────────────────────────────────
  // Transfert d'argent
  // ──────────────────────────────────────────────

  /// Effectue un transfert d'argent entre deux comptes.
  ///
  /// Utilise le pattern Stratégie pour calculer les frais
  /// selon le type de compte de l'expéditeur.
  /// Utilise le pattern Observateur pour notifier le destinataire.
  ///
  /// Retourne la transaction créée en cas de succès.
  /// Lance une exception en cas d'erreur.
  Future<TransactionModel> transferMoney({
    required AccountModel sender,
    required String receiverAccountNumber,
    required double amount,
    String? description,
  }) async {
    // 1. Validation du montant
    if (amount <= 0) {
      throw Exception('Le montant doit être supérieur à 0.');
    }

    // 2. Vérifier que le compte de l'expéditeur est actif
    if (!sender.isActive) {
      throw Exception(
          'Votre compte est suspendu. Contactez l\'administrateur.');
    }

    // 3. Récupérer le compte du destinataire
    final receiver =
        await _accountService.getAccountByNumber(receiverAccountNumber);
    if (receiver == null) {
      throw Exception('Numéro de compte destinataire introuvable.');
    }

    if (!receiver.isActive) {
      throw Exception('Le compte destinataire est suspendu.');
    }

    if (sender.uid == receiver.uid) {
      throw Exception(
          'Vous ne pouvez pas transférer vers votre propre compte.');
    }

    // 4. Calculer les frais via le Pattern Stratégie
    final strategy =
        TransferFeeContext.getStrategyForAccountType(sender.accountType);
    final feeContext = TransferFeeContext(strategy);
    final fee = feeContext.calculateFee(amount);
    final totalDebited = amount + fee;

    // 5. Vérifier le solde suffisant (montant + frais)
    if (!sender.hasSufficientBalance(totalDebited)) {
      throw Exception(
        'Solde insuffisant. Montant : ${amount.toStringAsFixed(2)} FCFA + '
        'Frais (${strategy.feePercentage}%) : ${fee.toStringAsFixed(2)} FCFA = '
        'Total : ${totalDebited.toStringAsFixed(2)} FCFA. '
        'Solde disponible : ${sender.balance.toStringAsFixed(2)} FCFA.',
      );
    }

    // 6. Effectuer la transaction de manière atomique (batch Firestore)
    final transactionId = DateTime.now().millisecondsSinceEpoch.toString();

    final transaction = TransactionModel(
      id: transactionId,
      senderUid: sender.uid,
      senderName: sender.fullName,
      senderAccountNumber: sender.accountNumber,
      receiverUid: receiver.uid,
      receiverName: receiver.fullName,
      receiverAccountNumber: receiver.accountNumber,
      amount: amount,
      fee: fee,
      type: 'transfer',
      status: 'completed',
      description: description,
    );

    final batch = _firestore.batch();

    // Débiter l'expéditeur
    batch.update(
      _firestore.collection('accounts').doc(sender.uid),
      {'balance': sender.balance - totalDebited},
    );

    // Créditer le destinataire
    batch.update(
      _firestore.collection('accounts').doc(receiver.uid),
      {'balance': receiver.balance + amount},
    );

    // Enregistrer la transaction
    batch.set(
      _firestore.collection(_collection).doc(transactionId),
      transaction.toMap(),
    );

    // Exécuter le batch atomiquement
    await batch.commit();

    // 7. Notifications via le Pattern Observateur
    await _notificationService.sendCreditNotification(
      userId: receiver.uid,
      senderName: sender.fullName,
      amount: amount,
    );

    await _notificationService.sendDebitNotification(
      userId: sender.uid,
      receiverName: receiver.fullName,
      amount: amount,
      fee: fee,
    );

    return transaction;
  }

  // ──────────────────────────────────────────────
  // Historique des transactions
  // ──────────────────────────────────────────────

  /// Stream des transactions d'un utilisateur (temps réel).
  Stream<List<TransactionModel>> getTransactionsStream(String uid) {
    return _firestore
        .collection(_collection)
        .where(Filter.or(
          Filter('senderUid', isEqualTo: uid),
          Filter('receiverUid', isEqualTo: uid),
        ))
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TransactionModel.fromMap(doc.data()))
            .toList());
  }

  /// Récupère les transactions récentes (one-shot) pour l'admin.
  Future<List<TransactionModel>> getRecentTransactions({int limit = 20}) async {
    final snapshot = await _firestore
        .collection(_collection)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data()))
        .toList();
  }

  /// Récupère toutes les transactions (pour les statistiques admin).
  Future<List<TransactionModel>> getAllTransactions() async {
    final snapshot = await _firestore
        .collection(_collection)
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data()))
        .toList();
  }

  // ──────────────────────────────────────────────
  // Statistiques
  // ──────────────────────────────────────────────

  /// Calcule le volume total des transactions.
  Future<double> getTotalTransactionVolume() async {
    final transactions = await getAllTransactions();
    return transactions.fold<double>(0.0, (sum, t) => sum + t.amount);
  }

  /// Calcule le total des frais perçus.
  Future<double> getTotalFees() async {
    final transactions = await getAllTransactions();
    return transactions.fold<double>(0.0, (sum, t) => sum + t.fee);
  }

  /// Récupère les statistiques des transactions par jour (7 derniers jours).
  Future<Map<String, double>> getDailyTransactionStats() async {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));

    final snapshot = await _firestore
        .collection(_collection)
        .where('timestamp',
            isGreaterThanOrEqualTo: sevenDaysAgo.toIso8601String())
        .orderBy('timestamp')
        .get();

    final Map<String, double> dailyStats = {};
    for (final doc in snapshot.docs) {
      final transaction = TransactionModel.fromMap(doc.data());
      final dayKey =
          '${transaction.timestamp.day}/${transaction.timestamp.month}';
      dailyStats[dayKey] = (dailyStats[dayKey] ?? 0) + transaction.amount;
    }

    return dailyStats;
  }
}
