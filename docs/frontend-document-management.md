# Document Management System — Frontend Integration Guide

## Overview

Two modules:
1. **Policy Documents** — HR publishes policies, employees read and acknowledge
2. **Employee Documents** — HR defines required docs, employees upload, HR verifies

---

## MODULE 1: Policy Documents (Org → Employees)

### Employee-Facing APIs

```bash
# List published policies applicable to me
GET /policy_documents
→ { policy_documents: [{ id, title, category, status, description, effective_date, expiry_date,
     version_number, acknowledgement_required, published_at, attachment: {...},
     acknowledgement_status: "pending"|"acknowledged"|"not_applicable", acknowledged_at }] }

# View single policy
GET /policy_documents/:id
→ { policy_document: { ...same as above } }

# Get my pending acknowledgements
GET /policy_documents/pending_acknowledgements
→ { pending: [{ ...policy with acknowledgement_status: "pending" }] }

# Acknowledge a policy
POST /policy_documents/:id/acknowledge
→ { message: "Policy acknowledged" }
# Error: 404 if no pending acknowledgement exists
```

### HR/Admin Management APIs

```bash
# List all policies (drafts + published + archived)
GET /manage/policy_documents
GET /manage/policy_documents?status=draft
GET /manage/policy_documents?category=hr_policy
→ { policy_documents: [{ id, title, category, status, version_number, published_at, ... }] }

# Get policy detail with acknowledgement stats
GET /manage/policy_documents/:id
→ { policy_document: { ...all fields, attachment, published_by, applicable_to, applicable_ids,
     acknowledgement_stats: { total: 22, acknowledged: 15, pending: 7 } } }

# Create draft policy
POST /manage/policy_documents
Body: {
  "attachment_id": "uuid",
  "policy_document": {
    "title": "Work From Home Policy",
    "description": "Guidelines for remote work...",
    "category": "hr_policy",
    "acknowledgement_required": true,
    "effective_date": "2026-05-01",
    "applicable_to": "all",
    "applicable_ids": []
  }
}
→ { message: "Policy created as draft", policy_document: {...} }

# Update draft
PUT /manage/policy_documents/:id
Body: { "policy_document": { "title": "Updated Title" } }

# Publish (sends notifications + creates acknowledgement records)
POST /manage/policy_documents/:id/publish
→ { message: "Policy published and employees notified", policy_document: {...} }
# Error: "Only draft policies can be published"

# Archive
POST /manage/policy_documents/:id/archive
→ { message: "Policy archived" }

# Create new version (archives current, creates new draft)
POST /manage/policy_documents/:id/new_version
Body: { "attachment_id": "new-uuid", "description": "Updated for 2026" }
→ { message: "New version created as draft", policy_document: { version_number: 2 } }

# Acknowledgement compliance report
GET /manage/policy_documents/:id/acknowledgement_report
→ { policy: { id, title, version }, stats: { total, acknowledged, pending },
    acknowledged: [{ employee_id, employee_name, department, designation, acknowledged_at }],
    pending: [{ employee_id, employee_name, department, designation, status: "pending" }] }

# Send reminders to pending employees
POST /manage/policy_documents/:id/remind
→ { message: "Reminders sent to 7 employees" }

# Delete (draft only)
DELETE /manage/policy_documents/:id
```

### Categories
`hr_policy`, `code_of_conduct`, `compliance`, `safety`, `travel`, `benefits`, `other`

### Policy Lifecycle
```
Draft → Published → Archived
                ↓
         New Version (draft) → Published → ...
```

### Frontend Pages

**Employee: Policies Page (`/policies`)**
- List of published policies applicable to current employee
- Badge for acknowledgement status (pending/acknowledged)
- "Pending Acknowledgements" section at top (if any)
- Click policy → view document + acknowledge button
- Acknowledge → confirm dialog → POST acknowledge

**HR: Settings → Policy Documents**
- Table: title, category badge, status badge, version, acknowledgement stats (15/22)
- Create button → form (title, category, description, file upload, applicable_to, acknowledgement toggle)
- Click policy → detail with: document preview, edit (if draft), publish button, version history, acknowledgement report
- Acknowledgement report: table of employees with acknowledged/pending status + remind button

### RBAC

| Action | Employee | Dept Mgr | HR Mgr | HR Dir | Admin |
|--------|----------|----------|--------|--------|-------|
| View applicable policies | Yes | Yes | Yes | Yes | Yes |
| Acknowledge | Yes | Yes | — | — | Yes |
| View all policies (admin) | — | — | read/edit | full CRUD | full |
| Publish | — | — | — | Yes | Yes |
| Compliance report | — | — | read | read | read |

---

## MODULE 2: Employee Documents (Employees → Org)

### Employee Self-Service APIs

