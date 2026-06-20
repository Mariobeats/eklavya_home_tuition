# Changelog

All notable changes to the Eklavya Home Tuition project will be documented in this file.

## [1.3.0] - 2026-06-17
### Added (Phase 5C - Lead Management & Smart Teacher Assignment)
- **Leads Management Screen**: Live Firestore stream listing of requirements with debounced search, pull-to-refresh, status dropdown filters, and sorting by budget and date.
- **Lead Details Screen**: Deep view showing requirement specifications, secure parent info (Admin only), dynamic vertical activity timeline, collaborative inline admin notes CRUD, and assigned teachers list.
- **Smart Teacher Matching Service**: Computes scores using geographical proximity (+1000), subject compatibility (+100/ea), class match (+50), experience (+1/yr), active leads penalty (-5/ea), and verification status (+100).
- **Teacher Assignment Screen**: Lists matched teachers sorted by score, displaying explanation breakdowns, checking duplicate/limit constraints (<= 10 teachers), and committing assignments in a transaction batch.
- **Transactional Notification Dispatch**: Automates notification document creation in `/notifications` for assigned teachers inside the write batch.
- **Admin Activity Logging**: Writes audit logs of all administrative actions (archiving, status updates, teacher assignments) into `/admin_activity_logs`.
- **Lead Archiving**: Implemented `isArchived` flag to hide leads on client-side streams instead of physical deletion.

## [1.2.0] - 2026-06-17
### Added (Phase 5B - Parent & Teacher Management)
- **Parent Management Module**: Live streaming listing, searchable by name/phone, filterable by Area and Class, and sorted by Latest/Oldest registration.
- **Parent Details Dialog**: Displays parent contact details, request history stats, a WhatsApp button, and a live **Parent Activity Timeline** fetching nested lead history.
- **Teacher Management Module**: Live searchable listing, filterable by Subject, Area, and Verification Status, and sorted by Name/Experience/Fees.
- **Teacher Details Dialog**: Displays teacher qualification, subjects, classes, bio, and a dropdown verification interface.
- **Tutor Verification System**: Dropdown verification (Pending, Verified, Rejected) storing `verificationStatus`, `verifiedAt`, and `verifiedBy` in `teacher_profiles`.
- **Lead Activity History (`lead_history`)**: Firestore database collection storing timestamps and actions. All core repository mutations (lead creation, status updates, teacher assignments) automatically log history events.
- **Teacher Activity Timeline**: Displays summaries of Assigned, Interested, and Rejected leads for each tutor, along with verification details.
- **WhatsApp Reusable Widget (`ContactButton`)**: Unified widget handling wa.me launching, country code cleaning, and message encoding.

## [1.1.0] - 2026-06-17
### Added (Phase 5A - Admin Dashboard & Area Master)
- **Admin Dashboard UI**: Live Stream-based statistics (Total Parents, Total Teachers, Total Leads, Today's Leads, Active Leads, Converted Leads).
- **Quick Actions Grid**: Navigation shortcut triggers to Leads, Teachers, Parents, and Areas views.
- **Admin Profile Screen**: Clean configuration display containing app info, integrated settings, and Logout button.
- **Master Area Management Dialog**: Add and delete master Indore areas in Firestore dynamically.
- **Bug Fixes**: Resolved ambiguous `AuthProvider` imports and corrected invalid `CircularProgressIndicator` child configurations.

## [1.0.0] - 2026-06-16
### Added (Phases 1, 2, & 3 - Foundation & Onboarding)
- **Feature-First Architecture**: Defined repositories, providers, and models layers.
- **Firebase Core Configuration**: Initialized authentication, Firestore, and storage.
- **Role-Based Routing**: Configured GoRouter redirect guards.
- **Material 3 Auth UI**: Added Splash, Welcome Onboarding PageView, Role Selection Cards, Dynamic Logins, and SMS OTP fields with resend timers.
