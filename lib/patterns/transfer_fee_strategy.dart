/// Pattern Stratégie pour le calcul des frais de transfert.
///
/// Permet de définir différentes stratégies de calcul de frais
/// selon le type de compte (standard, premium, business).
/// Chaque stratégie encapsule un algorithme de calcul spécifique.

// ──────────────────────────────────────────────
// Interface Stratégie (classe abstraite)
// ──────────────────────────────────────────────

/// Contrat que chaque stratégie de frais doit implémenter.
abstract class TransferFeeStrategy {
  /// Nom de la stratégie pour affichage.
  String get strategyName;

  /// Calcule les frais pour un montant donné.
  /// Retourne le montant des frais en valeur absolue.
  double calculateFee(double amount);

  /// Retourne le pourcentage de frais appliqué.
  double get feePercentage;
}

// ──────────────────────────────────────────────
// Stratégies concrètes
// ──────────────────────────────────────────────

/// Stratégie pour les comptes Standard : 2% de frais.
class StandardFeeStrategy implements TransferFeeStrategy {
  @override
  String get strategyName => 'Standard';

  @override
  double get feePercentage => 2.0;

  @override
  double calculateFee(double amount) {
    return amount * 0.02; // 2%
  }
}

/// Stratégie pour les comptes Premium : 1% de frais.
class PremiumFeeStrategy implements TransferFeeStrategy {
  @override
  String get strategyName => 'Premium';

  @override
  double get feePercentage => 1.0;

  @override
  double calculateFee(double amount) {
    return amount * 0.01; // 1%
  }
}

/// Stratégie pour les comptes Business : 0.5% de frais.
class BusinessFeeStrategy implements TransferFeeStrategy {
  @override
  String get strategyName => 'Business';

  @override
  double get feePercentage => 0.5;

  @override
  double calculateFee(double amount) {
    return amount * 0.005; // 0.5%
  }
}

// ──────────────────────────────────────────────
// Contexte de la Stratégie
// ──────────────────────────────────────────────

/// Contexte qui utilise une stratégie de frais.
///
/// Permet de changer dynamiquement la stratégie de calcul
/// selon le type de compte de l'utilisateur.
class TransferFeeContext {
  TransferFeeStrategy _strategy;

  TransferFeeContext(this._strategy);

  /// Change la stratégie de calcul des frais.
  void setStrategy(TransferFeeStrategy strategy) {
    _strategy = strategy;
  }

  /// Stratégie actuellement utilisée.
  TransferFeeStrategy get currentStrategy => _strategy;

  /// Calcule les frais selon la stratégie active.
  double calculateFee(double amount) {
    return _strategy.calculateFee(amount);
  }

  /// Retourne le pourcentage de frais de la stratégie active.
  double get feePercentage => _strategy.feePercentage;

  /// Factory pour obtenir la stratégie adaptée au type de compte.
  static TransferFeeStrategy getStrategyForAccountType(String accountType) {
    switch (accountType.toLowerCase()) {
      case 'premium':
        return PremiumFeeStrategy();
      case 'business':
        return BusinessFeeStrategy();
      case 'standard':
      default:
        return StandardFeeStrategy();
    }
  }
}
