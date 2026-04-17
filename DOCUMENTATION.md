# BankApp — Documentation Technique

## 1. Vue d'ensemble

**BankApp** est une application mobile de gestion bancaire développée avec Flutter et Firebase. Elle permet aux clients de consulter leur solde, de transférer de l'argent et de recevoir des notifications en temps réel. Un tableau de bord administrateur offre la supervision complète des comptes et transactions.

---

## 2. Architecture MVVM

L'application suit strictement le pattern **Model-View-ViewModel (MVVM)** :

### 2.1 Structure des dossiers

```
lib/
├── main.dart                          # Point d'entrée
├── models/                            # Couche Model
│   ├── account_model.dart             # Données du compte bancaire
│   ├── transaction_model.dart         # Données de transaction
│   └── notification_model.dart        # Données de notification
├── viewmodels/                        # Couche ViewModel
│   ├── auth_viewmodel.dart            # Logique d'authentification
│   ├── client_viewmodel.dart          # Logique espace client
│   └── admin_viewmodel.dart           # Logique admin
├── views/                             # Couche View
│   ├── auth/
│   │   ├── login_view.dart            # Écran de connexion
│   │   └── signup_view.dart           # Écran d'inscription
│   ├── client/
│   │   ├── client_dashboard_view.dart # Dashboard client
│   │   ├── transfer_view.dart         # Transfert d'argent
│   │   ├── transactions_view.dart     # Historique transactions
│   │   └── notifications_view.dart    # Notifications
│   ├── admin/
│   │   ├── admin_dashboard_view.dart  # Dashboard admin
│   │   ├── admin_accounts_view.dart   # Gestion des comptes
│   │   ├── admin_transactions_view.dart # Supervision transactions
│   │   └── admin_stats_view.dart      # Graphiques et statistiques
│   └── widgets/
│       └── auth_wrapper.dart          # Routage par rôle
├── services/                          # Couche Service (accès données)
│   ├── auth_service.dart              # Firebase Auth (Singleton)
│   ├── account_service.dart           # CRUD comptes Firestore
│   ├── transaction_service.dart       # Logique de transfert
│   └── notification_service.dart      # FCM et notifications
├── patterns/                          # Design Patterns
│   └── transfer_fee_strategy.dart     # Pattern Stratégie
└── utils/
    └── app_constants.dart             # Thème et constantes
```

### 2.2 Séparation des responsabilités

| Couche | Responsabilité | Dépendances |
|--------|---------------|-------------|
| **Model** | Données et logique métier pure (sérialisation, validation) | Aucune |
| **ViewModel** | État, logique de présentation, communication avec services | Models, Services (PAS de dart:ui) |
| **View** | Widgets UI, observation du ViewModel, interactions utilisateur | ViewModel via Provider |
| **Service** | Accès Firebase (Auth, Firestore, FCM) | Models, Firebase SDK |

---

## 3. Design Patterns implémentés

### 3.1 Pattern Singleton — `AuthService`

**Fichier :** `lib/services/auth_service.dart`

Garantit une instance unique du service d'authentification durant toute la session.

```dart
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();
  static AuthService get instance => _instance;
}
```

**Utilisation :** Accès centralisé à l'utilisateur authentifié depuis n'importe quel ViewModel ou Service via `AuthService.instance`.

### 3.2 Pattern Stratégie — Calcul des frais de transfert

**Fichier :** `lib/patterns/transfer_fee_strategy.dart`

Permet de varier l'algorithme de calcul des frais selon le type de compte.

- **Interface :** `TransferFeeStrategy` (méthode `calculateFee(double amount)`)
- **Stratégies concrètes :**
  - `StandardFeeStrategy` → 2% de frais
  - `PremiumFeeStrategy` → 1% de frais
  - `BusinessFeeStrategy` → 0.5% de frais
- **Contexte :** `TransferFeeContext` sélectionne la stratégie via `getStrategyForAccountType(String)`

### 3.3 Pattern Observateur — Notifications temps réel

**Fichier :** `lib/services/notification_service.dart`

Notifie automatiquement les clients lors des crédits sur leur compte.

- **Interface Observateur :** `TransactionObserver` (callbacks `onCreditReceived`, `onDebitProcessed`)
- **Sujet Observable :** `NotificationService` maintient une liste d'observateurs
- **Intégration FCM :** Firebase Cloud Messaging pour les notifications push

Le `ClientViewModel` s'enregistre comme observateur à l'initialisation.

### 3.4 Pattern MVVM — Architecture globale

Chaque écran dispose d'un ViewModel dédié étendant `ChangeNotifier`, observé par les Views via `Consumer<T>` de Provider.

---

## 4. Base de données Firestore

### 4.1 Collections

#### `accounts`
| Champ | Type | Description |
|-------|------|-------------|
| uid | string | ID Firebase Auth |
| email | string | Adresse email |
| fullName | string | Nom complet |
| accountNumber | string | N° de compte (BK-XXXXXXXXXX) |
| balance | number | Solde en FCFA |
| accountType | string | standard / premium / business |
| role | string | client / admin |
| isActive | boolean | Compte actif ou suspendu |
| createdAt | string | Date ISO 8601 |

