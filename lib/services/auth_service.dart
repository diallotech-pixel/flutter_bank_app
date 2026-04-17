import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/account_model.dart';

/// Service d'authentification implémentant le pattern Singleton.
///
/// Garantit une instance unique tout au long de la session,
/// gérant l'état de l'utilisateur authentifié et son rôle.
class AuthService {
  // --- PATTERN SINGLETON ---
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  AuthService._internal();

  /// Accès à l'instance unique du service.
  static AuthService get instance => _instance;

  // --- Dépendances Firebase ---
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Utilisateur Firebase actuellement authentifié.
  User? get currentUser => _firebaseAuth.currentUser;

  /// Stream des changements d'état d'authentification.
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  /// Compte bancaire de l'utilisateur connecté (mis en cache).
  AccountModel? _currentAccount;
  AccountModel? get currentAccount => _currentAccount;

  // ──────────────────────────────────────────────
  // Inscription
  // ──────────────────────────────────────────────

  /// Crée un nouveau compte utilisateur avec Firebase Auth
  /// puis enregistre ses informations dans Firestore.
  Future<AccountModel> signUp({
    required String email,
    required String password,
    required String fullName,
    String accountType = 'standard',
  }) async {
    // 1. Créer l'utilisateur dans Firebase Auth
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = credential.user!.uid;

    // 2. Générer un numéro de compte unique
    final accountNumber = _generateAccountNumber();

    // 3. Créer le modèle de compte
    final account = AccountModel(
      uid: uid,
      email: email,
      fullName: fullName,
      accountNumber: accountNumber,
      balance: 0.0,
      accountType: accountType,
      role: 'client',
      isActive: true,
    );

    // 4. Sauvegarder dans Firestore
    await _firestore.collection('accounts').doc(uid).set(account.toMap());

    _currentAccount = account;
    return account;
  }

  // ──────────────────────────────────────────────
  // Connexion
  // ──────────────────────────────────────────────

  /// Connecte un utilisateur et charge ses données de compte.
  Future<AccountModel> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = credential.user!.uid;

    // Charger les données du compte depuis Firestore
    final doc = await _firestore.collection('accounts').doc(uid).get();

    if (!doc.exists) {
      throw Exception('Compte introuvable dans la base de données.');
    }

    _currentAccount = AccountModel.fromMap(doc.data()!);
    return _currentAccount!;
  }

  // ──────────────────────────────────────────────
  // Déconnexion
  // ──────────────────────────────────────────────

  /// Déconnecte l'utilisateur et nettoie le cache local.
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    _currentAccount = null;
  }

  // ──────────────────────────────────────────────
  // Récupération du compte
  // ──────────────────────────────────────────────

  /// Charge ou rafraîchit les données du compte courant.
  Future<AccountModel?> fetchCurrentAccount() async {
    final user = currentUser;
    if (user == null) return null;

    final doc = await _firestore.collection('accounts').doc(user.uid).get();
    if (!doc.exists) return null;

    _currentAccount = AccountModel.fromMap(doc.data()!);
    return _currentAccount;
  }

  /// Stream temps réel du compte courant.
  Stream<AccountModel?> accountStream() {
    final user = currentUser;
    if (user == null) return Stream.value(null);

    return _firestore
        .collection('accounts')
        .doc(user.uid)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      _currentAccount = AccountModel.fromMap(doc.data()!);
      return _currentAccount;
    });
  }

  // ──────────────────────────────────────────────
  // Utilitaires
  // ──────────────────────────────────────────────

  /// Génère un numéro de compte bancaire unique (format : BK-XXXXXXXXXX).
  String _generateAccountNumber() {
    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch.toString();
    return 'BK-${timestamp.substring(timestamp.length - 10)}';
  }

  /// Réinitialise le mot de passe via Firebase Auth.
  Future<void> resetPassword(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email);
  }
}
