import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// Repositories
import 'repositories/auth_repository.dart';
import 'repositories/parent_repository.dart';
import 'repositories/teacher_repository.dart';
import 'repositories/lead_repository.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/lead_provider.dart';

// Routing
import 'routes/app_router.dart';
import 'core/theme/app_theme.dart';

void main() async {
  debugPrint("STARTUP STEP 1: ensureInitialized starting...");
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint("STARTUP STEP 1: ensureInitialized completed.");
  
  debugPrint("STARTUP STEP 2: Firebase.initializeApp starting...");
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint("STARTUP STEP 2: Firebase.initializeApp succeeded.");
  } catch (e, stackTrace) {
    debugPrint("STARTUP STEP 2 ERROR: Firebase.initializeApp failed: $e");
    debugPrint(stackTrace.toString());
  }
  
  // Concrete repository instances
  debugPrint("STARTUP STEP 3: Initializing repositories...");
  final authRepository = AuthRepositoryImpl();
  final parentRepository = ParentRepositoryImpl();
  final teacherRepository = TeacherRepositoryImpl();
  final leadRepository = LeadRepositoryImpl();
  debugPrint("STARTUP STEP 3: Repositories initialized.");

  debugPrint("STARTUP STEP 4: Running application via MultiProvider...");

  runApp(
    MultiProvider(
      providers: [
        // Repository Bindings
        Provider<AuthRepository>.value(value: authRepository),
        Provider<ParentRepository>.value(value: parentRepository),
        Provider<TeacherRepository>.value(value: teacherRepository),
        Provider<LeadRepository>.value(value: leadRepository),
        
        // ChangeNotifier Providers
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(authRepository),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (context) => ProfileProvider(
            parentRepository: parentRepository,
            teacherRepository: teacherRepository,
          ),
        ),
        ChangeNotifierProvider<LeadProvider>(
          create: (context) => LeadProvider(leadRepository: leadRepository),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final router = AppRouter.getRouter(authProvider);

    return MaterialApp.router(
      title: 'Eklavya Home Tuition',
      theme: AppTheme.lightTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
