import 'package:go_router/go_router.dart';

import '../features/auth/splash_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/auth/role_selection_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/otp_verification_screen.dart';
import '../features/parent/parent_dashboard.dart';
import '../features/parent/create_lead_screen.dart';
import '../features/parent/parent_profile_screen.dart';
import '../features/teacher/teacher_dashboard.dart';
import '../features/teacher/teacher_profile_screen.dart';
import '../features/admin/admin_dashboard.dart';
import '../features/admin/assign_teacher_screen.dart';
import '../features/admin/lead_list_screen.dart';
import '../features/leads/lead_detail_screen.dart';
import '../features/dashboard/settings_screen.dart';
import '../providers/auth_provider.dart';

class AppRouter {
  static GoRouter getRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: authProvider,
      redirect: (context, state) {
        final isAuthenticated = authProvider.isAuthenticated;
        final isLoading = authProvider.isLoading;
        
        final isGoingToSplash = state.matchedLocation == '/';
        final isGoingToWelcome = state.matchedLocation == '/welcome';
        final isGoingToRoleSelection = state.matchedLocation == '/role-selection';
        final isGoingToLogin = state.matchedLocation.startsWith('/login');
        final isGoingToOtp = state.matchedLocation == '/otp';

        // While checking auth status, stay on splash screen
        if (isLoading) {
          return isGoingToSplash ? null : '/';
        }

        if (!isAuthenticated) {
          // If on splash screen and loading is complete, redirect to welcome
          if (isGoingToSplash) {
            return '/welcome';
          }
          // Allow access to onboarding and auth pages
          if (isGoingToWelcome || isGoingToRoleSelection || isGoingToLogin || isGoingToOtp) {
            return null;
          }
          return '/welcome';
        }

        // User is authenticated
        final role = authProvider.userModel?.role;

        // If authenticated but on onboarding/login screens, redirect to their home dashboard
        if (isGoingToSplash || isGoingToWelcome || isGoingToRoleSelection || isGoingToLogin || isGoingToOtp) {
          return _homeForRole(role);
        }

        // Role-based route protection
        final path = state.matchedLocation;
        if (path.startsWith('/parent') && role != 'parent') {
          return _homeForRole(role);
        }
        if (path.startsWith('/teacher') && role != 'teacher') {
          return _homeForRole(role);
        }
        if (path.startsWith('/admin') && role != 'admin') {
          return _homeForRole(role);
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/welcome',
          builder: (context, state) => const WelcomeScreen(),
        ),
        GoRoute(
          path: '/role-selection',
          builder: (context, state) => const RoleSelectionScreen(),
        ),
        GoRoute(
          path: '/login/:role',
          builder: (context, state) {
            final role = state.pathParameters['role'] ?? 'parent';
            return LoginScreen(role: role);
          },
        ),
        GoRoute(
          path: '/otp',
          builder: (context, state) {
            // Retrieve arguments passed via state.extra as a Map
            final extra = state.extra as Map<String, dynamic>? ?? {};
            final phoneNumber = extra['phoneNumber'] as String? ?? '';
            final role = extra['role'] as String? ?? 'parent';
            final name = extra['name'] as String? ?? '';
            return OtpVerificationScreen(
              phoneNumber: phoneNumber,
              role: role,
              name: name,
            );
          },
        ),
        // Parent routes
        GoRoute(
          path: '/parent',
          builder: (context, state) => const ParentDashboard(),
          routes: [
            GoRoute(
              path: 'create-lead',
              builder: (context, state) => const CreateLeadScreen(),
            ),
            GoRoute(
              path: 'profile',
              builder: (context, state) => const ParentProfileScreen(),
            ),
          ],
        ),
        // Teacher routes
        GoRoute(
          path: '/teacher',
          builder: (context, state) => const TeacherDashboard(),
          routes: [
            GoRoute(
              path: 'profile',
              builder: (context, state) => const TeacherProfileScreen(),
            ),
          ],
        ),
        // Admin routes
        GoRoute(
          path: '/admin',
          builder: (context, state) => const AdminDashboard(),
          routes: [
            GoRoute(
              path: 'leads',
              builder: (context, state) => const LeadListScreen(),
            ),
            GoRoute(
              path: 'assign-teacher/:leadId',
              builder: (context, state) {
                final leadId = state.pathParameters['leadId'] ?? '';
                return AssignTeacherScreen(leadId: leadId);
              },
            ),
          ],
        ),
        // Shared details routes
        GoRoute(
          path: '/lead-details/:leadId',
          builder: (context, state) {
            final leadId = state.pathParameters['leadId'] ?? '';
            return LeadDetailScreen(leadId: leadId);
          },
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    );
  }

  static String _homeForRole(String? role) {
    if (role == 'parent') return '/parent';
    if (role == 'teacher') return '/teacher';
    if (role == 'admin') return '/admin';
    return '/welcome';
  }
}
