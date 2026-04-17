import 'package:flutter/foundation.dart';
import '../models/account_model.dart';
import '../services/auth_service.dart';

/// ViewModel pour la gestion de l'authentification.
///
/// Gère l'état de connexion, les validations de formulaire,
/// et communique avec le AuthService (Singleton).
/// Aucune dépendance vers dart:ui ou les widgets Flutter.
class AuthViewModel extends ChangeNotifier {
  final AuthService _authService = AuthService.instance;

  // ── État ──
  bool _isLoading = false;
  String? _errorMessage;
  AccountModel? _currentAccount;

  // ── Getters ──
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  AccountModel? get currentAccount => _currentAccount;
  bool get isAuthenticated => _currentAccount != null;
  bool get isAdmin => _currentAccount?.isAdmin ?? false;

  // ──────────────────────────────────────────────
  // Connexion
  // ──────────────────────────────────────────────

  /// Connecte un utilisateur avec email et mot de passe.
  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      // Validation
      final validationError = _validateLoginFields(email, password);
      if (validationError != null) {
        _setError(validationError);
        return false;
      }

      _currentAccount = await _authService.signIn(
        email: email.trim(),
        password: password,
      );

      notifyListeners();
      return true;
    } on Exception catch (e) {
      _setError(_mapFirebaseError(e.toString()));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ──────────────────────────────────────────────
  // Inscription
  // ──────────────────────────────────────────────

  /// Crée un nouveau compte utilisateur.
  Future<bool> signUp({
    required String email,
    required String password,
    required String confirmPassword,
    required String fullName,
    String accountType = 'standard',
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // Validation
      final validationError = _validateSignUpFields(
        email: email,
        password: password,
        confirmPassword: confirmPassword,
        fullName: fullName,
      );
      if (validationError != null) {
        _setError(validationError);
        return false;
      }

      _currentAccount = await _authService.signUp(
        email: email.trim(),
        password: password,
        fullName: fullName.trim(),
        accountType: accountType,
      );

      notifyListeners();
      return true;
    } on Exception catch (e) {
      _setError(_mapFirebaseError(e.toString()));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ──────────────────────────────────────────────
  // Déconnexion
  // ──────────────────────────────────────────────

  /// Déconnecte l'utilisateur courant.
  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _authService.signOut();
      _currentAccount = null;
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // ──────────────────────────────────────────────
  // Récupération du compte
  // ──────────────────────────────────────────────

  /// Charge les données du compte courant depuis Firestore.
  Future<void> loadCurrentAccount() async {
    _setLoading(true);
    try {
      _currentAccount = await _authService.fetchCurrentAccount();
      notifyListeners();
    } catch (e) {
      _setError('Impossible de charger le compte.');
    } finally {
      _setLoading(false);
    }
  }

  /// Réinitialisation du mot de passe.
  Future<bool> resetPassword(String email) async {
    _setLoading(true);
    _clearError();
    try {
      if (email.trim().isEmpty) {
        _setError('Veuillez entrer votre adresse email.');
        return false;
      }
      await _authService.resetPassword(email.trim());
      return true;
    } on Exception catch (e) {
      _setError(_mapFirebaseError(e.toString()));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ──────────────────────────────────────────────
  // Validation (logique de présentation)
  // ──────────────────────────────────────────────

  String? _validateLoginFields(String email, String password) {
    if (email.trim().isEmpty) return 'L\'adresse email est requise.';
    if (!_isValidEmail(email)) return 'Format d\'email invalide.';
    if (password.isEmpty) return 'Le mot de passe est requis.';
    if (password.length < 6) {
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    }
    return null;
  }

  String? _validateSignUpFields({
    required String email,
    required String password,
    required String confirmPassword,
    required String fullName,
  }) {
    if (fullName.trim().isEmpty) return 'Le nom complet est requis.';
    if (fullName.trim().length < 2) {
      return 'Le nom doit contenir au moins 2 caractères.';
    }
    final loginError = _validateLoginFields(email, password);
    if (loginError != null) return loginError;
    if (password != confirmPassword) {
      return 'Les mots de passe ne correspondent pas.';
    }
    return null;
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
        .hasMatch(email.trim());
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

  void _clearError() {
    _errorMessage = null;
  }

  /// Mappe les erreurs Firebase vers des messages lisibles en français.
  String _mapFirebaseError(String error) {
    if (error.contains('user-not-found')) {
      return 'Aucun compte trouvé avec cet email.';
    } else if (error.contains('wrong-password')) {
      return 'Mot de passe incorrect.';
    } else if (error.contains('email-already-in-use')) {
      return 'Un compte existe déjà avec cet email.';
    } else if (error.contains('weak-password')) {
      return 'Le mot de passe est trop faible.';
    } else if (error.contains('invalid-email')) {
      return 'L\'adresse email est invalide.';
    } else if (error.contains('too-many-requests')) {
      return 'Trop de tentatives. Veuillez réessayer plus tard.';
    } else if (error.contains('network-request-failed')) {
      return 'Erreur réseau. Vérifiez votre connexion.';
    }
    return 'Une erreur est survenue. Veuillez réessayer.';
  }
}
