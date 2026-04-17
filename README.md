# BankApp — Application de Gestion Bancaire Flutter

Application mobile de gestion bancaire développée avec **Flutter** et **Firebase**, intégrant les design patterns **Singleton**, **Observateur**, **Stratégie** et **MVVM**.

## Fonctionnalités

- **Authentification** : Inscription, connexion, réinitialisation de mot de passe (Firebase Auth)
- **Espace Client** : Solde temps réel, transferts avec frais variables, historique, notifications push
- **Administration** : Gestion CRUD des comptes, supervision des transactions, graphiques et statistiques
- **Sécurité** : Règles Firestore granulaires, validation côté client et serveur

## Architecture

```
MVVM + Provider (ChangeNotifier)
├── Models        → Données et logique métier pure
├── ViewModels    → État, logique de présentation (pas de dart:ui)
├── Views         → Widgets UI uniquement
└── Services      → Accès Firebase (Auth, Firestore, FCM)
```

## Design Patterns

| Pattern | Implémentation | Fichier |
|---------|---------------|---------|
| Singleton | Instance unique AuthService | `services/auth_service.dart` |
| Stratégie | Frais de transfert (Standard 2%, Premium 1%, Business 0.5%) | `patterns/transfer_fee_strategy.dart` |
| Observateur | Notifications crédit via FCM | `services/notification_service.dart` |
| MVVM | Architecture globale avec Provider | `viewmodels/*.dart` |

## Installation

```bash
flutter pub get
flutterfire configure
flutter run
```

Voir [DOCUMENTATION.md](DOCUMENTATION.md) pour le guide complet.

## Technologies

Flutter 3.x • Firebase (Auth, Firestore, FCM) • Provider • fl_chart • Google Fonts
