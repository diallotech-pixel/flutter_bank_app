import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/account_model.dart';
import '../models/transaction_model.dart';
import '../services/account_service.dart';
import '../services/transaction_service.dart';
import '../services/auth_service.dart';

/// ViewModel pour le tableau de bord administrateur.
///
/// Gère l'état des comptes clients, les statistiques,
/// et les opérations d'administration.
/// Aucune dépendance vers dart:ui ou les widgets Flutter.
class AdminViewModel extends ChangeNotifier {
  final AccountService _accountService = AccountService();
  final TransactionService _transactionService = TransactionService();
  final AuthService _authService = AuthService.instance;

  // ── État ──
  List<AccountModel> _clientAccounts = [];
  List<TransactionModel> _recentTransactions = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  // ── Statistiques ──
  int _totalClients = 0;
  double _totalBalance = 0;
  double _totalTransactionVolume = 0;
  double _totalFees = 0;
  Map<String, int> _accountStatusCounts = {'active': 0, 'inactive': 0};
  Map<String, double> _dailyTransactionStats = {};

  // ── Subscriptions ──
  StreamSubscription? _accountsSub;

  // ── Getters ──
  List<AccountModel> get clientAccounts => _clientAccounts;
  List<TransactionModel> get recentTransactions => _recentTransactions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  int get totalClients => _totalClients;
  double get totalBalance => _totalBalance;
  double get totalTransactionVolume => _totalTransactionVolume;
  double get totalFees => _totalFees;
  Map<String, int> get accountStatusCounts => _accountStatusCounts;
  Map<String, double> get dailyTransactionStats => _dailyTransactionStats;

  /// Solde total formaté.
  String get formattedTotalBalance =>
      '${_totalBalance.toStringAsFixed(2)} FCFA';

  /// Volume total formaté.
  String get formattedTransactionVolume =>
      '${_totalTransactionVolume.toStringAsFixed(2)} FCFA';

  /// Total des frais formaté.
  String get formattedTotalFees =>
      '${_totalFees.toStringAsFixed(2)} FCFA';

  // ──────────────────────────────────────────────
  // Initialisation
  // ──────────────────────────────────────────────

  /// Initialise le ViewModel admin et charge toutes les données.
  Future<void> initialize() async {
    _setLoading(true);

    try {
      // Stream des comptes clients en temps réel
      _accountsSub =
          _accountService.getAllAccountsStream().listen((accounts) {
        _clientAccounts = accounts;
        _totalClients = accounts.length;
        _totalBalance =
            accounts.fold(0.0, (sum, a) => sum + a.balance);
        _accountStatusCounts = {
          'active': accounts.where((a) => a.isActive).length,
          'inactive': accounts.where((a) => !a.isActive).length,
        };
        notifyListeners();
      });

      // Charger les statistiques
      await _loadStatistics();
    } catch (e) {
      _setError('Erreur de chargement des données.');
    } finally {
      _setLoading(false);
    }
  }

  /// Charge les statistiques de transactions.
  Future<void> _loadStatistics() async {
    _recentTransactions =
        await _transactionService.getRecentTransactions(limit: 20);
    _totalTransactionVolume =
        await _transactionService.getTotalTransactionVolume();
    _totalFees = await _transactionService.getTotalFees();
    _dailyTransactionStats =
        await _transactionService.getDailyTransactionStats();
    notifyListeners();
  }

  /// Rafraîchit les statistiques.
  Future<void> refreshStatistics() async {
    _setLoading(true);
    try {
      await _loadStatistics();
    } catch (e) {
      _setError('Erreur lors du rafraîchissement.');
    } finally {
      _setLoading(false);
    }
  }

  // ──────────────────────────────────────────────
  // Gestion des comptes clients
  // ──────────────────────────────────────────────

  /// Suspend un compte client.
  Future<bool> suspendAccount(String uid) async {
    _clearMessages();
    try {
      await _accountService.suspendAccount(uid);
      _successMessage = 'Compte suspendu avec succès.';
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Erreur lors de la suspension du compte.');
      return false;
    }
  }

  /// Réactive un compte client.
  Future<bool> reactivateAccount(String uid) async {
    _clearMessages();
    try {
      await _accountService.reactivateAccount(uid);
      _successMessage = 'Compte réactivé avec succès.';
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Erreur lors de la réactivation du compte.');
      return false;
    }
  }

  /// Supprime un compte client.
  Future<bool> deleteAccount(String uid) async {
    _clearMessages();
    try {
      await _accountService.deleteAccount(uid);
      _successMessage = 'Compte supprimé avec succès.';
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Erreur lors de la suppression du compte.');
      return false;
    }
  }

  /// Crée un nouveau compte client (par l'admin).
  Future<bool> createClientAccount({
    required String email,
    required String password,
    required String fullName,
    String accountType = 'standard',
    double initialBalance = 0.0,
  }) async {
    _setLoading(true);
    _clearMessages();

    try {
      // Validation
      if (email.trim().isEmpty || fullName.trim().isEmpty) {
        _setError('Email et nom complet requis.');
        return false;
      }
      if (password.length < 6) {
        _setError('Le mot de passe doit contenir au moins 6 caractères.');
        return false;
      }

      // Créer le compte via AuthService
      final account = await _authService.signUp(
        email: email.trim(),
        password: password,
        fullName: fullName.trim(),
        accountType: accountType,
      );

      // Mettre à jour le solde initial si > 0
      if (initialBalance > 0) {
        await _accountService.updateBalance(account.uid, initialBalance);
      }

      _successMessage = 'Compte créé pour $fullName.';
      notifyListeners();
      return true;
    } on Exception catch (e) {
      _setError(e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ──────────────────────────────────────────────
  // Logique de présentation
  // ──────────────────────────────────────────────

  /// Données pour le graphique des transactions quotidiennes.
  List<Map<String, dynamic>> get chartData {
    return _dailyTransactionStats.entries.map((entry) {
      return {
        'day': entry.key,
        'amount': entry.value,
      };
    }).toList();
  }

  /// Filtre les comptes par statut.
  List<AccountModel> getFilteredAccounts({bool? isActive}) {
    if (isActive == null) return _clientAccounts;
    return _clientAccounts.where((a) => a.isActive == isActive).toList();
  }

  /// Recherche dans les comptes clients.
  List<AccountModel> searchAccounts(String query) {
    if (query.isEmpty) return _clientAccounts;
    final lowerQuery = query.toLowerCase();
    return _clientAccounts.where((a) {
      return a.fullName.toLowerCase().contains(lowerQuery) ||
          a.email.toLowerCase().contains(lowerQuery) ||
          a.accountNumber.toLowerCase().contains(lowerQuery);
    }).toList();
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

  void clearMessages() {
    _clearMessages();
    notifyListeners();
  }

  @override
  void dispose() {
    _accountsSub?.cancel();
    super.dispose();
  }
}
