# Folder Structure Documentation

Eklavya Home Tuition is built using a **Feature-First Clean Architecture** directory structure to decouple presentation layers from core data access layers.

---

## Workspace Layout

```
lib/
├── core/                       # Shared utilities, styling, and global widgets
│   ├── constants/
│   │   └── app_colors.dart     # Material 3 slate blue/neutral color tokens
│   ├── theme/
│   │   └── app_theme.dart      # Google Fonts (Outfit & Inter) configuration
│   ├── utils/
│   │   └── validators.dart     # RegEx form validators (email, phone, text)
│   └── widgets/
│       ├── contact_button.dart # Reusable WhatsApp contact button
│       ├── custom_button.dart  # Custom filled/outlined M3 button
│       ├── custom_text_field.dart # Custom reactive text inputs
│       └── loading_overlay.dart # Translucent progress indicator barrier
│
├── features/                   # Screen layouts, dialogs, and feature-specific views
│   ├── admin/                  # Administrative tools
│   │   ├── admin_dashboard.dart # Main Admin dashboard shell
│   │   ├── assign_teacher_screen.dart # Stub (completed in Phase 5C)
│   │   ├── lead_list_screen.dart # Stub (completed in Phase 5C)
│   │   └── widgets/
│   │       ├── parent_management_view.dart # Search, filter, timeline parents view
│   │       └── teacher_management_view.dart # Search, filter, verify teachers view
│   ├── auth/                   # Identity and onboarding
│   │   ├── login_screen.dart   # SMS login for parents/teachers, email for Admin
│   │   ├── otp_verification_screen.dart # 6-digit verification code form
│   │   ├── role_selection_screen.dart # Entry point screen (Parent/Teacher/Admin)
│   │   ├── splash_screen.dart  # Auto-login check and transition layout
│   │   └── welcome_screen.dart # Features walkthrough PageView
│   ├── dashboard/              # Shared fallback screens
│   │   └── settings_screen.dart
│   ├── leads/                  # Detailed requirement details
│   │   └── lead_detail_screen.dart # Stub (completed in Phase 5C)
│   ├── parent/                 # Parents workspace
│   │   ├── create_lead_screen.dart # Multi-step requirement posting form
│   │   ├── parent_dashboard.dart # Parent tabbed layout (Home/My Requests)
│   │   └── parent_profile_screen.dart # Profile photos and details editor
│   └── teacher/                # Tutors workspace
│       ├── teacher_dashboard.dart # Teacher metrics and assigned leads lists
│       └── teacher_profile_screen.dart # Qualification, experience, areas editor
│
├── models/                     # Data contracts and Firestore serializers
│   ├── assignment_model.dart   # Lead-Teacher links and interest status
│   ├── lead_history_model.dart # Audit event logs
│   ├── lead_model.dart         # Public requirement metadata
│   ├── lead_secure_model.dart  # Secure student/parent contact info
│   ├── parent_model.dart       # Parent details
│   ├── teacher_model.dart      # Tutor details and verification status
│   └── user_model.dart         # Authentication details and role matching
│
├── providers/                  # State management providers
│   ├── auth_provider.dart      # Identity lifecycle and OTP logins
│   ├── lead_provider.dart      # Leads creation, assignment, and timeline history
│   └── profile_provider.dart   # Profile loads, edits, and Indore master area lists
│
├── repositories/               # Data access repositories wrapping Firebase
│   ├── auth_repository.dart
│   ├── lead_repository.dart
│   ├── parent_repository.dart
│   └── teacher_repository.dart
│
├── routes/                     # Router navigation guards
│   └── app_router.dart         # GoRouter setup protecting tabs from unauthorized roles
│
└── main.dart                   # Root widget mounting and MultiProvider tree
```
