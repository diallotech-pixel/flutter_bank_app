/// Modèle représentant un compte bancaire client.
///
/// Contient les données et la logique métier pure liées
/// à un compte utilisateur dans l'application bancaire.
class AccountModel {
  final String uid;
  final String email;
  final String fullName;
  final String accountNumber;
  final double balance;
  final String accountType; // 'standard', 'premium', 'business'
  final String role; // 'client', 'admin'
  final bool isActive;
  final DateTime createdAt;

  AccountModel({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.accountNumber,
    required this.balance,
    this.accountType = 'standard',
    this.role = 'client',
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Vérifie si le solde est suffisant pour un transfert donné.
  bool hasSufficientBalance(double amount) {
    return balance >= amount && amount > 0;
  }

  /// Vérifie si le compte est un compte administrateur.
  bool get isAdmin => role == 'admin';

  /// Crée une copie du modèle avec des champs modifiés.
  AccountModel copyWith({
    String? uid,
    String? email,
    String? fullName,
    String? accountNumber,
    double? balance,
    String? accountType,
    String? role,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return AccountModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      accountNumber: accountNumber ?? this.accountNumber,
      balance: balance ?? this.balance,
      accountType: accountType ?? this.accountType,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Sérialise le modèle vers un Map pour Firestore.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'accountNumber': accountNumber,
      'balance': balance,
      'accountType': accountType,
      'role': role,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Désérialise un Map Firestore vers un AccountModel.
  factory AccountModel.fromMap(Map<String, dynamic> map) {
    return AccountModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      fullName: map['fullName'] ?? '',
      accountNumber: map['accountNumber'] ?? '',
      balance: (map['balance'] ?? 0).toDouble(),
      accountType: map['accountType'] ?? 'standard',
      role: map['role'] ?? 'client',
      isActive: map['isActive'] ?? true,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }

  @override
  String toString() =>
      'AccountModel(uid: $uid, fullName: $fullName, balance: $balance)';
}
