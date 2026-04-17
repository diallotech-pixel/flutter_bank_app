import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../auth/login_view.dart';
import '../client/client_dashboard_view.dart';
import '../admin/admin_dashboard_view.dart';

/// Wrapper d'authentification.
///
/// Observe l'état d'authentification et redirige vers :
/// - LoginView si non connecté
/// - AdminDashboardView si admin
/// - ClientDashboardView si client
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (context, authVm, _) {
        // Non authentifié → écran de connexion
        if (!authVm.isAuthenticated) {
          return const LoginView();
        }

        // Admin → tableau de bord admin
        if (authVm.isAdmin) {
          return const AdminDashboardView();
        }

        // Client → espace client
        return const ClientDashboardView();
      },
    );
  }
}
