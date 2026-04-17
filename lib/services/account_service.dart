import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/account_model.dart';

/// Service de gestion des comptes clients dans Firestore.
///
/// Fournit les opérations CRUD sur les comptes bancaires
/// et les fonctionnalités de recherche/filtrage.
class AccountService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'accounts';

  // ──────────────────────────────────────────────
  // Lecture
  // ──────────────────────────────────────────────

  /// Récupère un compte par son UID.
  Future<AccountModel?> getAccountByUid(String uid) async {
    final doc = await _firestore.collection(_collection).doc(uid).get();
    if (!doc.exists) return null;
    return AccountModel.fromMap(doc.data()!);
  }

  /// Récupère un compte par son numéro de compte.
  Future<AccountModel?> getAccountByNumber(String accountNumber) async {
    final query = await _firestore
        .collection(_collection)
        .where('accountNumber', isEqualTo: accountNumber)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return AccountModel.fromMap(query.docs.first.data());
  }

  /// Stream temps réel d'un compte spécifique.
  Stream<AccountModel?> getAccountStream(String uid) {
    return _firestore.collection(_collection).doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AccountModel.fromMap(doc.data()!);
    });
  }

  /// Stream de tous les comptes clients (pour l'admin).
  Stream<List<AccountModel>> getAllAccountsStream() {
    return _firestore
        .collection(_collection)
        .where('role', isEqualTo: 'client')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AccountModel.fromMap(doc.data()))
            .toList());
  }

  /// Récupère tous les comptes clients (one-shot).
  Future<List<AccountModel>> getAllClientAccounts() async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('role', isEqualTo: 'client')
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => AccountModel.fromMap(doc.data()))
        .toList();
  }

  // ──────────────────────────────────────────────
  // Écriture
  // ──────────────────────────────────────────────

  /// Met à jour le solde d'un compte.
  Future<void> updateBalance(String uid, double newBalance) async {
    await _firestore.collection(_collection).doc(uid).update({
      'balance': newBalance,
    });
  }

  /// Met à jour les informations d'un compte.
  Future<void> updateAccount(String uid, Map<String, dynamic> data) async {
    await _firestore.collection(_collection).doc(uid).update(data);
  }

  // ──────────────────────────────────────────────
  // Admin : Gestion des comptes
  // ──────────────────────────────────────────────

  /// Suspend un compte client.
  Future<void> suspendAccount(String uid) async {
    await _firestore.collection(_collection).doc(uid).update({
      'isActive': false,
    });
  }

  /// Réactive un compte client suspendu.
  Future<void> reactivateAccount(String uid) async {
    await _firestore.collection(_collection).doc(uid).update({
      'isActive': true,
    });
  }

  /// Supprime un compte client.
  Future<void> deleteAccount(String uid) async {
    await _firestore.collection(_collection).doc(uid).delete();
  }

  // ──────────────────────────────────────────────
  // Statistiques (Admin)
  // ──────────────────────────────────────────────

  /// Compte le nombre total de clients.
  Future<int> getTotalClientsCount() async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('role', isEqualTo: 'client')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  /// Calcule le solde total de tous les comptes clients.
  Future<double> getTotalBalance() async {
    final accounts = await getAllClientAccounts();
    return accounts.fold<double>(0.0, (sum, account) => sum + account.balance);
  }

  /// Compte les comptes actifs et inactifs.
  Future<Map<String, int>> getAccountStatusCounts() async {
    final accounts = await getAllClientAccounts();
    final active = accounts.where((a) => a.isActive).length;
    final inactive = accounts.length - active;
    return {'active': active, 'inactive': inactive};
  }
}