#### `transactions`
| Champ | Type | Description |
|-------|------|-------------|
| id | string | ID unique |
| senderUid | string | UID expéditeur |
| senderName | string | Nom expéditeur |
| senderAccountNumber | string | N° compte expéditeur |
| receiverUid | string | UID destinataire |
| receiverName | string | Nom destinataire |
| receiverAccountNumber | string | N° compte destinataire |
| amount | number | Montant transféré |
| fee | number | Frais appliqués |
| type | string | transfer / credit / debit |
| status | string | completed / pending / failed |
| timestamp | string | Date ISO 8601 |
| description | string? | Description optionnelle |

#### `notifications`
| Champ | Type | Description |
|-------|------|-------------|
| id | string | ID unique |
| userId | string | UID destinataire |
| title | string | Titre de la notification |
| body | string | Corps du message |
| type | string | credit / debit / system / alert |
| isRead | boolean | Lue ou non |
| createdAt | string | Date ISO 8601 |
| data | map? | Données additionnelles |

### 4.2 Règles de sécurité

Définies dans `firestore.rules` :
- Les clients ne peuvent lire que leur propre compte et leurs transactions
- Les administrateurs ont accès en lecture à tous les comptes
- Seuls les admins peuvent suspendre/supprimer des comptes
- Les transactions sont immuables (pas de modification ni suppression)

---

## 5. Fonctionnalités

### 5.1 Authentification
- Inscription avec choix du type de compte
- Connexion avec validation des champs
- Réinitialisation du mot de passe
- Routage automatique selon le rôle (client/admin)

### 5.2 Espace Client
- Consultation du solde en temps réel
- Transfert d'argent avec aperçu des frais
- Historique détaillé des transactions
- Notifications push (crédits reçus)

### 5.3 Tableau de bord Admin
- KPIs : nombre de clients, solde total, volume de transactions, frais perçus
- Gestion des comptes : création, suspension, réactivation, suppression
- Recherche et filtrage des comptes
- Graphiques : volume quotidien, répartition des comptes, types de comptes

---

## 6. Technologies

| Composant | Technologie |
|-----------|-------------|
| Framework mobile | Flutter 3.x |
| Backend | Firebase |
| Base de données | Cloud Firestore |
| Authentification | Firebase Auth |
| Notifications push | Firebase Cloud Messaging |
| Gestion d'état | Provider + ChangeNotifier |
| Graphiques | fl_chart |
| Typographie | google_fonts (Poppins) |

---

## 7. Guide d'installation

### 7.1 Prérequis
- Flutter SDK >= 3.1.0
- Dart SDK >= 3.1.0
- Un projet Firebase configuré
- Android Studio / VS Code

### 7.2 Étapes

1. **Cloner le projet**
```bash
git clone <url-du-repo>
cd bank_app
```

2. **Configurer Firebase**
   - Créer un projet sur [Firebase Console](https://console.firebase.google.com)
   - Activer Authentication (Email/Password)
   - Créer une base Firestore
   - Activer Cloud Messaging
   - Télécharger `google-services.json` (Android) → `android/app/`
   - Télécharger `GoogleService-Info.plist` (iOS) → `ios/Runner/`

3. **Installer FlutterFire CLI**
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

4. **Installer les dépendances**
```bash
flutter pub get
```

5. **Déployer les règles Firestore**
```bash
firebase deploy --only firestore:rules
firebase deploy --only firestore:indexes
```

6. **Créer un compte administrateur**
   - Créer un utilisateur via l'app ou Firebase Console
   - Dans Firestore, modifier le champ `role` du document à `admin`

7. **Lancer l'application**
```bash
flutter run
```

---

## 8. Manuel Utilisateur

### 8.1 Client

**Connexion :** Entrez votre email et mot de passe sur l'écran de connexion. Si vous n'avez pas de compte, cliquez « S'inscrire ».

**Inscription :** Remplissez le formulaire (nom, email, mot de passe) et choisissez votre type de compte (Standard, Premium, Business). Les frais de transfert varient selon le type.

**Dashboard :** L'écran d'accueil affiche votre solde en temps réel, vos informations de compte et les transactions récentes.

**Transfert :** Cliquez « Transférer », entrez le numéro de compte du destinataire (format BK-XXXXXXXXXX) et le montant. Les frais sont calculés automatiquement et affichés avant confirmation.

**Historique :** L'onglet « Transactions » liste toutes vos opérations. Cliquez sur une transaction pour voir les détails (montant, frais, statut).

**Notifications :** L'onglet « Notifications » vous informe des crédits reçus et des transferts effectués.

### 8.2 Administrateur

**Dashboard :** Vue d'ensemble avec KPIs (clients, solde total, volume de transactions, frais).

**Gestion des comptes :** Recherchez, filtrez (actifs/suspendus), suspendez, réactivez ou supprimez des comptes clients. Créez de nouveaux comptes avec le bouton « + ».

**Transactions :** Supervisez toutes les transactions avec détails complets.

**Statistiques :** Graphiques interactifs montrant le volume de transactions quotidien, la répartition des comptes et les types de comptes.
