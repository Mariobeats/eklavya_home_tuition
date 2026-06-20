# API & Data Flow Documentation

This document traces the sequence of operations, data mutations, and repository calls for the core user journeys in the Eklavya Home Tuition App.

---

## 1. Authentication Flow

### A. Parent & Teacher Login (SMS OTP)
1. **Onboarding**: User selects Role (Parent or Teacher) and enters their Name & Mobile Number.
2. **OTP Dispatch**: `AuthProvider.sendOtp(phoneNumber)` calls `AuthRepository.verifyPhoneNumber`.
   - Firebase Auth sends verification SMS.
   - `onCodeSent` triggers, saving the `verificationId` and redirecting user to the OTP verification screen.
3. **Verification**: User enters the 6-digit SMS code. `AuthProvider.verifyOtp(smsCode, role)` is triggered.
   - Calls `PhoneAuthProvider.credential` and signs in.
   - **Firestore Profile Sync**: Checks `/users/{uid}`. If missing, calls `AuthRepository.createUserProfile` saving `{ uid, role, displayName }`.
   - Redirect guard in `GoRouter` reads `AuthProvider.userModel` and redirects user to `/parent` or `/teacher`.

### B. Admin Login (Email/Password)
1. **Credentials**: Admin enters email/password.
2. **Login Request**: `AuthProvider.loginAdmin(email, password)` calls `AuthRepository.signInWithEmailAndPassword`.
   - Checks user profile in `/users/{uid}`.
   - Verify `role == 'admin'`. If role matches, `GoRouter` redirects to `/admin`. If it doesn't match, calls `signOut()` and displays access denied error.

---

## 2. Tuition Requirement Creation Flow

1. **Input**: Parent fills out the multi-step form inside `CreateLeadScreen`.
2. **Post Request**: `LeadProvider.createLead(leadModel, secureModel)` triggers.
3. **Transaction Batch**: `LeadRepository.createLead()` commits a batch write:
   - **Public doc**: Writes to `/leads/{leadId}` (class, subjects, budget, area, timing, status: 'newLead').
   - **Secure doc**: Writes to `/leads_secure/{leadId}` (studentName, address, additionalNotes).
   - **Timeline**: Writes initial audit document to `/lead_history` (`action: 'Lead Created', performedBy: 'Parent'`).
4. **Real-time Refresh**: Parents' dashboard retrieves updated list via `getParentLeadsStream` automatically.

---

## 3. Teacher Verification Flow (Phase 5B)

1. **Trigger**: Admin opens a teacher's details inside the searchable teacher management tab.
2. **Selection**: Admin selects a verification option (Verified or Rejected) from the dropdown.
3. **Repository Action**: `ProfileProvider.updateTeacherVerification(uid, status, adminId)` calls `TeacherRepository.updateVerificationStatus`:
   - Updates `verificationStatus` to 'Verified' or 'Rejected'.
   - Sets `isVerified` to `true` (if 'Verified') or `false`.
   - Sets `verifiedAt` using `FieldValue.serverTimestamp()`.
   - Sets `verifiedBy` to the active Admin's UID.
4. **Audit Logging**: Logs history record `Teacher "[Name]" verification updated to [status]` to `lead_history` under the `'global'` lead channel.

---

## 4. Lead Status & Assignment Update Flow

### A. Admin Assigns Teachers (Phase 5C)
1. **Pre-Calculation**: Admin selects a lead. `TeacherMatchingService.findMatchingTeachers` computes matching scores based on area (+1000), subjects (+100/ea), class (+50), experience (+1/yr), active leads penalty (-5/ea), and verification status (+100).
2. **Pre-Validation**: The UI checks that selected teachers + already assigned teachers <= 10. Duplicate assignments are also blocked.
3. **Write Batch**: `LeadProvider.assignTeachersToLead(leadId, List<teacherIds>)` updates:
   - **Lead doc**: Appends UIDs to `assignedTeacherIds` and sets status to `'assigned'`.
   - **Assignment docs**: Sets `/assignments/{leadId_teacherId}` status to `'assigned'`.
   - **Notifications**: Transactionally creates notification documents in `/notifications` for each assigned teacher.
   - **Lead History**: Logs `Teacher Assigned` activity.
4. **Admin Audit Logging**: Logs administrative activity to `/admin_activity_logs`.

### B. Teacher Responds (Phase 4 & 5B)
1. **Review**: Assigned teacher opens Assigned Leads tab (reads `getTeacherLeadsStream`).
2. **Decision**: Teacher clicks "Interested" or "Not Interested".
3. **Update**: `LeadProvider.updateAssignmentStatus(leadId, teacherId, status)`:
   - Updates status in `/assignments/{leadId_teacherId}`.
   - If 'interested', updates lead status in `/leads/{leadId}` to `'interested'`.
   - Lead History: Logs `Teacher Interested` or `Teacher Rejected` activity.

---

## 5. Lead Archiving Flow (Phase 5C)

1. **Trigger**: Admin selects "Archive" on a lead card or details screen.
2. **Mutate**: `LeadProvider.archiveLead(leadId)` updates:
   - **Lead doc**: Sets `isArchived` to `true` in `/leads/{leadId}`.
   - **Lead History**: Logs `Lead Archived` action.
3. **Audit Log**: Calls `logAdminActivity` to write to `/admin_activity_logs`.
4. **UI Update**: Real-time streams (like `allLeadsStream`) filter out archived leads on the client side, removing it from listing views without destroying the document.

---

## 6. Collaborative Lead Notes CRUD Flow (Phase 5C)

1. **Create**: Admin opens a lead details screen and writes a note. `LeadProvider.addLeadNote(note)` writes a document to `/lead_notes/{noteId}` containing the note text, lead ID, admin UID, admin Name, and timestamp.
2. **Read**: The UI uses `getLeadNotesStream(leadId)` to render notes in reverse chronological order.
3. **Update**: Admin edits their own note. `LeadProvider.updateLeadNote(noteId, newText)` updates the note contents and sets `editedAt` to the current server timestamp.
4. **Delete**: Admin deletes their own note. `LeadProvider.deleteLeadNote(noteId)` deletes the note document from Firestore.
