# Eklavya Home Tuition App (Commercial MVP)

A production-ready Flutter application designed for Home Tuition Lead Management. The application coordinates student tuition requirements posted by Parents with qualified and verified Teachers, overseen by a secure Admin dashboard. 

## Key Commercial Concept

To protect user privacy and coordinate introductions professionally:
- **Parents** can post requirements but *never* see teacher contact details directly.
- **Teachers** can view assigned requirements (leads) and declare interest, but *never* see the parent's name, phone number, or address.
- **Admin (Communicator)** has full visibility, manages leads, updates status, and initiates external WhatsApp communication to introduce parents and teachers.

---

## Technical Stack
- **Framework**: Flutter (Material 3 UI)
- **State Management**: Provider
- **Routing**: GoRouter (Role-based guarding)
- **Database**: Cloud Firestore (Real-time Streams)
- **Authentication**: Firebase Auth (Phone OTP for Parents/Teachers, Email/Password for Admin)
- **Communication**: url_launcher (Prefilled WhatsApp integrations)

---

## Project Documentation

We have prepared comprehensive documentation in the `docs/` directory:
1. **[Folder Structure Documentation](docs/folder_structure.md)**: Details the Feature-First directory layout.
2. **[Firestore Schema Documentation](docs/firestore_schema.md)**: Outlines database collections, secure structures, and field-level rules.
3. **[API & Data Flow Documentation](docs/api_flow.md)**: Traces state management pipelines, authentication checks, and lead lifecycle mutations.

---

## Release Log

See **[CHANGELOG.md](CHANGELOG.md)** for a chronological breakdown of version changes and implemented sub-phases.
# eklavya_home_tuition
