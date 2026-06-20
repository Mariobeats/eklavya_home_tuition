# Firestore Schema Documentation

This document defines the Cloud Firestore database collections, document schemas, and security access rules implemented for Eklavya Home Tuition.

---

## Collections Outline

### 1. Users (`/users/{uid}`)
Maintains basic registration metadata and user roles.
- `uid`: String (Primary Key)
- `role`: String ('parent' | 'teacher' | 'admin')
- `displayName`: String
- `photoUrl`: String
- `createdAt`: Timestamp

---

### 2. Parent Profiles (`/parent_profiles/{uid}`)
Stores parent personal data. Protected from read access by teachers.
- `uid`: String (Primary Key)
- `name`: String
- `phoneNumber`: String
- `address`: String
- `profileImageUrl`: String

---

### 3. Teacher Profiles (`/teacher_profiles/{uid}`)
Contains tutor profiles and verification status details.
- `uid`: String (Primary Key)
- `name`: String
- `phoneNumber`: String
- `qualification`: String
- `experience`: Number (Years)
- `fees`: Number (Monthly fee)
- `teachingMode`: String ('Online' | 'Offline' | 'Both')
- `subjects`: Array of Strings
- `classes`: Array of Strings
- `selectedAreas`: Array of Strings
- `profileImageUrl`: String
- `about`: String
- `isVerified`: Boolean (Legacy compatibility)
- `verificationStatus`: String ('Pending' | 'Verified' | 'Rejected')
- `verifiedAt`: Timestamp (Nullable)
- `verifiedBy`: String (Admin UID)

---

### 4. Public Leads (`/leads/{leadId}`)
Non-sensitive tuition requirements. Accessible by assigned teachers.
- `id`: String (Primary Key)
- `parentId`: String (UID of parent creator)
- `studentClass`: String
- `board`: String (e.g., CBSE, ICSE)
- `subjects`: Array of Strings
- `preferredTeacherGender`: String ('Male' | 'Female' | 'Any')
- `budget`: Number (Monthly budget)
- `preferredTiming`: String
- `area`: String
- `assignedTeacherIds`: Array of Strings (List of teacher UIDs)
- `status`: String ('newLead' | 'assigned' | 'interested' | 'contacted' | 'demoScheduled' | 'converted' | 'closed')
- `createdAt`: Timestamp
- `isArchived`: Boolean (Default false; hides lead from active listings)

---

### 5. Secure Leads (`/leads_secure/{leadId}`)
Stores parent/student private contact details. Access restricted to parent owner and Admins.
- `id`: String (Primary Key / matching Lead ID)
- `parentId`: String
- `studentName`: String
- `address`: String
- `additionalNotes`: String

---

### 6. Assignments (`/assignments/{leadId_teacherId}`)
Connects leads to specific teachers and tracks interest.
- `id`: String (Format: `${leadId}_${teacherId}`)
- `leadId`: String
- `teacherId`: String
- `assignedAt`: Timestamp
- `status`: String ('assigned' | 'interested' | 'notInterested')

---

### 7. Areas (`/areas/{areaId}`)
Master lookup list of Indore areas.
- `name`: String (Primary Key / Document ID)

---

### 8. Lead History (`/lead_history/{historyId}`)
Audit log tracking lead activities and transitions.
- `id`: String (Primary Key)
- `leadId`: String
- `action`: String (e.g., 'Lead Created', 'Teacher Assigned')
- `performedBy`: String ('Parent' | 'Admin' | 'Teacher')
- `timestamp`: Timestamp

---

### 9. Lead Notes (`/lead_notes/{noteId}`)
Collaborative text remarks on individual leads. Access restricted to Admins.
- `id`: String (Primary Key)
- `leadId`: String
- `adminId`: String
- `adminName`: String
- `note`: String
- `createdAt`: Timestamp
- `editedAt`: Timestamp (Nullable)

---

### 10. Notifications (`/notifications/{notifId}`)
Dispatched to teachers upon new lead assignments.
- `id`: String (Primary Key)
- `userId`: String (UID of the target teacher)
- `title`: String
- `body`: String
- `createdAt`: Timestamp
- `isRead`: Boolean (Default false)

---

### 11. Admin Activity Logs (`/admin_activity_logs/{logId}`)
Security audit trail recording administrative operations.
- `id`: String (Primary Key)
- `adminId`: String
- `adminName`: String
- `action`: String
- `timestamp`: Timestamp
- `details`: String

---

## Firestore Security Rules Summary

Rules are located in `firestore.rules` and enforce the following constraints:
1. **Admins**: Can perform read, create, update, and delete operations on all collections.
2. **Parents**:
   - Read/Write their own parent profile in `/parent_profiles`.
   - Read/Write their own leads in `/leads` and `/leads_secure`.
   - Cannot read teacher profiles or other parents' profiles.
3. **Teachers**:
   - Read/Write their own teacher profile in `/teacher_profiles`.
   - Read public leads `/leads` ONLY if their UID is in `assignedTeacherIds`.
   - Write/update ONLY the `status` field on `/assignments` (marking Interested / Not Interested).
   - Read own notifications `/notifications`.
   - Cannot read `/leads_secure`, parent profiles, or admin logs under any circumstances.