```bash
# List my uploaded documents
GET /my_documents
→ { documents: [{ id, document_type, document_name, status, verified, rejection_reason,
     expires_at, attachment: {...}, document_requirement_id, created_at }] }

# View single document
GET /my_documents/:id
→ { document: { ...detailed with verified_by, document_requirement } }

# View my requirements + submission status
GET /my_documents/requirements
→ { requirements: [
     { requirement: { id, name, document_type, is_mandatory, has_expiry },
       submission: { id, status, document_name, rejection_reason, verified_at, expires_at } | null,
       status: "verified"|"pending"|"rejected"|"missing" }
   ] }

# Upload document against requirement
POST /my_documents
Body: {
  "document_requirement_id": "uuid",
  "attachment_id": "uuid",
  "document_name": "My Aadhaar Card",
  "description": "Front and back",
  "expires_at": null
}
→ { message: "Document submitted", document: {...} }
# Error: "Document already submitted for this requirement"

# Re-upload rejected document
PUT /my_documents/:id
Body: { "attachment_id": "new-uuid", "document_name": "Updated Aadhaar" }
→ { message: "Document re-submitted" }
# Error: "Only rejected documents can be re-uploaded"
```

### HR/Admin Management APIs

```bash
# Define document requirements
GET    /manage/document_requirements
GET    /manage/document_requirements?active=true
POST   /manage/document_requirements
Body: {
  "document_requirement": {
    "name": "Aadhaar Card",
    "document_type": "aadhaar",
    "description": "Government issued ID",
    "is_mandatory": true,
    "has_expiry": false,
    "applicable_to": "all",
    "allowed_file_types": "pdf,jpg,png",
    "max_file_size_mb": 5
  }
}
PUT    /manage/document_requirements/:id
DELETE /manage/document_requirements/:id

# View submitted documents for verification
GET /manage/document_verifications
GET /manage/document_verifications?status=pending
GET /manage/document_verifications?document_type=aadhaar
→ { documents: [{ id, document_type, document_name, status, rejection_reason,
     employee: { id, full_name, department, ... },
     document_requirement: { id, name }, attachment: {...} }] }

# Verify a document
POST /manage/document_verifications/:id/verify
→ { message: "Document verified", document: {...} }

# Reject a document
POST /manage/document_verifications/:id/reject
Body: { "reason": "Image is blurry, please re-upload" }
→ { message: "Document rejected", document: {...} }

# Compliance report (who has submitted what)
GET /manage/document_verifications/compliance_report
GET /manage/document_verifications/compliance_report?department_id=uuid
→ { compliance: [
     { employee: { id, name, department },
       total_required: 5, submitted: 3, verified: 2, pending: 1, rejected: 0, missing: 2 }
   ] }
```

### Document Types
`id_proof`, `address_proof`, `education`, `experience`, `offer_letter`, `relieving_letter`, `payslip`, `pan`, `aadhaar`, `passport`, `bank_proof`, `other`

### Document Lifecycle
```
Requirement Defined → Employee Uploads → Pending → Verified ✓
                                           ↓
                                       Rejected → Employee Re-uploads → Pending → ...
```

### Frontend Pages

**Employee: My Documents Page (`/my-documents`)**
- Top: requirements checklist showing status (verified/pending/rejected/missing)
  - Each requirement: name, mandatory badge, status badge, upload/re-upload button
  - Missing requirements highlighted in red
- Bottom: all uploaded documents list with status
- Upload flow: select requirement → file upload → submit metadata
- Rejected documents: show reason + re-upload button

**HR: Settings → Document Requirements**
- Table: name, type, mandatory badge, applicable_to, active toggle
- CRUD operations

**HR: Document Verifications Page**
- Table of pending documents (default filter: status=pending)
- Each row: employee name, document type, submitted date, preview link
- Click → view document + Verify/Reject buttons
- Reject requires reason input
- Compliance Report tab: matrix of employees vs requirements with status

### RBAC

| Action | Employee | Dept Mgr | HR Mgr | HR Dir | Admin |
|--------|----------|----------|--------|--------|-------|
| View own requirements | Yes | Yes | — | — | Yes |
| Upload documents | Yes | Yes | — | — | Yes |
| Re-upload rejected | Yes | Yes | — | — | Yes |
| View all submissions | — | — | dept | global | global |
| Verify/Reject | — | — | dept | global | global |
| Manage requirements | — | — | — | full CRUD | full |
| Compliance report | — | — | dept | global | global |

---

## NOTIFICATIONS GENERATED

| Trigger | Who gets notified | Type |
|---------|------------------|------|
| Policy published | All applicable employees | `info` |
| Acknowledgement reminder | Employees with pending acks | `warning` |
| Policy acknowledged | Employee (confirmation) | `info` |
| Document submitted | HR Manager users | `info` |
| Document verified | Employee who uploaded | `info` |
| Document rejected | Employee who uploaded | `warning` |

---

## SIDEBAR ADDITIONS

```
Policies              → can("policy_document", "read")           → ALL employees
─── Settings ───
  Policy Documents    → hasGlobal("policy_document", "read")     → HR Mgr, HR Dir, Admin
  Doc Requirements    → hasGlobal("document_requirement", "read") → HR Dir, Admin
  Doc Verifications   → can("employee_document", "verify")        → HR Mgr (dept), HR Dir, Admin
```

Employee also gets a "My Documents" link (under My Profile or standalone):
```
My Documents          → can("employee_document", "read")          → ALL employees
```

---

## IMPLEMENTATION ORDER

```
Step 1: Document Requirements CRUD (HR settings page)
Step 2: My Documents page (employee upload + requirements checklist)
Step 3: Document Verifications page (HR verify/reject)
Step 4: Policy Documents CRUD (HR settings page)
Step 5: Policies page (employee view + acknowledge)
Step 6: Compliance reports
Step 7: Notification bell deep-links for document events
```
