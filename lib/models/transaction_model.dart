/// Modèle représentant une transaction bancaire.
///
/// Stocke les informations d'un transfert d'argent entre
/// deux comptes, incluant les frais appliqués.
class TransactionModel {
  final String id;
  final String senderUid;
  final String senderName;
  final String senderAccountNumber;
  final String receiverUid;
  final String receiverName;
  final String receiverAccountNumber;
  final double amount;
  final double fee;
  final String type; // 'transfer', 'credit', 'debit'
  final String status; // 'completed', 'pending', 'failed'
  final DateTime timestamp;
  final String? description;

  TransactionModel({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.senderAccountNumber,
    required this.receiverUid,
    required this.receiverName,
    required this.receiverAccountNumber,
    required this.amount,
    this.fee = 0.0,
    this.type = 'transfer',
    this.status = 'completed',
    DateTime? timestamp,
    this.description,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Montant total débité (montant + frais).
  double get totalDebited => amount + fee;

  /// Sérialise vers un Map pour Firestore.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderUid': senderUid,
      'senderName': senderName,
      'senderAccountNumber': senderAccountNumber,
      'receiverUid': receiverUid,
      'receiverName': receiverName,
      'receiverAccountNumber': receiverAccountNumber,
      'amount': amount,
      'fee': fee,
      'type': type,
      'status': status,
      'timestamp': timestamp.toIso8601String(),
      'description': description,
    };
  }

  /// Désérialise un Map Firestore vers un TransactionModel.
  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] ?? '',
      senderUid: map['senderUid'] ?? '',
      senderName: map['senderName'] ?? '',
      senderAccountNumber: map['senderAccountNumber'] ?? '',
      receiverUid: map['receiverUid'] ?? '',
      receiverName: map['receiverName'] ?? '',
      receiverAccountNumber: map['receiverAccountNumber'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      fee: (map['fee'] ?? 0).toDouble(),
      type: map['type'] ?? 'transfer',
      status: map['status'] ?? 'completed',
      timestamp: map['timestamp'] != null
          ? DateTime.parse(map['timestamp'])
          : DateTime.now(),
      description: map['description'],
    );
  }

  @override
  String toString() =>
      'TransactionModel(id: $id, amount: $amount, from: $senderName, to: $receiverName)';
}
