> **Version:** 1.0
**Status:** Architecture Finalized — Ready for Phase 0 Development
**Last Updated:** April 2026
**Audience:** Engineering, Product, DevOps, QA
> 

---

# Table of Contents

1. System Overview
2. Architecture Design
3. Phase-Wise Development Plan
4. Entity Relationship Diagrams (PlantUML)
5. Database Schema Design
6. RBAC Design
7. Workflow Engine Design
8. API Design
9. Scalability & Production Considerations
10. Best Practices

---

# 🔷 1. SYSTEM OVERVIEW

## 1.1 Product Vision

Build a **multi-tenant, modular, enterprise-grade HRMS SaaS platform** that serves organizations of 50 to 50,000+ employees. The platform will unify the entire employee lifecycle — from hiring to exit — under a single configurable system, competing with Keka, Darwinbox, and BambooHR.

**Core Principles:**
- **Multi-tenancy by default** — every data model, query, and API is tenant-scoped
- **Configuration over customization** — workflows, policies, and fields are configurable per tenant without code changes
- **Modularity** — each functional domain is a bounded context that can be developed, deployed, and scaled independently
- **Compliance-ready** — built for Indian statutory compliance (PF, ESI, PT, TDS) with extensibility for global payroll
- **API-first** — every feature is exposed via APIs, enabling integrations and mobile apps

## 1.2 Module Definitions

### Core HR / HRIS

The central employee master. Stores employee profiles, organizational hierarchy, designations, departments, locations, and employment history. Every other module references Core HR for employee identity.

### Payroll

End-to-end salary processing: salary structures, pay components (basic, HRA, special allowance, deductions), statutory compliance (PF/ESI/PT/TDS), payslip generation, bank file exports, and arrears calculation. Supports multiple pay groups and pay schedules.

### Time & Attendance

Captures clock-in/clock-out from biometric devices, mobile GPS, or web check-in. Computes effective working hours, overtime, late marks, and early departures. Feeds into payroll for loss-of-pay calculations.

### Leave Management

Configurable leave policies per tenant (earned leave, casual leave, sick leave, compensatory off, restricted holidays). Supports accrual rules, carry-forward, encashment, leave balance computation, and multi-level approval workflows.

### Hiring / ATS (Applicant Tracking System)

Manages the full recruitment funnel: job requisitions, job postings (with career page), candidate pipeline, interview scheduling, scorecards, offer letter generation, and pre-boarding. Integrates with job boards.

### Performance Management

Goal setting (OKRs / KPIs), review cycles (quarterly, annual), 360-degree feedback, self-appraisals, manager ratings, calibration, and PIP tracking. Configurable rating scales and review templates.

### Employee Engagement

Pulse surveys, eNPS, mood meters, anonymous feedback, recognition & rewards (badges, shoutouts), and engagement analytics dashboards.

### Learning & Development

Course catalog management, learning paths, video/SCORM content hosting, enrollment tracking, quiz/assessment engine, certification management, and training calendar.

### Projects & Timesheets

Project creation, task assignment, daily/weekly timesheet entry, timesheet approval workflows, project cost tracking (hours × employee cost), and project-wise billing reports.

### Employee Self-Service (ESS)

Employee portal for: profile updates, document uploads, payslip downloads, leave requests, attendance regularization, tax declarations, reimbursement claims, and IT ticket raising.

### Helpdesk

Internal IT/HR ticketing system. Category-based routing, SLA tracking, escalation rules, knowledge base, and resolution analytics.

### Benefits

Benefits enrollment (health insurance, meal cards, flexible benefits), plan management, employee nominations, and integration with insurance providers.

### Asset Management

Track company assets (laptops, phones, ID cards, furniture) assigned to employees. Asset lifecycle: procurement → assignment → return → disposal. Supports audits and depreciation tracking.

### Analytics & Reporting

Pre-built dashboards (headcount, attrition, gender diversity, payroll cost, leave trends) plus a custom report builder. Supports scheduled reports, CSV/PDF export, and role-based data visibility.

### Expense Management

Expense claim submission with receipt uploads, policy-based auto-validation (per diem limits, category caps), multi-level approval, and reimbursement integration with payroll.

### Travel Desk

Travel request creation, itinerary planning, travel policy enforcement, travel agent integration, advance requests, and post-trip expense settlement.

## 1.3 Multi-Tenant Architecture

**Strategy: Shared Database, Shared Schema with Tenant ID Isolation**

Every table includes a `tenant_id` column. All queries are scoped by tenant at the application layer using a middleware/interceptor that extracts tenant context from the authenticated session.

**Why this approach (not schema-per-tenant or DB-per-tenant):**
- Cost-efficient: a single database instance supports hundreds of tenants
- Simpler migrations: one schema to migrate
- Easier cross-tenant analytics (for platform admin)
- Row-level security (RLS) in PostgreSQL provides an additional safety net

**Tenant Resolution:**
- Each tenant gets a subdomain: `acme.hrms.com`
- The subdomain maps to a `tenant_id` via a lookup table cached in Redis
- Every authenticated JWT token carries `tenant_id` as a claim
- A global middleware intercepts every request, extracts `tenant_id`, and injects it into the database query context

**Data Isolation Guarantees:**
- Application-level: all repository/ORM queries include `WHERE tenant_id = ?`
- Database-level: PostgreSQL Row-Level Security policies enforce tenant isolation even if application code has a bug
- API-level: tenant context is validated on every request; cross-tenant access returns 403

```
Tenant Subdomain → DNS CNAME → Load Balancer → App Server
                                                    ↓
                                          Tenant Resolver Middleware
                                                    ↓
                                          Extract tenant_id from subdomain
                                          Validate against tenant registry (Redis cache)
                                          Inject tenant_id into request context
                                                    ↓
                                          All DB queries auto-scoped by tenant_id
```

---

# 🔷 2. ARCHITECTURE DESIGN

## 2.1 High-Level Architecture

```
┌──────────────────────────────────────────────────────────┐
│                      CLIENTS                              │
│   Web App (React/Next.js)  │  Mobile (React Native)      │
│   Admin Portal              │  API Consumers              │
└──────────────────┬───────────────────────────────────────┘
                   │ HTTPS
┌──────────────────▼───────────────────────────────────────┐
│              API GATEWAY / LOAD BALANCER                   │
│         (NGINX / AWS ALB + Rate Limiting + WAF)           │
└──────────────────┬───────────────────────────────────────┘
                   │
┌──────────────────▼───────────────────────────────────────┐
│              APPLICATION LAYER                             │
│                                                            │
│  ┌─────────┐ ┌─────────┐ ┌──────────┐ ┌──────────────┐   │
│  │ Core HR │ │ Payroll │ │  Leave   │ │  Attendance  │   │
│  │ Service │ │ Service │ │  Service │ │   Service    │   │
│  └────┬────┘ └────┬────┘ └────┬─────┘ └──────┬───────┘   │
│  ┌────┴────┐ ┌────┴────┐ ┌────┴─────┐ ┌──────┴───────┐   │
│  │  ATS   │ │  Perf   │ │ Expense  │ │   Workflow   │   │
│  │ Service│ │ Service │ │  Service │ │   Engine     │   │
│  └────────┘ └─────────┘ └──────────┘ └──────────────┘   │
│                                                            │
│  Shared Libraries: Auth, RBAC, Audit, Notifications       │
└──────────────────┬───────────────────────────────────────┘
                   │
┌──────────────────▼───────────────────────────────────────┐
│              DATA LAYER                                    │
│                                                            │
│  PostgreSQL (Primary DB)    │  Redis (Cache + Sessions)   │
│  Elasticsearch (Search)     │  S3 (File Storage)          │
│  RabbitMQ/SQS (Event Bus)  │  ClickHouse (Analytics)     │
└──────────────────────────────────────────────────────────┘
```

## 2.2 Monolith vs Microservices — Recommendation

**Recommendation: Modular Monolith → Microservices (Evolutionary Architecture)**

**Phase 1–3: Modular Monolith**
- Single deployable unit, but internally organized as bounded modules (Core HR, Leave, Attendance, Payroll, etc.)
- Each module has its own directory structure, service layer, and repository layer
- Modules communicate via in-process function calls and a shared event bus
- One PostgreSQL database with logical schema separation per module

**Phase 4+: Extract to Microservices**
- Once team grows beyond 15–20 engineers and modules have stabilized, extract high-traffic or independently-scaling modules (Payroll, ATS, Analytics) into standalone services
- Communication shifts from in-process to async events (RabbitMQ/SQS) and sync REST/gRPC calls
- Each service gets its own database (if needed)

**Why not microservices from Day 1:**
- Premature microservices add operational complexity (service discovery, distributed tracing, saga patterns) that slows a 3–8 person team
- Module boundaries are not yet proven; extracting wrong boundaries is costly
- A modular monolith gives 80% of the organizational benefits with 20% of the operational cost

## 2.3 RBAC System Design

**Model: Resource-Action-Scope Permission System**

```
Role → has many → RolePermissions → references → Permission
Permission = Resource + Action + Scope

Example:
  Role: "HR Manager"
  Permission: { resource: "employee", action: "update", scope: "department" }

Scope types:
  - "global"      → all employees in the tenant
  - "department"  → employees in the user's department(s)
  - "team"        → employees reporting to the user
  - "self"        → only the user's own record
```

Permission check flow:
1. User makes a request (e.g., `PUT /api/employees/123`)
2. Auth middleware extracts `user_id` and `tenant_id` from JWT
3. RBAC middleware loads user’s roles and permissions (cached in Redis, TTL 5 min)
4. System checks: does any of the user’s permissions grant `{ resource: "employee", action: "update" }` with a scope that includes employee 123?
5. Scope resolution: if scope is “department”, the system checks whether employee 123 belongs to the same department as the requesting user
6. Allow or deny

## 2.4 Workflow / Approval Engine Design

**Goal: A generic, configurable workflow engine that any module can plug into.**

Core Concepts:
- **Workflow Definition**: a template defining the sequence of approval steps (e.g., “Leave Approval Workflow”)
- **Workflow Step**: a single step in the definition (e.g., Step 1: Reporting Manager, Step 2: HR Head)
- **Workflow Instance**: a runtime execution of a workflow, tied to a specific entity (e.g., Leave Request #456)
- **Step Instance**: the runtime state of each step in the instance

```
WorkflowDefinition
  ├── name: "Leave Approval"
  ├── entity_type: "leave_request"
  ├── tenant_id: "acme"
  ├── steps:
  │     Step 1: { approver_type: "reporting_manager", order: 1, action_on_reject: "terminate" }
  │     Step 2: { approver_type: "role:hr_manager", order: 2, action_on_reject: "terminate" }
  │     Step 3: { approver_type: "specific_user:user_789", order: 3, action_on_reject: "send_back" }

WorkflowInstance (runtime)
  ├── workflow_definition_id
  ├── entity_type: "leave_request"
  ├── entity_id: 456
  ├── current_step: 2
  ├── status: "in_progress"
  ├── step_instances:
  │     Step 1: { status: "approved", acted_by: "user_123", acted_at: "2026-04-01" }
  │     Step 2: { status: "pending", assigned_to: "user_456" }
  │     Step 3: { status: "not_started" }
```

**Approver Resolution:**
- `reporting_manager` → resolved dynamically from employee’s reporting hierarchy
- `role:hr_manager` → resolved to all users with the HR Manager role in the tenant
- `specific_user:user_789` → a fixed approver
- `department_head` → resolved from the department’s head field

**Features:**
- Parallel approvals (all approvers at a step must approve)
- Sequential approvals (one after another)
- Auto-escalation (if no action in X hours, escalate to next level)
- Delegation (approver can delegate to another user)
- Configurable per tenant via admin UI

## 2.5 Event-Driven Architecture

**Internal Event Bus (RabbitMQ or AWS SQS/SNS):**

Events are published when state changes occur. Other modules subscribe to events they care about.

Key Events:
| Event | Publisher | Subscribers |
|—|—|—|
| `employee.created` | Core HR | Payroll (create salary record), Leave (initialize balances), IT Helpdesk (create onboarding ticket) |
| `employee.terminated` | Core HR | Payroll (final settlement), Asset Mgmt (trigger return), IT (revoke access) |
| `leave.approved` | Leave | Attendance (mark leave days), Payroll (adjust if LOP) |
| `attendance.month_closed` | Attendance | Payroll (compute LOP deductions) |
| `expense.approved` | Expense | Payroll (add reimbursement to next pay run) |
| `payroll.processed` | Payroll | Notifications (send payslip emails), Analytics (update dashboards) |

**Event Schema:**

```json
{
  "event_type": "leave.approved",
  "tenant_id": "acme",
  "entity_id": "leave_req_456",
  "payload": {
    "employee_id": "emp_123",
    "leave_type": "earned_leave",
    "from_date": "2026-04-10",
    "to_date": "2026-04-12",
    "days": 3
  },
  "timestamp": "2026-04-08T10:30:00Z",
  "version": "1.0"
}
```

---

# 🔷 3. PHASE-WISE DEVELOPMENT PLAN

---

## Phase 0: Foundation

### Features

- Multi-tenant infrastructure (tenant provisioning, subdomain routing, tenant-scoped queries)
- Authentication system (email/password, Google OAuth, SSO via SAML 2.0)
- JWT-based session management with refresh tokens
- RBAC engine (roles, permissions, resource-action-scope model)
- Audit logging (who did what, when, on which entity)
- File upload service (S3-backed with tenant-scoped paths)
- Notification service (email via SES/SendGrid, in-app notifications)
- Workflow engine (generic, configurable)
- Base admin panel (tenant settings, user management)

### Database Entities

- `tenants` — tenant registry
- `users` — authentication identity
- `roles` — role definitions per tenant
- `permissions` — resource-action-scope definitions
- `role_permissions` — mapping roles to permissions
- `user_roles` — mapping users to roles
- `audit_logs` — immutable audit trail
- `workflow_definitions` — workflow templates
- `workflow_steps` — steps within a workflow
- `workflow_instances` — runtime workflow executions
- `workflow_step_instances` — runtime step states
- `notifications` — in-app notification queue
- `files` — file metadata (S3 references)

### API Scope

- `POST /api/auth/register` — tenant signup
- `POST /api/auth/login` — login
- `POST /api/auth/refresh` — refresh token
- `GET /api/auth/me` — current user profile
- `CRUD /api/admin/roles` — role management
- `CRUD /api/admin/permissions` — permission management
- `POST /api/admin/roles/:id/permissions` — assign permissions to roles
- `CRUD /api/workflows` — workflow definition management
- `GET /api/notifications` — fetch user notifications
- `POST /api/files/upload` — upload a file

### Dependencies

- None (this is the foundation)

### Risks & Considerations

- Tenant isolation bugs are critical — invest heavily in integration tests that verify cross-tenant data cannot leak
- RBAC performance: permission checks happen on every request; cache aggressively in Redis
- Workflow engine must be generic enough to support future modules — avoid leave-specific or expense-specific logic in the engine

---

## Phase 1: Core HR + Leave Management (Weeks 7–14)

### Features

**Core HR:**
- Employee master (personal info, employment details, bank details, documents)
- Organization structure (company → business unit → department → team)
- Designation and grade management
- Reporting hierarchy (who reports to whom)
- Employee lifecycle events (joining, confirmation, promotion, transfer, separation)
- Custom fields per tenant (configurable employee attributes)
- Employee directory and org chart

**Leave Management:**
- Leave type configuration per tenant (name, accrual rules, carry-forward, encashment)
- Leave policy assignment (by grade, department, or location)
- Leave balance computation (accrual + carry-forward − consumed − lapsed)
- Leave request submission with date range and reason
- Multi-level approval via workflow engine
- Holiday calendar management (per location)
- Compensatory off management
- Leave balance dashboard

### Database Entities

- `companies` — legal entity for the tenant
- `business_units` — divisions within a company
- `departments` — departments within business units
- `designations` — job titles
- `grades` — employee grades/levels
- `locations` — office locations
- `employees` — the employee master record
- `employee_personal_details` — address, emergency contacts
- `employee_bank_details` — bank account information
- `employee_documents` — uploaded documents (offer letter, ID proofs)
- `employee_custom_field_definitions` — tenant-configurable fields
- `employee_custom_field_values` — values for custom fields
- `employee_lifecycle_events` — history of promotions, transfers, etc.
- `leave_types` — leave type configuration
- `leave_policies` — policy rules per leave type
- `leave_balances` — current balance per employee per leave type
- `leave_requests` — individual leave applications
- `holiday_calendars` — location-wise holiday lists
- `holidays` — individual holidays within a calendar
- `comp_off_credits` — compensatory off earned

### API Scope

- `CRUD /api/employees` — employee management
- `GET /api/employees/:id/profile` — full employee profile
- `GET /api/org-chart` — organizational hierarchy view
- `CRUD /api/departments`, `/api/designations`, `/api/grades`, `/api/locations`
- `CRUD /api/leave/types` — configure leave types
- `CRUD /api/leave/policies` — configure leave policies
- `GET /api/leave/balances?employee_id=` — fetch leave balances
- `POST /api/leave/requests` — submit a leave request
- `POST /api/leave/requests/:id/approve` — approve a leave request
- `POST /api/leave/requests/:id/reject` — reject a leave request
- `GET /api/leave/requests?status=&employee_id=` — list leave requests
- `CRUD /api/holiday-calendars` — manage holidays

### Dependencies

- Phase 0 (Auth, RBAC, Workflow Engine, Notifications)

### Risks & Considerations

- Employee master is the most referenced entity across the system — design it carefully, as schema changes later are expensive
- Leave balance computation can be complex with accrual rules, pro-ration for mid-year joiners, and carry-forward caps — build a dedicated balance calculation service with unit tests for every edge case
- Reporting hierarchy must support dotted-line reporting and matrix structures

---

## Phase 2: Attendance + Payroll

### Features

**Attendance:**
- Shift management (multiple shift types, rotation schedules)
- Clock-in/clock-out capture (biometric API integration, mobile GPS, web)
- Attendance regularization requests (forgot to punch)
- Late mark and early departure tracking
- Overtime computation rules
- Monthly attendance summary (present, absent, half-day, on-leave, holiday, weekly off)
- Integration with leave module (approved leaves auto-mark attendance)

**Payroll:**
- Salary structure definition (basic, HRA, special allowance, conveyance, etc.)
- Salary template creation (reusable across grades/designations)
- Employee salary assignment (mapping structure to employee)
- Pay group and pay schedule management (monthly, bi-weekly)
- Payroll processing engine: inputs (attendance, leave, overtime, reimbursements, arrears, deductions, taxes) → output (net pay per employee)
- Statutory compliance: PF, ESI, Professional Tax, TDS (Indian regulations)
- Payslip generation (PDF)
- Bank transfer file generation (NEFT/RTGS formats)
- Payroll locking and unlocking
- Arrears computation (for retrospective salary revisions)
- Full & final settlement for exits

### Database Entities

- `shifts` — shift definitions (start time, end time, grace period)
- `shift_assignments` — mapping employees to shifts
- `attendance_records` — daily clock-in/clock-out logs
- `attendance_regularizations` — requests to fix missed punches
- `attendance_summaries` — monthly rollup per employee
- `overtime_rules` — OT computation rules
- `overtime_records` — computed OT hours per employee
- `salary_components` — master list of pay components (basic, HRA, PF, etc.)
- `salary_structures` — a named grouping of components with formulas
- `salary_structure_components` — components within a structure with calculation rules
- `employee_salaries` — employee’s assigned salary structure and CTC
- `employee_salary_components` — individual component amounts
- `pay_groups` — grouping employees for payroll runs
- `pay_schedules` — when payroll runs (1st of month, 15th, etc.)
- `payroll_runs` — a specific payroll processing execution
- `payroll_run_items` — per-employee payroll calculation for a run
- `payroll_run_item_components` — per-component breakdown
- `statutory_configs` — PF/ESI/PT rates and thresholds per tenant
- `tds_declarations` — employee tax declarations (80C, 80D, HRA, etc.)
- `tds_computations` — monthly TDS computation
- `payslips` — generated payslip records (with PDF reference)
- `bank_files` — generated bank transfer files

### API Scope

- `CRUD /api/shifts` — shift management
- `POST /api/attendance/clock-in`, `/clock-out` — record punches
- `GET /api/attendance?employee_id=&month=` — attendance records
- `POST /api/attendance/regularize` — submit regularization
- `GET /api/attendance/summary?month=` — monthly summary
- `CRUD /api/payroll/salary-structures` — manage salary structures
- `POST /api/payroll/employees/:id/assign-salary` — assign salary
- `POST /api/payroll/runs` — initiate a payroll run
- `GET /api/payroll/runs/:id` — payroll run details
- `POST /api/payroll/runs/:id/process` — process payroll
- `POST /api/payroll/runs/:id/lock` — lock payroll
- `GET /api/payroll/payslips?employee_id=&month=` — fetch payslips
- `POST /api/payroll/bank-file/:run_id` — generate bank file
- `CRUD /api/payroll/tds-declarations` — tax declarations

### Dependencies

- Phase 0 (Auth, RBAC, Workflow)
- Phase 1 (Employee master, Leave — attendance needs leave data; payroll needs attendance and leave data)

### Risks & Considerations

- **Payroll is the highest-risk module** — calculation errors directly impact employee trust and legal compliance. Every payroll calculation must be deterministic and auditable. Store all inputs and intermediate calculations, not just the final output.
- Statutory compliance rules change annually (PF ceiling, tax slabs) — externalize these as configurable rules, not hardcoded logic
- Payroll processing for 10,000+ employees must complete within minutes — batch processing with parallel computation is essential
- Attendance integration with biometric hardware varies widely — design an adapter pattern with a standardized internal API

---

## Phase 3: Expense Management + Asset Management

### Features

**Expense Management:**
- Expense category configuration (travel, meals, office supplies, etc.)
- Expense policy rules (per diem limits, category-wise caps, auto-rejection rules)
- Expense claim submission with receipt image upload
- Multi-line expense claims (one claim, multiple expense items)
- Multi-level approval via workflow engine
- Policy-based auto-validation before approval
- Reimbursement integration with payroll (approved expenses added to next pay run)
- Expense analytics dashboard

**Asset Management:**
- Asset category management (laptops, phones, furniture, software licenses)
- Asset master (serial number, purchase date, vendor, warranty, cost)
- Asset assignment to employees
- Asset return and transfer workflows
- Asset audit tracking
- Depreciation calculation (straight-line, WDV)
- Asset lifecycle dashboard

### Database Entities

- `expense_categories` — category master
- `expense_policies` — policy rules per category per tenant
- `expense_claims` — claim header (submitted by, date, total amount, status)
- `expense_claim_items` — individual expense line items within a claim
- `expense_claim_receipts` — uploaded receipt files linked to claim items
- `asset_categories` — asset type master
- `assets` — individual asset records
- `asset_assignments` — which employee has which asset, with date range
- `asset_maintenance_logs` — repair/service history
- `asset_audits` — periodic audit records

### API Scope

- `CRUD /api/expense/categories` — manage expense categories
- `CRUD /api/expense/policies` — manage expense policies
- `POST /api/expense/claims` — submit a claim
- `GET /api/expense/claims?status=&employee_id=` — list claims
- `POST /api/expense/claims/:id/approve` — approve
- `CRUD /api/assets` — manage assets
- `POST /api/assets/:id/assign` — assign to employee
- `POST /api/assets/:id/return` — return from employee
- `GET /api/assets/assigned?employee_id=` — assets assigned to an employee

### Dependencies

- Phase 0 (Auth, RBAC, Workflow, File Upload)
- Phase 1 (Employee master — expenses and assets are linked to employees)
- Phase 2 (Payroll — for reimbursement processing)

### Risks & Considerations

- Expense policy validation can be complex (different limits by grade, location, travel type) — use a rule engine pattern
- Receipt OCR (future enhancement) — design the receipt storage to support future OCR integration
- Asset depreciation calculations must be accurate for accounting compliance

---

## Phase 4: Hiring (ATS) + Performance Management

### Features

**Hiring / ATS:**
- Job requisition creation and approval
- Job posting (internal career page + job board API integration)
- Candidate application and resume parsing
- Candidate pipeline (stages: applied, screening, interview, offer, hired, rejected)
- Interview scheduling with calendar integration
- Interview scorecards and feedback collection
- Offer letter generation (templated)
- Pre-boarding checklist
- Conversion to employee record upon joining

**Performance Management:**
- Review cycle configuration (quarterly, half-yearly, annual)
- Goal/OKR setting (cascading goals from org → department → individual)
- Self-appraisal submission
- Manager review and rating
- 360-degree feedback collection
- Rating scale configuration (1–5, 1–10, descriptive)
- Calibration view for HR (bell curve distribution)
- Performance Improvement Plan (PIP) tracking
- Performance-linked actions (promotion, increment recommendations)

### Database Entities

- `job_requisitions` — hiring requests with budget, headcount, department
- `job_postings` — published job listings
- `candidates` — candidate profiles
- `candidate_applications` — application per candidate per job
- `interview_rounds` — defined interview stages per job
- `interviews` — scheduled interviews
- `interview_scorecards` — feedback per interviewer per interview
- `offer_letters` — generated offers
- `review_cycles` — performance review period definitions
- `goals` — individual goals/OKRs
- `goal_key_results` — key results within a goal
- `review_submissions` — self-appraisal and manager review entries
- `review_feedback_requests` — 360 feedback requests
- `review_feedbacks` — feedback responses
- `review_ratings` — final consolidated ratings
- `pips` — performance improvement plans
- `pip_milestones` — milestones within a PIP

### API Scope

- `CRUD /api/hiring/requisitions` — manage job requisitions
- `CRUD /api/hiring/postings` — manage job postings
- `CRUD /api/hiring/candidates` — manage candidates
- `POST /api/hiring/candidates/:id/apply` — apply to a job
- `POST /api/hiring/interviews` — schedule interview
- `POST /api/hiring/interviews/:id/scorecard` — submit feedback
- `POST /api/hiring/offers` — generate offer
- `POST /api/hiring/offers/:id/convert` — convert to employee
- `CRUD /api/performance/cycles` — manage review cycles
- `CRUD /api/performance/goals` — manage goals
- `POST /api/performance/reviews/:id/submit` — submit self-review
- `POST /api/performance/reviews/:id/rate` — manager rating
- `GET /api/performance/calibration?cycle_id=` — calibration view

### Dependencies

- Phase 0 (Auth, RBAC, Workflow, Notifications)
- Phase 1 (Employee master — for converting candidates to employees and linking goals to employees)

### Risks & Considerations

- ATS must handle high-volume applications for popular roles — candidate search needs Elasticsearch indexing
- Resume parsing requires third-party integration (Sovren, Textkernel) — design as a pluggable adapter
- Performance reviews involve sensitive data — RBAC must be especially strict (managers only see their directs, HR sees department, etc.)
- Review cycle processing (aggregating ratings, computing bell curves) is computation-heavy — run asynchronously

---

## Phase 5: Employee Engagement + Learning & Development

### Features

**Employee Engagement:**
- Survey builder (multiple question types: MCQ, rating scale, free text, NPS)
- Survey distribution (all employees, department-wise, role-wise)
- Anonymous response collection
- Pulse survey scheduling (recurring)
- eNPS calculation
- Recognition system (peer-to-peer badges, shoutouts, reward points)
- Mood meter (daily/weekly check-in)
- Engagement analytics dashboard

**Learning & Development:**
- Course creation (title, description, content modules)
- Content hosting (video, PDF, SCORM packages)
- Learning paths (ordered sequence of courses)
- Employee enrollment (self-enrollment or manager-assigned)
- Progress tracking (started, in-progress, completed)
- Quiz/assessment engine (MCQ, true/false, with scoring)
- Certification management (issue certificates upon course completion)
- Training calendar and reminders
- Manager dashboard (team’s learning progress)

### Database Entities

- `surveys` — survey definitions
- `survey_questions` — questions within a survey
- `survey_distributions` — who receives the survey
- `survey_responses` — anonymized responses
- `survey_response_answers` — individual answers per question
- `recognitions` — peer recognition events (giver, receiver, badge, message)
- `recognition_badges` — badge type definitions
- `mood_entries` — daily mood check-in records
- `courses` — course definitions
- `course_modules` — content modules within a course
- `learning_paths` — learning path definitions
- `learning_path_courses` — courses within a path
- `enrollments` — employee enrollment in a course
- `enrollment_progress` — module-level progress tracking
- `quizzes` — quiz definitions
- `quiz_questions` — questions within a quiz
- `quiz_attempts` — employee quiz attempts with scores
- `certificates` — issued certificates

### API Scope

- `CRUD /api/engagement/surveys` — manage surveys
- `POST /api/engagement/surveys/:id/distribute` — send survey
- `POST /api/engagement/surveys/:id/respond` — submit response
- `GET /api/engagement/surveys/:id/analytics` — survey results
- `POST /api/engagement/recognitions` — give recognition
- `POST /api/engagement/mood` — submit mood entry
- `CRUD /api/learning/courses` — manage courses
- `CRUD /api/learning/paths` — manage learning paths
- `POST /api/learning/courses/:id/enroll` — enroll in course
- `POST /api/learning/progress` — update progress
- `POST /api/learning/quizzes/:id/attempt` — submit quiz attempt
- `GET /api/learning/certificates?employee_id=` — list certificates

### Dependencies

- Phase 0 (Auth, RBAC, Notifications, File Upload)
- Phase 1 (Employee master)

### Risks & Considerations

- Survey anonymity must be cryptographically guaranteed — even system admins should not be able to trace responses to individuals (use anonymized IDs)
- Video hosting for L&D can be expensive — integrate with external video providers (Vimeo, YouTube unlisted) rather than self-hosting
- SCORM integration is complex — consider a phased approach (start with simple video/PDF, add SCORM later)

---

## Phase 6: Analytics + Integrations + Remaining Modules

### Features

**Analytics & Reporting:**
- Pre-built dashboards: headcount trends, attrition rate, gender diversity, department-wise breakdown, payroll cost trends, leave utilization, attendance patterns
- Custom report builder (select fields, filters, grouping, sorting)
- Scheduled reports (daily/weekly/monthly email delivery)
- Export to CSV, PDF, Excel
- Role-based data visibility in reports

**Integrations:**
- SSO: SAML 2.0, OAuth 2.0, Azure AD
- Biometric devices: adapter pattern for major vendors (ZKTeco, eSSL, BioMax)
- Job boards: LinkedIn, Naukri, Indeed API integration
- Accounting: Tally, Zoho Books, QuickBooks export
- Communication: Slack, MS Teams (notifications, bot commands)
- Calendar: Google Calendar, Outlook (interview scheduling)
- Payment: bank integration for salary disbursement

**Remaining Modules:**
- Projects & Timesheets
- Helpdesk
- Benefits Administration
- Travel Desk

### Database Entities

- `report_definitions` — saved custom report configurations
- `report_schedules` — scheduling rules for automated delivery
- `integration_configs` — per-tenant integration settings (API keys, endpoints)
- `projects` — project definitions
- `project_tasks` — tasks within projects
- `timesheets` — daily/weekly timesheet entries
- `timesheet_entries` — individual time entries per task
- `helpdesk_tickets` — support tickets
- `helpdesk_ticket_comments` — ticket conversation
- `helpdesk_categories` — ticket category/routing rules
- `benefit_plans` — available benefit plans
- `benefit_enrollments` — employee enrollment in plans
- `benefit_nominations` — nominees for insurance/benefits
- `travel_requests` — travel booking requests
- `travel_itineraries` — trip itinerary details
- `travel_advances` — advance cash requests for travel

### API Scope

- `GET /api/analytics/dashboards/:type` — pre-built dashboard data
- `POST /api/analytics/reports/build` — custom report
- `CRUD /api/analytics/reports/schedules` — scheduled reports
- `CRUD /api/projects` — project management
- `CRUD /api/timesheets` — timesheet management
- `CRUD /api/helpdesk/tickets` — ticket management
- `CRUD /api/benefits/plans` — benefit plan management
- `POST /api/benefits/enroll` — enroll in a plan
- `CRUD /api/travel/requests` — travel request management

### Dependencies

- All previous phases
- Payroll (for analytics cost data)
- Employee master (for all reporting dimensions)

### Risks & Considerations

- Analytics queries on large datasets can be slow — use a read replica or a dedicated analytical store (ClickHouse or Redshift) synced via CDC
- Third-party integrations are inherently fragile — implement circuit breakers, retry logic, and a webhook-based event model where possible
- Custom report builder must prevent SQL injection — use parameterized query builders, never raw SQL from user input

---

# 🔷 4. ENTITY RELATIONSHIP DIAGRAMS (PlantUML)

## Phase 0: Foundation ERD

```
@startuml Phase0_Foundation
!theme plain

class tenants {
  +id: UUID <<PK>>
  name: VARCHAR(255)
  subdomain: VARCHAR(100) <<UNIQUE>>
  domain: VARCHAR(255)
  logo_url: TEXT
  status: ENUM('active','suspended','trial')
  plan: ENUM('starter','professional','enterprise')
  settings: JSONB
  created_at: TIMESTAMP
  updated_at: TIMESTAMP
}

class users {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  email: VARCHAR(255)
  password_hash: VARCHAR(255)
  first_name: VARCHAR(100)
  last_name: VARCHAR(100)
  status: ENUM('active','inactive','locked')
  last_login_at: TIMESTAMP
  mfa_enabled: BOOLEAN
  mfa_secret: VARCHAR(255)
  created_at: TIMESTAMP
  updated_at: TIMESTAMP
}

class roles {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(100)
  description: TEXT
  is_system_role: BOOLEAN
  created_at: TIMESTAMP
}

class permissions {
  +id: UUID <<PK>>
  resource: VARCHAR(100)
  action: VARCHAR(50)
  scope: ENUM('global','department','team','self')
  description: TEXT
}

class role_permissions {
  +id: UUID <<PK>>
  role_id: UUID <<FK>>
  permission_id: UUID <<FK>>
}

class user_roles {
  +id: UUID <<PK>>
  user_id: UUID <<FK>>
  role_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  assigned_at: TIMESTAMP
}

class audit_logs {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  user_id: UUID <<FK>>
  action: VARCHAR(50)
  resource_type: VARCHAR(100)
  resource_id: UUID
  changes: JSONB
  ip_address: INET
  user_agent: TEXT
  created_at: TIMESTAMP
}

class workflow_definitions {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  entity_type: VARCHAR(100)
  is_active: BOOLEAN
  created_at: TIMESTAMP
}

class workflow_steps {
  +id: UUID <<PK>>
  workflow_definition_id: UUID <<FK>>
  step_order: INT
  approver_type: VARCHAR(50)
  approver_value: VARCHAR(255)
  action_on_reject: ENUM('terminate','send_back','skip')
  auto_escalation_hours: INT
}

class workflow_instances {
  +id: UUID <<PK>>
  workflow_definition_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  entity_type: VARCHAR(100)
  entity_id: UUID
  initiated_by: UUID <<FK>>
  current_step_order: INT
  status: ENUM('pending','in_progress','approved','rejected','cancelled')
  created_at: TIMESTAMP
  completed_at: TIMESTAMP
}

class workflow_step_instances {
  +id: UUID <<PK>>
  workflow_instance_id: UUID <<FK>>
  workflow_step_id: UUID <<FK>>
  assigned_to: UUID <<FK>>
  status: ENUM('pending','approved','rejected','skipped','escalated')
  comments: TEXT
  acted_at: TIMESTAMP
}

class notifications {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  user_id: UUID <<FK>>
  title: VARCHAR(255)
  body: TEXT
  type: VARCHAR(50)
  reference_type: VARCHAR(100)
  reference_id: UUID
  is_read: BOOLEAN
  read_at: TIMESTAMP
  created_at: TIMESTAMP
}

class files {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  uploaded_by: UUID <<FK>>
  file_name: VARCHAR(255)
  file_type: VARCHAR(50)
  file_size: BIGINT
  s3_key: TEXT
  entity_type: VARCHAR(100)
  entity_id: UUID
  created_at: TIMESTAMP
}

tenants "1" --> "*" users
tenants "1" --> "*" roles
roles "1" --> "*" role_permissions
permissions "1" --> "*" role_permissions
users "1" --> "*" user_roles
roles "1" --> "*" user_roles
tenants "1" --> "*" workflow_definitions
workflow_definitions "1" --> "*" workflow_steps
workflow_definitions "1" --> "*" workflow_instances
workflow_instances "1" --> "*" workflow_step_instances
users "1" --> "*" notifications
@enduml
```

## Phase 1: Core HR + Leave ERD

```
@startuml Phase1_CoreHR_Leave
!theme plain

class companies {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  legal_name: VARCHAR(255)
  registration_number: VARCHAR(100)
  tax_id: VARCHAR(100)
  address: JSONB
  created_at: TIMESTAMP
}

class departments {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  company_id: UUID <<FK>>
  name: VARCHAR(255)
  code: VARCHAR(50)
  parent_department_id: UUID <<FK>>
  head_employee_id: UUID <<FK>>
  status: ENUM('active','inactive')
  created_at: TIMESTAMP
}

class designations {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  level: INT
  created_at: TIMESTAMP
}

class grades {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(100)
  rank: INT
  created_at: TIMESTAMP
}

class locations {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  address: JSONB
  city: VARCHAR(100)
  state: VARCHAR(100)
  country: VARCHAR(100)
  timezone: VARCHAR(50)
  created_at: TIMESTAMP
}

class employees {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  user_id: UUID <<FK>>
  employee_code: VARCHAR(50) <<UNIQUE per tenant>>
  first_name: VARCHAR(100)
  last_name: VARCHAR(100)
  email: VARCHAR(255)
  phone: VARCHAR(20)
  date_of_birth: DATE
  gender: ENUM('male','female','other','undisclosed')
  marital_status: ENUM('single','married','divorced','widowed')
  blood_group: VARCHAR(10)
  nationality: VARCHAR(100)
  company_id: UUID <<FK>>
  department_id: UUID <<FK>>
  designation_id: UUID <<FK>>
  grade_id: UUID <<FK>>
  location_id: UUID <<FK>>
  reporting_manager_id: UUID <<FK>>
  date_of_joining: DATE
  confirmation_date: DATE
  employment_type: ENUM('full_time','part_time','contract','intern')
  employment_status: ENUM('active','on_notice','terminated','absconding','retired')
  exit_date: DATE
  exit_reason: TEXT
  profile_photo_url: TEXT
  created_at: TIMESTAMP
  updated_at: TIMESTAMP
}

class employee_bank_details {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  bank_name: VARCHAR(255)
  account_number: VARCHAR(50)
  ifsc_code: VARCHAR(20)
  branch: VARCHAR(255)
  is_primary: BOOLEAN
  created_at: TIMESTAMP
}

class employee_documents {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  document_type: VARCHAR(100)
  document_name: VARCHAR(255)
  file_id: UUID <<FK>>
  verified: BOOLEAN
  verified_by: UUID <<FK>>
  created_at: TIMESTAMP
}

class employee_lifecycle_events {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  event_type: ENUM('joining','confirmation','promotion','transfer','redesignation','separation')
  effective_date: DATE
  old_values: JSONB
  new_values: JSONB
  remarks: TEXT
  created_by: UUID <<FK>>
  created_at: TIMESTAMP
}

class leave_types {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(100)
  code: VARCHAR(20)
  is_paid: BOOLEAN
  is_carry_forward: BOOLEAN
  max_carry_forward_days: DECIMAL(5,1)
  is_encashable: BOOLEAN
  max_encashment_days: DECIMAL(5,1)
  is_active: BOOLEAN
  created_at: TIMESTAMP
}

class leave_policies {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  leave_type_id: UUID <<FK>>
  name: VARCHAR(255)
  applicable_to: JSONB
  annual_quota: DECIMAL(5,1)
  accrual_type: ENUM('yearly','monthly','quarterly')
  proration_rule: ENUM('none','join_date','calendar')
  min_days_per_request: DECIMAL(3,1)
  max_days_per_request: DECIMAL(5,1)
  requires_approval: BOOLEAN
  advance_days_required: INT
  created_at: TIMESTAMP
}

class leave_balances {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  leave_type_id: UUID <<FK>>
  year: INT
  opening_balance: DECIMAL(5,1)
  accrued: DECIMAL(5,1)
  consumed: DECIMAL(5,1)
  carry_forwarded: DECIMAL(5,1)
  adjusted: DECIMAL(5,1)
  closing_balance: DECIMAL(5,1)
  updated_at: TIMESTAMP
}

class leave_requests {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  leave_type_id: UUID <<FK>>
  from_date: DATE
  to_date: DATE
  days: DECIMAL(5,1)
  reason: TEXT
  status: ENUM('draft','pending','approved','rejected','cancelled')
  workflow_instance_id: UUID <<FK>>
  applied_at: TIMESTAMP
  created_at: TIMESTAMP
}

class holiday_calendars {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  year: INT
  location_id: UUID <<FK>>
  created_at: TIMESTAMP
}

class holidays {
  +id: UUID <<PK>>
  calendar_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  date: DATE
  type: ENUM('public','restricted','optional')
  created_at: TIMESTAMP
}

companies "1" --> "*" departments
departments "1" --> "*" employees
designations "1" --> "*" employees
grades "1" --> "*" employees
locations "1" --> "*" employees
employees "1" --> "1" employee_bank_details
employees "1" --> "*" employee_documents
employees "1" --> "*" employee_lifecycle_events
employees "1" --> "*" leave_balances
employees "1" --> "*" leave_requests
leave_types "1" --> "*" leave_policies
leave_types "1" --> "*" leave_balances
leave_types "1" --> "*" leave_requests
holiday_calendars "1" --> "*" holidays
locations "1" --> "*" holiday_calendars
employees "1" --> "0..1" employees : reporting_manager
@enduml
```

## Phase 2: Attendance + Payroll ERD

```
@startuml Phase2_Attendance_Payroll
!theme plain

class shifts {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(100)
  start_time: TIME
  end_time: TIME
  grace_period_minutes: INT
  is_night_shift: BOOLEAN
  min_hours_full_day: DECIMAL(4,2)
  min_hours_half_day: DECIMAL(4,2)
  weekly_offs: JSONB
  created_at: TIMESTAMP
}

class shift_assignments {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  shift_id: UUID <<FK>>
  effective_from: DATE
  effective_to: DATE
  created_at: TIMESTAMP
}

class attendance_records {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  date: DATE
  clock_in: TIMESTAMP
  clock_out: TIMESTAMP
  clock_in_source: ENUM('biometric','mobile_gps','web','manual')
  clock_out_source: ENUM('biometric','mobile_gps','web','manual')
  clock_in_location: JSONB
  effective_hours: DECIMAL(5,2)
  status: ENUM('present','absent','half_day','on_leave','holiday','weekly_off','comp_off')
  is_late: BOOLEAN
  late_minutes: INT
  is_early_departure: BOOLEAN
  overtime_minutes: INT
  remarks: TEXT
  created_at: TIMESTAMP
}

class attendance_regularizations {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  attendance_record_id: UUID <<FK>>
  date: DATE
  requested_clock_in: TIMESTAMP
  requested_clock_out: TIMESTAMP
  reason: TEXT
  status: ENUM('pending','approved','rejected')
  workflow_instance_id: UUID <<FK>>
  created_at: TIMESTAMP
}

class salary_components {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  code: VARCHAR(50)
  type: ENUM('earning','deduction','employer_contribution')
  is_taxable: BOOLEAN
  is_statutory: BOOLEAN
  statutory_type: ENUM('pf','esi','pt','tds','lwf','none')
  is_active: BOOLEAN
  created_at: TIMESTAMP
}

class salary_structures {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  description: TEXT
  is_active: BOOLEAN
  created_at: TIMESTAMP
}

class salary_structure_components {
  +id: UUID <<PK>>
  salary_structure_id: UUID <<FK>>
  salary_component_id: UUID <<FK>>
  calculation_type: ENUM('fixed','percentage_of_basic','percentage_of_ctc','formula')
  value: DECIMAL(15,4)
  formula: TEXT
  created_at: TIMESTAMP
}

class employee_salaries {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  salary_structure_id: UUID <<FK>>
  ctc: DECIMAL(15,2)
  effective_from: DATE
  effective_to: DATE
  status: ENUM('active','revised','inactive')
  created_at: TIMESTAMP
}

class employee_salary_components {
  +id: UUID <<PK>>
  employee_salary_id: UUID <<FK>>
  salary_component_id: UUID <<FK>>
  monthly_amount: DECIMAL(15,2)
  annual_amount: DECIMAL(15,2)
  created_at: TIMESTAMP
}

class payroll_runs {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  pay_period_month: INT
  pay_period_year: INT
  status: ENUM('draft','processing','processed','locked','paid')
  total_gross: DECIMAL(15,2)
  total_deductions: DECIMAL(15,2)
  total_net: DECIMAL(15,2)
  employee_count: INT
  processed_by: UUID <<FK>>
  processed_at: TIMESTAMP
  locked_at: TIMESTAMP
  created_at: TIMESTAMP
}

class payroll_run_items {
  +id: UUID <<PK>>
  payroll_run_id: UUID <<FK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  gross_pay: DECIMAL(15,2)
  total_deductions: DECIMAL(15,2)
  net_pay: DECIMAL(15,2)
  days_worked: DECIMAL(5,1)
  lop_days: DECIMAL(5,1)
  overtime_hours: DECIMAL(5,2)
  status: ENUM('calculated','error','on_hold')
  error_message: TEXT
  created_at: TIMESTAMP
}

class payroll_run_item_components {
  +id: UUID <<PK>>
  payroll_run_item_id: UUID <<FK>>
  salary_component_id: UUID <<FK>>
  amount: DECIMAL(15,2)
  calculation_basis: TEXT
  created_at: TIMESTAMP
}

class tds_declarations {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  financial_year: VARCHAR(10)
  regime: ENUM('old','new')
  section_80c: DECIMAL(15,2)
  section_80d: DECIMAL(15,2)
  section_80g: DECIMAL(15,2)
  hra_exemption: DECIMAL(15,2)
  lta_exemption: DECIMAL(15,2)
  home_loan_interest: DECIMAL(15,2)
  other_deductions: JSONB
  total_declared: DECIMAL(15,2)
  status: ENUM('draft','submitted','verified')
  created_at: TIMESTAMP
  updated_at: TIMESTAMP
}

class statutory_configs {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  config_type: ENUM('pf','esi','pt','tds','lwf')
  parameters: JSONB
  effective_from: DATE
  effective_to: DATE
  created_at: TIMESTAMP
}

shifts "1" --> "*" shift_assignments
employees --|> shift_assignments
employees "1" --> "*" attendance_records
attendance_records "1" --> "0..1" attendance_regularizations
salary_structures "1" --> "*" salary_structure_components
salary_components "1" --> "*" salary_structure_components
employees "1" --> "*" employee_salaries
employee_salaries "1" --> "*" employee_salary_components
payroll_runs "1" --> "*" payroll_run_items
payroll_run_items "1" --> "*" payroll_run_item_components
employees "1" --> "*" tds_declarations
@enduml
```

## Phase 3: Expense + Asset ERD

```
@startuml Phase3_Expense_Asset
!theme plain

class expense_categories {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  code: VARCHAR(50)
  parent_category_id: UUID <<FK>>
  requires_receipt: BOOLEAN
  is_active: BOOLEAN
  created_at: TIMESTAMP
}

class expense_policies {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  expense_category_id: UUID <<FK>>
  name: VARCHAR(255)
  applicable_to: JSONB
  max_amount_per_claim: DECIMAL(15,2)
  max_amount_per_month: DECIMAL(15,2)
  per_diem_limit: DECIMAL(15,2)
  auto_approve_below: DECIMAL(15,2)
  created_at: TIMESTAMP
}

class expense_claims {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  claim_number: VARCHAR(50)
  title: VARCHAR(255)
  total_amount: DECIMAL(15,2)
  approved_amount: DECIMAL(15,2)
  currency: VARCHAR(10)
  status: ENUM('draft','submitted','pending_approval','approved','rejected','reimbursed')
  workflow_instance_id: UUID <<FK>>
  submitted_at: TIMESTAMP
  created_at: TIMESTAMP
}

class expense_claim_items {
  +id: UUID <<PK>>
  expense_claim_id: UUID <<FK>>
  expense_category_id: UUID <<FK>>
  date: DATE
  description: TEXT
  amount: DECIMAL(15,2)
  approved_amount: DECIMAL(15,2)
  receipt_file_id: UUID <<FK>>
  created_at: TIMESTAMP
}

class asset_categories {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  code: VARCHAR(50)
  depreciation_method: ENUM('straight_line','wdv','none')
  useful_life_years: INT
  created_at: TIMESTAMP
}

class assets {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  asset_category_id: UUID <<FK>>
  asset_tag: VARCHAR(100) <<UNIQUE per tenant>>
  name: VARCHAR(255)
  serial_number: VARCHAR(255)
  make: VARCHAR(255)
  model: VARCHAR(255)
  purchase_date: DATE
  purchase_cost: DECIMAL(15,2)
  vendor: VARCHAR(255)
  warranty_expiry: DATE
  current_value: DECIMAL(15,2)
  status: ENUM('available','assigned','in_repair','retired','disposed')
  location_id: UUID <<FK>>
  notes: TEXT
  created_at: TIMESTAMP
  updated_at: TIMESTAMP
}

class asset_assignments {
  +id: UUID <<PK>>
  asset_id: UUID <<FK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  assigned_date: DATE
  expected_return_date: DATE
  actual_return_date: DATE
  condition_at_assignment: TEXT
  condition_at_return: TEXT
  assigned_by: UUID <<FK>>
  status: ENUM('active','returned','lost','damaged')
  created_at: TIMESTAMP
}

expense_categories "1" --> "*" expense_policies
expense_categories "1" --> "*" expense_claim_items
expense_claims "1" --> "*" expense_claim_items
employees "1" --> "*" expense_claims
asset_categories "1" --> "*" assets
assets "1" --> "*" asset_assignments
employees "1" --> "*" asset_assignments
@enduml
```

## Phase 4: Hiring + Performance ERD

```
@startuml Phase4_Hiring_Performance
!theme plain

class job_requisitions {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  title: VARCHAR(255)
  department_id: UUID <<FK>>
  designation_id: UUID <<FK>>
  grade_id: UUID <<FK>>
  location_id: UUID <<FK>>
  headcount: INT
  employment_type: ENUM('full_time','part_time','contract','intern')
  min_experience_years: INT
  max_experience_years: INT
  min_salary: DECIMAL(15,2)
  max_salary: DECIMAL(15,2)
  job_description: TEXT
  skills_required: JSONB
  status: ENUM('draft','pending_approval','approved','open','on_hold','closed','cancelled')
  requested_by: UUID <<FK>>
  approved_by: UUID <<FK>>
  workflow_instance_id: UUID <<FK>>
  created_at: TIMESTAMP
}

class job_postings {
  +id: UUID <<PK>>
  job_requisition_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  channel: ENUM('career_page','linkedin','naukri','indeed','referral','other')
  external_posting_id: VARCHAR(255)
  posted_at: TIMESTAMP
  expires_at: TIMESTAMP
  status: ENUM('active','paused','expired','closed')
  created_at: TIMESTAMP
}

class candidates {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  first_name: VARCHAR(100)
  last_name: VARCHAR(100)
  email: VARCHAR(255)
  phone: VARCHAR(20)
  resume_file_id: UUID <<FK>>
  source: VARCHAR(100)
  current_company: VARCHAR(255)
  current_designation: VARCHAR(255)
  total_experience_years: DECIMAL(4,1)
  current_ctc: DECIMAL(15,2)
  expected_ctc: DECIMAL(15,2)
  notice_period_days: INT
  skills: JSONB
  created_at: TIMESTAMP
}

class candidate_applications {
  +id: UUID <<PK>>
  candidate_id: UUID <<FK>>
  job_requisition_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  stage: ENUM('applied','screening','shortlisted','interview','offer','hired','rejected','withdrawn')
  rating: DECIMAL(3,1)
  rejection_reason: TEXT
  applied_at: TIMESTAMP
  created_at: TIMESTAMP
  updated_at: TIMESTAMP
}

class interviews {
  +id: UUID <<PK>>
  candidate_application_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  round_name: VARCHAR(100)
  round_number: INT
  interviewer_id: UUID <<FK>>
  scheduled_at: TIMESTAMP
  duration_minutes: INT
  meeting_link: TEXT
  status: ENUM('scheduled','completed','cancelled','no_show')
  created_at: TIMESTAMP
}

class interview_scorecards {
  +id: UUID <<PK>>
  interview_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  interviewer_id: UUID <<FK>>
  overall_rating: DECIMAL(3,1)
  ratings: JSONB
  strengths: TEXT
  weaknesses: TEXT
  recommendation: ENUM('strong_hire','hire','no_hire','strong_no_hire')
  comments: TEXT
  submitted_at: TIMESTAMP
}

class offer_letters {
  +id: UUID <<PK>>
  candidate_application_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  ctc: DECIMAL(15,2)
  designation_id: UUID <<FK>>
  department_id: UUID <<FK>>
  joining_date: DATE
  offer_expiry_date: DATE
  template_content: TEXT
  status: ENUM('draft','sent','accepted','declined','expired')
  sent_at: TIMESTAMP
  responded_at: TIMESTAMP
  created_at: TIMESTAMP
}

class review_cycles {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(255)
  type: ENUM('quarterly','half_yearly','annual','custom')
  start_date: DATE
  end_date: DATE
  self_review_deadline: DATE
  manager_review_deadline: DATE
  calibration_deadline: DATE
  status: ENUM('draft','active','self_review','manager_review','calibration','closed')
  rating_scale: JSONB
  created_at: TIMESTAMP
}

class goals {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  review_cycle_id: UUID <<FK>>
  title: VARCHAR(255)
  description: TEXT
  category: ENUM('individual','team','organizational')
  weight: DECIMAL(5,2)
  target_value: DECIMAL(15,2)
  actual_value: DECIMAL(15,2)
  unit: VARCHAR(50)
  status: ENUM('not_started','in_progress','completed','deferred')
  due_date: DATE
  parent_goal_id: UUID <<FK>>
  created_at: TIMESTAMP
  updated_at: TIMESTAMP
}

class review_submissions {
  +id: UUID <<PK>>
  review_cycle_id: UUID <<FK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  reviewer_id: UUID <<FK>>
  type: ENUM('self','manager','peer','skip_level')
  overall_rating: DECIMAL(3,1)
  goal_ratings: JSONB
  competency_ratings: JSONB
  strengths: TEXT
  improvements: TEXT
  comments: TEXT
  status: ENUM('draft','submitted')
  submitted_at: TIMESTAMP
  created_at: TIMESTAMP
}

class review_ratings {
  +id: UUID <<PK>>
  review_cycle_id: UUID <<FK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  final_rating: DECIMAL(3,1)
  rating_label: VARCHAR(50)
  calibrated: BOOLEAN
  calibrated_by: UUID <<FK>>
  increment_percentage: DECIMAL(5,2)
  promotion_recommended: BOOLEAN
  comments: TEXT
  created_at: TIMESTAMP
}

job_requisitions "1" --> "*" job_postings
job_requisitions "1" --> "*" candidate_applications
candidates "1" --> "*" candidate_applications
candidate_applications "1" --> "*" interviews
interviews "1" --> "*" interview_scorecards
candidate_applications "1" --> "0..1" offer_letters
review_cycles "1" --> "*" goals
review_cycles "1" --> "*" review_submissions
review_cycles "1" --> "*" review_ratings
employees "1" --> "*" goals
employees "1" --> "*" review_submissions
@enduml
```

## Phase 5: Engagement + L&D ERD

```
@startuml Phase5_Engagement_LnD
!theme plain

class surveys {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  title: VARCHAR(255)
  description: TEXT
  type: ENUM('pulse','engagement','enps','custom','exit')
  is_anonymous: BOOLEAN
  status: ENUM('draft','active','closed','archived')
  start_date: TIMESTAMP
  end_date: TIMESTAMP
  created_by: UUID <<FK>>
  created_at: TIMESTAMP
}

class survey_questions {
  +id: UUID <<PK>>
  survey_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  question_text: TEXT
  type: ENUM('mcq','rating','nps','free_text','yes_no')
  options: JSONB
  is_required: BOOLEAN
  display_order: INT
  created_at: TIMESTAMP
}

class survey_responses {
  +id: UUID <<PK>>
  survey_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  respondent_hash: VARCHAR(255)
  department_id: UUID <<FK>>
  completed_at: TIMESTAMP
  created_at: TIMESTAMP
}

class survey_response_answers {
  +id: UUID <<PK>>
  survey_response_id: UUID <<FK>>
  survey_question_id: UUID <<FK>>
  answer_text: TEXT
  answer_value: DECIMAL(5,2)
  selected_options: JSONB
  created_at: TIMESTAMP
}

class recognition_badges {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  name: VARCHAR(100)
  description: TEXT
  icon_url: TEXT
  points: INT
  is_active: BOOLEAN
  created_at: TIMESTAMP
}

class recognitions {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  giver_id: UUID <<FK>>
  receiver_id: UUID <<FK>>
  badge_id: UUID <<FK>>
  message: TEXT
  is_public: BOOLEAN
  created_at: TIMESTAMP
}

class courses {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  title: VARCHAR(255)
  description: TEXT
  category: VARCHAR(100)
  difficulty: ENUM('beginner','intermediate','advanced')
  duration_hours: DECIMAL(5,1)
  thumbnail_url: TEXT
  is_mandatory: BOOLEAN
  is_active: BOOLEAN
  created_by: UUID <<FK>>
  created_at: TIMESTAMP
}

class course_modules {
  +id: UUID <<PK>>
  course_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  title: VARCHAR(255)
  content_type: ENUM('video','pdf','text','scorm','quiz')
  content_url: TEXT
  content_body: TEXT
  duration_minutes: INT
  display_order: INT
  is_mandatory: BOOLEAN
  created_at: TIMESTAMP
}

class learning_paths {
  +id: UUID <<PK>>
  tenant_id: UUID <<FK>>
  title: VARCHAR(255)
  description: TEXT
  is_active: BOOLEAN
  created_at: TIMESTAMP
}

class learning_path_courses {
  +id: UUID <<PK>>
  learning_path_id: UUID <<FK>>
  course_id: UUID <<FK>>
  display_order: INT
  is_mandatory: BOOLEAN
}

class enrollments {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  course_id: UUID <<FK>>
  enrolled_by: ENUM('self','manager','system')
  status: ENUM('enrolled','in_progress','completed','dropped')
  progress_percent: DECIMAL(5,2)
  started_at: TIMESTAMP
  completed_at: TIMESTAMP
  created_at: TIMESTAMP
}

class quizzes {
  +id: UUID <<PK>>
  course_module_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  title: VARCHAR(255)
  passing_score: DECIMAL(5,2)
  max_attempts: INT
  time_limit_minutes: INT
  created_at: TIMESTAMP
}

class quiz_questions {
  +id: UUID <<PK>>
  quiz_id: UUID <<FK>>
  question_text: TEXT
  type: ENUM('mcq','true_false','multi_select')
  options: JSONB
  correct_answer: JSONB
  points: DECIMAL(5,2)
  display_order: INT
}

class quiz_attempts {
  +id: UUID <<PK>>
  quiz_id: UUID <<FK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  score: DECIMAL(5,2)
  max_score: DECIMAL(5,2)
  passed: BOOLEAN
  answers: JSONB
  started_at: TIMESTAMP
  completed_at: TIMESTAMP
}

class certificates {
  +id: UUID <<PK>>
  employee_id: UUID <<FK>>
  tenant_id: UUID <<FK>>
  course_id: UUID <<FK>>
  certificate_number: VARCHAR(100)
  issued_at: TIMESTAMP
  expiry_at: TIMESTAMP
  file_id: UUID <<FK>>
}

surveys "1" --> "*" survey_questions
surveys "1" --> "*" survey_responses
survey_responses "1" --> "*" survey_response_answers
recognition_badges "1" --> "*" recognitions
courses "1" --> "*" course_modules
learning_paths "1" --> "*" learning_path_courses
courses "1" --> "*" learning_path_courses
courses "1" --> "*" enrollments
course_modules "1" --> "0..1" quizzes
quizzes "1" --> "*" quiz_questions
quizzes "1" --> "*" quiz_attempts
courses "1" --> "*" certificates
@enduml
```

---

# 🔷 5. DATABASE SCHEMA DESIGN

## 5.1 Design Principles

**Normalization Level:** Third Normal Form (3NF) for all transactional tables. Denormalization is applied only to analytics/reporting tables for query performance.

**JSON vs Relational Tradeoffs:**
- **Use JSONB** for: tenant-specific settings, dynamic custom fields, address structures (street, city, state, country), rating breakdowns in scorecards, survey answer options — data that varies per tenant and is read as a unit.
- **Use relational columns** for: any field that is filtered, sorted, or joined on (dates, statuses, foreign keys, amounts). Never filter on JSONB fields in high-traffic queries.

**Indexing Strategy:**
- Every table has a composite index on `(tenant_id, id)` — since all queries are tenant-scoped, this is the primary access pattern
- Foreign keys are always indexed
- Status columns that are frequently filtered get a partial index (e.g., `WHERE status = 'active'`)
- Date range queries (leave requests, attendance, payroll) get a composite index on `(tenant_id, employee_id, date)` or `(tenant_id, month, year)`
- Unique constraints enforce business rules at the database level (e.g., one active salary per employee, one attendance record per employee per date)

## 5.2 Core Tables Detail

### tenants

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| id | UUID | PK, DEFAULT gen_random_uuid() |  |
| name | VARCHAR(255) | NOT NULL | Company display name |
| subdomain | VARCHAR(100) | NOT NULL, UNIQUE | Used for tenant resolution |
| domain | VARCHAR(255) | NULLABLE | Custom domain support |
| logo_url | TEXT | NULLABLE |  |
| status | VARCHAR(20) | NOT NULL, DEFAULT ‘trial’ | active, suspended, trial |
| plan | VARCHAR(50) | NOT NULL, DEFAULT ‘starter’ | Subscription tier |
| settings | JSONB | DEFAULT ‘{}’ | Tenant-wide configuration |
| created_at | TIMESTAMP | NOT NULL, DEFAULT NOW() |  |
| updated_at | TIMESTAMP | NOT NULL, DEFAULT NOW() |  |

**Indexes:** `UNIQUE(subdomain)`, `INDEX(domain)`, `INDEX(status)`

**Why this table exists:** Central tenant registry. Subdomain is the primary identifier for tenant resolution. Settings JSONB stores tenant preferences (date format, currency, fiscal year start month, etc.) that don’t warrant separate columns.

### employees

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| id | UUID | PK |  |
| tenant_id | UUID | FK → tenants.id, NOT NULL | Partition key |
| user_id | UUID | FK → users.id, NULLABLE | NULL for pre-boarding employees without login |
| employee_code | VARCHAR(50) | NOT NULL | Unique per tenant |
| first_name | VARCHAR(100) | NOT NULL |  |
| last_name | VARCHAR(100) | NOT NULL |  |
| email | VARCHAR(255) | NOT NULL |  |
| phone | VARCHAR(20) | NULLABLE |  |
| date_of_birth | DATE | NULLABLE |  |
| gender | VARCHAR(20) | NULLABLE |  |
| marital_status | VARCHAR(20) | NULLABLE |  |
| blood_group | VARCHAR(10) | NULLABLE |  |
| nationality | VARCHAR(100) | NULLABLE |  |
| company_id | UUID | FK → companies.id |  |
| department_id | UUID | FK → departments.id |  |
| designation_id | UUID | FK → designations.id |  |
| grade_id | UUID | FK → grades.id, NULLABLE |  |
| location_id | UUID | FK → locations.id |  |
| reporting_manager_id | UUID | FK → employees.id, NULLABLE | Self-referential |
| date_of_joining | DATE | NOT NULL |  |
| confirmation_date | DATE | NULLABLE |  |
| employment_type | VARCHAR(20) | NOT NULL | full_time, part_time, contract, intern |
| employment_status | VARCHAR(20) | NOT NULL, DEFAULT ‘active’ |  |
| exit_date | DATE | NULLABLE |  |
| exit_reason | TEXT | NULLABLE |  |
| profile_photo_url | TEXT | NULLABLE |  |
| created_at | TIMESTAMP | NOT NULL |  |
| updated_at | TIMESTAMP | NOT NULL |  |

**Indexes:**
- `UNIQUE(tenant_id, employee_code)`
- `INDEX(tenant_id, department_id)`
- `INDEX(tenant_id, employment_status)`
- `INDEX(tenant_id, reporting_manager_id)`
- `INDEX(tenant_id, location_id)`
- `INDEX(tenant_id, date_of_joining)`

**Why this table exists:** The employee master is the most referenced table in the entire system. Every module joins to it. Keeping it relatively flat (not overly normalized) avoids excessive joins for common queries. Personal details like emergency contacts and addresses are separated into `employee_personal_details` because they are less frequently queried.

### attendance_records

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| id | UUID | PK |  |
| employee_id | UUID | FK → employees.id, NOT NULL |  |
| tenant_id | UUID | FK → tenants.id, NOT NULL |  |
| date | DATE | NOT NULL |  |
| clock_in | TIMESTAMP | NULLABLE |  |
| clock_out | TIMESTAMP | NULLABLE |  |
| clock_in_source | VARCHAR(20) | NULLABLE | biometric, mobile_gps, web, manual |
| clock_out_source | VARCHAR(20) | NULLABLE |  |
| clock_in_location | JSONB | NULLABLE | {lat, lng, accuracy} for GPS |
| effective_hours | DECIMAL(5,2) | NULLABLE | Computed |
| status | VARCHAR(20) | NOT NULL | present, absent, half_day, etc. |
| is_late | BOOLEAN | DEFAULT FALSE |  |
| late_minutes | INT | DEFAULT 0 |  |
| is_early_departure | BOOLEAN | DEFAULT FALSE |  |
| overtime_minutes | INT | DEFAULT 0 |  |
| remarks | TEXT | NULLABLE |  |
| created_at | TIMESTAMP | NOT NULL |  |

**Indexes:**
- `UNIQUE(tenant_id, employee_id, date)` — one record per employee per day
- `INDEX(tenant_id, date)`
- `INDEX(tenant_id, employee_id, date)` — primary query pattern for monthly views

**Why this table exists:** Daily attendance is the raw input for payroll processing. The unique constraint on (tenant_id, employee_id, date) prevents duplicate entries. `clock_in_location` uses JSONB because the structure is simple and never queried independently.

### payroll_runs

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| id | UUID | PK |  |
| tenant_id | UUID | FK, NOT NULL |  |
| pay_period_month | INT | NOT NULL | 1–12 |
| pay_period_year | INT | NOT NULL |  |
| status | VARCHAR(20) | NOT NULL, DEFAULT ‘draft’ |  |
| total_gross | DECIMAL(15,2) | NULLABLE |  |
| total_deductions | DECIMAL(15,2) | NULLABLE |  |
| total_net | DECIMAL(15,2) | NULLABLE |  |
| employee_count | INT | NULLABLE |  |
| processed_by | UUID | FK → users.id, NULLABLE |  |
| processed_at | TIMESTAMP | NULLABLE |  |
| locked_at | TIMESTAMP | NULLABLE |  |
| created_at | TIMESTAMP | NOT NULL |  |

**Indexes:**
- `UNIQUE(tenant_id, pay_period_month, pay_period_year)` — one payroll run per month per tenant
- `INDEX(tenant_id, status)`

**Why this table exists:** Represents a single payroll processing execution. The locked status prevents modifications after payroll is finalized. All monetary values use DECIMAL(15,2) — never use FLOAT for currency.

### payroll_run_items

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| id | UUID | PK |  |
| payroll_run_id | UUID | FK, NOT NULL |  |
| employee_id | UUID | FK, NOT NULL |  |
| tenant_id | UUID | FK, NOT NULL |  |
| gross_pay | DECIMAL(15,2) | NOT NULL |  |
| total_deductions | DECIMAL(15,2) | NOT NULL |  |
| net_pay | DECIMAL(15,2) | NOT NULL |  |
| days_worked | DECIMAL(5,1) | NOT NULL |  |
| lop_days | DECIMAL(5,1) | DEFAULT 0 |  |
| overtime_hours | DECIMAL(5,2) | DEFAULT 0 |  |
| status | VARCHAR(20) | NOT NULL | calculated, error, on_hold |
| error_message | TEXT | NULLABLE |  |
| created_at | TIMESTAMP | NOT NULL |  |

**Indexes:**
- `UNIQUE(payroll_run_id, employee_id)`
- `INDEX(tenant_id, employee_id)`

**Why this table exists:** One row per employee per payroll run. Stores the final calculated values. The component-level breakdown is in `payroll_run_item_components`. This separation allows querying payroll summaries without loading component details.

### leave_requests

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| id | UUID | PK |  |
| employee_id | UUID | FK, NOT NULL |  |
| tenant_id | UUID | FK, NOT NULL |  |
| leave_type_id | UUID | FK, NOT NULL |  |
| from_date | DATE | NOT NULL |  |
| to_date | DATE | NOT NULL |  |
| days | DECIMAL(5,1) | NOT NULL | Supports half-days (0.5) |
| reason | TEXT | NULLABLE |  |
| status | VARCHAR(20) | NOT NULL, DEFAULT ‘draft’ |  |
| workflow_instance_id | UUID | FK, NULLABLE | Links to workflow engine |
| applied_at | TIMESTAMP | NULLABLE |  |
| created_at | TIMESTAMP | NOT NULL |  |

**Indexes:**
- `INDEX(tenant_id, employee_id, from_date, to_date)`
- `INDEX(tenant_id, status)`
- `INDEX(tenant_id, leave_type_id)`

**Why this table exists:** Core leave request entity. The `workflow_instance_id` links this to the generic workflow engine for approval tracking. Days is DECIMAL to support half-day leaves.

### workflow_definitions

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| id | UUID | PK |  |
| tenant_id | UUID | FK, NOT NULL |  |
| name | VARCHAR(255) | NOT NULL |  |
| entity_type | VARCHAR(100) | NOT NULL | leave_request, expense_claim, etc. |
| is_active | BOOLEAN | DEFAULT TRUE |  |
| created_at | TIMESTAMP | NOT NULL |  |

**Indexes:**
- `INDEX(tenant_id, entity_type, is_active)` — find the active workflow for a given entity type

**Why this table exists:** A workflow definition is a reusable template. One tenant might have different workflows for different entity types. `entity_type` is a string (not FK) because it references different tables dynamically.

### workflow_instances

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| id | UUID | PK |  |
| workflow_definition_id | UUID | FK, NOT NULL |  |
| tenant_id | UUID | FK, NOT NULL |  |
| entity_type | VARCHAR(100) | NOT NULL | Denormalized for query convenience |
| entity_id | UUID | NOT NULL | Polymorphic reference |
| initiated_by | UUID | FK → users.id, NOT NULL |  |
| current_step_order | INT | NOT NULL |  |
| status | VARCHAR(20) | NOT NULL | pending, in_progress, approved, rejected, cancelled |
| created_at | TIMESTAMP | NOT NULL |  |
| completed_at | TIMESTAMP | NULLABLE |  |

**Indexes:**
- `INDEX(tenant_id, entity_type, entity_id)` — look up workflow for a specific entity
- `INDEX(tenant_id, status)`

**Why this table exists:** A runtime execution of a workflow. Uses polymorphic references (entity_type + entity_id) to link to any entity in the system. This is the key design decision that makes the workflow engine generic.

---

# 🔷 6. RBAC DESIGN

## 6.1 Role Definitions

| Role | Description | Scope |
| --- | --- | --- |
| **Platform Super Admin** | Anthropic/platform operator. Manages tenants, billing, platform health. | Cross-tenant |
| **Tenant Admin** | Tenant owner/IT admin. Full access to all modules within the tenant. | Full tenant |
| **HR Director** | Senior HR leader. Full access to all HR modules, all employees. | Global within tenant |
| **HR Manager** | Manages HR operations for assigned departments. | Department scope |
| **HR Executive** | Handles day-to-day HR tasks (onboarding, queries). | Department scope |
| **Payroll Admin** | Full payroll processing access. | Global within tenant |
| **Recruitment Manager** | Manages hiring pipeline. | Global for ATS |
| **Department Manager** | Manages their team. Can approve leaves, view attendance, do reviews. | Team scope (directs + skip-level) |
| **Team Lead** | Limited management (approve leaves for directs). | Team scope (directs only) |
| **Employee** | Self-service access. View own payslips, apply leaves, submit expenses. | Self scope |
| **Finance** | Access to payroll reports, expense approvals, asset accounting. | Read-only financial data |
| **External Auditor** | Read-only access to specific reports. | Limited read-only |

## 6.2 Permission Structure

A permission is a combination of three dimensions:

```
Permission = (Resource, Action, Scope)

Resources: employee, leave_request, attendance, payroll, expense, asset,
           job_requisition, candidate, review_cycle, goal, survey, course,
           report, role, workflow, tenant_settings

Actions: create, read, update, delete, approve, reject, export, import, process

Scopes: global, department, team, self
```

**Example Permission Records:**

| Resource | Action | Scope | Typically Assigned To |
| --- | --- | --- | --- |
| employee | create | global | HR Director, HR Manager |
| employee | read | global | HR Director, HR Manager |
| employee | read | department | Department Manager |
| employee | read | self | Employee |
| employee | update | self | Employee (limited fields) |
| leave_request | create | self | Employee |
| leave_request | approve | team | Team Lead, Department Manager |
| leave_request | approve | department | HR Manager |
| payroll | process | global | Payroll Admin |
| payroll | read | self | Employee (own payslip) |
| report | export | global | HR Director, Finance |

## 6.3 Schema

```sql
-- Permission definitions (seeded, not tenant-specific)
CREATE TABLE permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    resource VARCHAR(100) NOT NULL,
    action VARCHAR(50) NOT NULL,
    scope VARCHAR(20) NOT NULL DEFAULT 'self',
    description TEXT,
    UNIQUE(resource, action, scope)
);

-- Roles are tenant-specific
CREATE TABLE roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_system_role BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    UNIQUE(tenant_id, name)
);

-- Many-to-many: roles ↔ permissions
CREATE TABLE role_permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES permissions(id),
    UNIQUE(role_id, permission_id)
);

-- Many-to-many: users ↔ roles
CREATE TABLE user_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_id UUID NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    assigned_at TIMESTAMP NOT NULL DEFAULT NOW(),
    UNIQUE(user_id, role_id)
);
```

## 6.4 Permission Check Algorithm

```python
# Pseudocode for RBAC check middleware

def check_permission(user_id, tenant_id, resource, action, target_entity_id=None):
    # 1. Load user's permissions (cached in Redis)
    permissions = cache.get(f"rbac:{tenant_id}:{user_id}")
    if not permissions:
        permissions = db.query("""
            SELECT p.resource, p.action, p.scope
            FROM permissions p
            JOIN role_permissions rp ON rp.permission_id = p.id
            JOIN user_roles ur ON ur.role_id = rp.role_id
            WHERE ur.user_id = ? AND ur.tenant_id = ?
        """, user_id, tenant_id)
        cache.set(f"rbac:{tenant_id}:{user_id}", permissions, ttl=300)

    # 2. Find matching permissions
    matching = [p for p in permissions if p.resource == resource and p.action == action]
    if not matching:
        return DENY

    # 3. Check scope
    for perm in matching:
        if perm.scope == 'global':
            return ALLOW

        if perm.scope == 'self':
            if target_entity_id == get_employee_id(user_id):
                return ALLOW

        if perm.scope == 'team':
            directs = get_direct_reports(user_id)
            if target_entity_id in directs or target_entity_id == get_employee_id(user_id):
                return ALLOW

        if perm.scope == 'department':
            user_departments = get_user_departments(user_id)
            target_department = get_employee_department(target_entity_id)
            if target_department in user_departments:
                return ALLOW

    return DENY
```

## 6.5 Dynamic Role Configuration

Tenant admins can create custom roles via the admin UI. The process:

1. Admin navigates to Settings → Roles & Permissions
2. Creates a new role (e.g., “Regional HR Head”)
3. Assigns permissions by selecting resource × action × scope combinations from a matrix UI
4. Assigns the role to specific users

**Guardrails:**
- System roles (Platform Super Admin, Tenant Admin) cannot be modified or deleted
- A user must have at least one role
- Deleting a role requires reassigning all users to another role first
- Permission changes take effect within 5 minutes (Redis cache TTL)

## 6.6 Example Queries

**Fetch all permissions for a user:**

```sql
SELECT DISTINCT p.resource, p.action, p.scope
FROM permissions p
JOIN role_permissions rp ON rp.permission_id = p.id
JOIN user_roles ur ON ur.role_id = rp.role_id
WHERE ur.user_id = :user_id
  AND ur.tenant_id = :tenant_id;
```

**Check if a user can approve leaves for a department:**

```sql
SELECT EXISTS (
    SELECT 1
    FROM permissions p
    JOIN role_permissions rp ON rp.permission_id = p.id
    JOIN user_roles ur ON ur.role_id = rp.role_id
    WHERE ur.user_id = :user_id
      AND ur.tenant_id = :tenant_id
      AND p.resource = 'leave_request'
      AND p.action = 'approve'
      AND p.scope IN ('global', 'department')
) AS can_approve;
```

**List all employees visible to a user (scope-aware):**

```sql
-- If scope = global → all employees in tenant
-- If scope = department → employees in user's department(s)
-- If scope = team → direct reports
-- If scope = self → only own record

WITH user_perms AS (
    SELECT p.scope
    FROM permissions p
    JOIN role_permissions rp ON rp.permission_id = p.id
    JOIN user_roles ur ON ur.role_id = rp.role_id
    WHERE ur.user_id = :user_id AND ur.tenant_id = :tenant_id
      AND p.resource = 'employee' AND p.action = 'read'
    ORDER BY CASE p.scope
        WHEN 'global' THEN 1
        WHEN 'department' THEN 2
        WHEN 'team' THEN 3
        WHEN 'self' THEN 4
    END
    LIMIT 1
)
SELECT e.*
FROM employees e
WHERE e.tenant_id = :tenant_id
  AND (
    (SELECT scope FROM user_perms) = 'global'
    OR (
      (SELECT scope FROM user_perms) = 'department'
      AND e.department_id IN (SELECT department_id FROM employees WHERE user_id = :user_id AND tenant_id = :tenant_id)
    )
    OR (
      (SELECT scope FROM user_perms) = 'team'
      AND e.reporting_manager_id = (SELECT id FROM employees WHERE user_id = :user_id AND tenant_id = :tenant_id)
    )
    OR (
      (SELECT scope FROM user_perms) = 'self'
      AND e.user_id = :user_id
    )
  );
```

---

# 🔷 7. WORKFLOW ENGINE DESIGN

## 7.1 Architecture

The workflow engine is a **generic, entity-agnostic approval system**. Any module can plug into it by creating a workflow definition for its entity type.

```
┌─────────────────────┐     ┌──────────────────────┐
│   Leave Module      │     │   Expense Module     │
│                     │     │                      │
│ leave_request       │     │ expense_claim        │
│ .workflow_instance  ├────►│ .workflow_instance   ├───┐
│ _id                 │     │ _id                  │   │
└─────────────────────┘     └──────────────────────┘   │
                                                        │
                ┌───────────────────────────────────────┘
                │
                ▼
┌───────────────────────────────────────────────────────┐
│              WORKFLOW ENGINE                            │
│                                                        │
│  workflow_definitions                                  │
│       ├── workflow_steps                               │
│                                                        │
│  workflow_instances (runtime)                          │
│       ├── workflow_step_instances                      │
│                                                        │
│  Services:                                             │
│   - initiate_workflow(entity_type, entity_id, user_id) │
│   - approve_step(instance_id, step_id, user_id)       │
│   - reject_step(instance_id, step_id, user_id, reason)│
│   - get_pending_approvals(user_id)                     │
│   - escalate_overdue_steps() [cron job]               │
└───────────────────────────────────────────────────────┘
```

## 7.2 Workflow Definition Schema

```sql
CREATE TABLE workflow_definitions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    name VARCHAR(255) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,   -- 'leave_request', 'expense_claim', 'job_requisition'
    is_active BOOLEAN DEFAULT TRUE,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW(),
    UNIQUE(tenant_id, entity_type, is_active) -- only one active workflow per entity type per tenant
);

CREATE TABLE workflow_steps (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_definition_id UUID NOT NULL REFERENCES workflow_definitions(id) ON DELETE CASCADE,
    step_order INT NOT NULL,
    name VARCHAR(255) NOT NULL,
    approver_type VARCHAR(50) NOT NULL,    -- 'reporting_manager', 'role', 'specific_user', 'department_head'
    approver_value VARCHAR(255),           -- role name, user_id, etc. (NULL for reporting_manager)
    is_parallel BOOLEAN DEFAULT FALSE,     -- if TRUE, all resolved approvers must approve
    action_on_reject VARCHAR(20) NOT NULL DEFAULT 'terminate',  -- 'terminate', 'send_back', 'skip'
    auto_escalation_hours INT,             -- NULL = no auto-escalation
    is_optional BOOLEAN DEFAULT FALSE,     -- if TRUE, step can be skipped if approver not found
    UNIQUE(workflow_definition_id, step_order)
);

CREATE TABLE workflow_instances (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_definition_id UUID NOT NULL REFERENCES workflow_definitions(id),
    tenant_id UUID NOT NULL REFERENCES tenants(id),
    entity_type VARCHAR(100) NOT NULL,
    entity_id UUID NOT NULL,
    initiated_by UUID NOT NULL REFERENCES users(id),
    current_step_order INT NOT NULL DEFAULT 1,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',  -- pending, in_progress, approved, rejected, cancelled
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMP,
    INDEX(tenant_id, entity_type, entity_id),
    INDEX(tenant_id, status)
);

CREATE TABLE workflow_step_instances (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_instance_id UUID NOT NULL REFERENCES workflow_instances(id) ON DELETE CASCADE,
    workflow_step_id UUID NOT NULL REFERENCES workflow_steps(id),
    step_order INT NOT NULL,
    assigned_to UUID REFERENCES users(id),     -- resolved approver
    status VARCHAR(20) NOT NULL DEFAULT 'pending',  -- pending, approved, rejected, skipped, escalated
    comments TEXT,
    acted_at TIMESTAMP,
    escalated_to UUID REFERENCES users(id),
    escalated_at TIMESTAMP,
    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);
```

## 7.3 Workflow Lifecycle

**Step 1: Initiation**
When an employee submits a leave request:
1. Leave module calls `workflow_engine.initiate(entity_type='leave_request', entity_id=456, user_id=emp_123)`
2. Engine finds the active workflow definition for `leave_request` in this tenant
3. Engine creates a `workflow_instance` record
4. Engine resolves Step 1’s approver (e.g., reporting manager of emp_123) and creates a `workflow_step_instance`
5. Engine sends notification to the approver
6. Leave request status is set to `pending`

**Step 2: Approval / Rejection**
When the approver acts:
1. Approver calls `workflow_engine.approve(instance_id, step_instance_id, user_id, comments)`
2. Engine marks the step as `approved`
3. If there are more steps, engine advances `current_step_order` and resolves the next approver
4. If this was the last step, engine marks the instance as `approved`
5. Engine publishes event `workflow.completed` with `{entity_type, entity_id, status: 'approved'}`
6. Leave module listens for this event and updates `leave_request.status = 'approved'` and deducts leave balance

**Step 3: Rejection**
1. Approver rejects → step marked as `rejected`
2. Based on `action_on_reject`:
- `terminate` → entire workflow is rejected, entity is notified
- `send_back` → workflow goes back to previous step or initiator
- `skip` → this step is skipped, workflow proceeds to next step

**Step 4: Auto-Escalation**
A cron job runs every hour:
1. Find all `workflow_step_instances` where `status = 'pending'` and `created_at + auto_escalation_hours < NOW()`
2. For each, escalate to the approver’s reporting manager (or a configured escalation target)
3. Mark original step as `escalated`, create new step instance for the escalation target

## 7.4 Module Integration Examples

**Leave Approvals:**

```
Definition: "Leave Approval Workflow"
Entity Type: "leave_request"
Steps:
  1. Reporting Manager (auto-resolved)
  2. HR Manager (role-based)
```

**Expense Approvals:**

```
Definition: "Expense Approval Workflow"
Entity Type: "expense_claim"
Steps:
  1. Reporting Manager (auto-resolved)
  2. Finance Team (role: "finance_approver")
  3. If amount > 50,000: CFO (specific_user)
```

**Hiring Approvals:**

```
Definition: "Job Requisition Approval"
Entity Type: "job_requisition"
Steps:
  1. Department Head (department_head)
  2. HR Director (role: "hr_director")
  3. If headcount > 5: CTO (specific_user)
```

## 7.5 Conditional Steps (Advanced)

For cases like “Step 3 only if amount > 50,000”, the workflow_steps table can include a `condition` JSONB column:

```json
{
  "field": "amount",
  "operator": "gt",
  "value": 50000
}
```

The engine evaluates this condition against the entity’s data before activating the step. If the condition is not met, the step is automatically skipped.

---

# 🔷 8. API DESIGN

## 8.1 Recommendation: REST + GraphQL Hybrid

**Primary API: REST** — for all CRUD operations, workflows, and integrations. REST is simpler, better tooling, easier to cache, and most third-party integrations expect REST.

**Secondary API: GraphQL** — for the frontend dashboard, analytics, and employee profile views where the client needs to fetch related data from multiple entities in a single request. This avoids the N+1 API call problem on complex pages.

## 8.2 REST API Conventions

**Base URL:** `https://api.hrms.com/v1/`

**URL Structure:** `/v1/{module}/{resource}`

**Naming:**
- Plural nouns for resources: `/employees`, `/leave-requests`
- Kebab-case for multi-word resources: `/salary-structures`
- Nested resources for strong ownership: `/employees/{id}/bank-details`
- Query params for filtering: `/employees?department_id=xxx&status=active`
- No verbs in URLs (actions use HTTP methods or sub-resources for non-CRUD actions)

**HTTP Methods:**
- `GET` — read
- `POST` — create
- `PUT` — full update
- `PATCH` — partial update
- `DELETE` — soft delete (set status = inactive)

**Pagination:** Cursor-based for large datasets, offset-based for small datasets

```
GET /v1/employees?cursor=eyJpZCI6MTAwfQ&limit=20
```

**Response Format:**

```json
{
  "success": true,
  "data": { ... },
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 150,
    "next_cursor": "eyJpZCI6MTIwfQ"
  },
  "errors": null
}
```

**Error Format:**

```json
{
  "success": false,
  "data": null,
  "errors": [
    {
      "code": "VALIDATION_ERROR",
      "field": "email",
      "message": "Email is already in use"
    }
  ]
}
```

## 8.3 Versioning Strategy

- URL-based versioning: `/v1/`, `/v2/`
- Major version changes only when breaking changes are introduced
- Minor enhancements (new fields, new endpoints) are additive and do not require a version bump
- Deprecation policy: old versions supported for 12 months after a new version is released

## 8.4 Example Endpoints by Module

### Authentication

```
POST   /v1/auth/register          — Tenant registration
POST   /v1/auth/login             — Login
POST   /v1/auth/refresh           — Refresh token
POST   /v1/auth/forgot-password   — Password reset request
POST   /v1/auth/reset-password    — Password reset
GET    /v1/auth/me                — Current user profile
POST   /v1/auth/mfa/enable        — Enable MFA
POST   /v1/auth/mfa/verify        — Verify MFA code
```

### Core HR

```
GET    /v1/employees                       — List employees (with filters, pagination)
POST   /v1/employees                       — Create employee
GET    /v1/employees/:id                   — Get employee detail
PATCH  /v1/employees/:id                   — Update employee
GET    /v1/employees/:id/profile           — Full profile (personal, bank, docs)
GET    /v1/employees/:id/timeline          — Lifecycle events
POST   /v1/employees/:id/documents         — Upload document
GET    /v1/org-chart                       — Org chart data
CRUD   /v1/departments
CRUD   /v1/designations
CRUD   /v1/grades
CRUD   /v1/locations
```

### Leave Management

```
GET    /v1/leave/types                     — List leave types
POST   /v1/leave/types                     — Create leave type
CRUD   /v1/leave/policies                  — Leave policy CRUD
GET    /v1/leave/balances                  — Get balances (own or team)
POST   /v1/leave/requests                  — Apply for leave
GET    /v1/leave/requests                  — List requests (with filters)
GET    /v1/leave/requests/:id              — Request detail
POST   /v1/leave/requests/:id/cancel       — Cancel request
CRUD   /v1/leave/holiday-calendars         — Holiday calendar CRUD
GET    /v1/leave/team-calendar             — Team leave calendar view
```

### Attendance

```
POST   /v1/attendance/clock-in             — Clock in
POST   /v1/attendance/clock-out            — Clock out
GET    /v1/attendance                      — Attendance records
GET    /v1/attendance/summary              — Monthly summary
POST   /v1/attendance/regularize           — Submit regularization
CRUD   /v1/attendance/shifts               — Shift management
```

### Payroll

```
CRUD   /v1/payroll/salary-components       — Component master
CRUD   /v1/payroll/salary-structures       — Structure management
POST   /v1/payroll/employees/:id/salary    — Assign/revise salary
GET    /v1/payroll/employees/:id/salary    — Current salary details
POST   /v1/payroll/runs                    — Create payroll run
POST   /v1/payroll/runs/:id/process        — Process payroll
POST   /v1/payroll/runs/:id/lock           — Lock payroll
GET    /v1/payroll/runs/:id                — Run details with items
GET    /v1/payroll/payslips                — Employee payslips
POST   /v1/payroll/runs/:id/bank-file      — Generate bank file
CRUD   /v1/payroll/tds-declarations        — Tax declarations
```

### Expense Management

```
CRUD   /v1/expenses/categories             — Category management
CRUD   /v1/expenses/policies               — Policy rules
POST   /v1/expenses/claims                 — Submit claim
GET    /v1/expenses/claims                 — List claims
GET    /v1/expenses/claims/:id             — Claim detail
POST   /v1/expenses/claims/:id/submit      — Submit for approval
```

### Hiring / ATS

```
CRUD   /v1/hiring/requisitions             — Job requisitions
CRUD   /v1/hiring/postings                 — Job postings
GET    /v1/hiring/candidates               — Candidate search
POST   /v1/hiring/candidates               — Add candidate
POST   /v1/hiring/candidates/:id/apply     — Apply to job
PATCH  /v1/hiring/applications/:id/stage   — Move candidate stage
POST   /v1/hiring/interviews               — Schedule interview
POST   /v1/hiring/interviews/:id/scorecard — Submit scorecard
POST   /v1/hiring/offers                   — Generate offer
POST   /v1/hiring/offers/:id/convert       — Convert to employee
```

### Performance

```
CRUD   /v1/performance/cycles              — Review cycle management
CRUD   /v1/performance/goals               — Goal management
POST   /v1/performance/reviews/:id/submit  — Submit self-review
POST   /v1/performance/reviews/:id/rate    — Manager rating
GET    /v1/performance/calibration         — Calibration view
CRUD   /v1/performance/pips               — PIP management
```

### Workflow

```
GET    /v1/workflows/pending               — My pending approvals
POST   /v1/workflows/:instance_id/approve  — Approve
POST   /v1/workflows/:instance_id/reject   — Reject
GET    /v1/workflows/:instance_id          — Workflow instance detail
CRUD   /v1/admin/workflows                 — Workflow definition management
```

---

# 🔷 9. SCALABILITY & PRODUCTION CONSIDERATIONS

## 9.1 Database Scaling

**Vertical Scaling (Phase 1–3):** Start with a single PostgreSQL instance (e.g., AWS RDS db.r6g.2xlarge: 8 vCPU, 64 GB RAM). This handles up to ~500 tenants, ~500K total employees.

**Read Replicas (Phase 3+):** Add 1–2 read replicas for report generation, analytics queries, and ESS read-heavy operations. Application routes read queries to replicas, write queries to primary.

**Partitioning (Phase 4+):**
- Range-partition `attendance_records` by month: `attendance_records_2026_01`, `attendance_records_2026_02`, etc. Attendance queries are always date-scoped, so partition pruning eliminates irrelevant partitions.
- Range-partition `audit_logs` by month (same reasoning: always queried by date range).
- Hash-partition large tables by `tenant_id` if a single tenant grows very large (>1M employees).

**Indexing:**
- Use partial indexes for frequently filtered conditions: `CREATE INDEX idx_active_employees ON employees(tenant_id, department_id) WHERE employment_status = 'active'`
- Use covering indexes for common queries: `CREATE INDEX idx_leave_balance_lookup ON leave_balances(tenant_id, employee_id, leave_type_id, year) INCLUDE (closing_balance)`
- Monitor slow queries with `pg_stat_statements` and add indexes for any query exceeding 100ms

## 9.2 Multi-Tenant Data Isolation

**Layer 1: Application (Mandatory)**
- All ORM queries include `tenant_id` filter
- Custom middleware injects `tenant_id` into every database query context
- Integration tests verify no cross-tenant data leakage

**Layer 2: PostgreSQL Row-Level Security (Defense in Depth)**

```sql
ALTER TABLE employees ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation ON employees
    USING (tenant_id = current_setting('app.current_tenant_id')::UUID);
```

Application sets `SET app.current_tenant_id = 'tenant-uuid'` at the beginning of each request.

**Layer 3: API Gateway**
- Tenant context is validated at the gateway before requests reach the application
- Cross-tenant API calls are blocked

## 9.3 Caching (Redis)

**What to cache:**
- Tenant configuration: `tenant:{id}:settings` (TTL: 10 min)
- User permissions: `rbac:{tenant_id}:{user_id}` (TTL: 5 min)
- Employee basic info: `employee:{id}:basic` (TTL: 5 min) — name, department, manager
- Leave balances: `leave_balance:{tenant_id}:{employee_id}:{year}` (TTL: 1 min, invalidated on update)
- Session data: `session:{token}` (TTL: matches JWT expiry)

**Cache Invalidation:**
- Event-driven: when a permission changes, publish `rbac.cache.invalidate` event → Redis subscriber deletes the cache key
- TTL-based: all caches have a TTL, so stale data self-corrects within minutes
- Write-through for critical data: when leave balance updates, write to both DB and cache

**Redis Architecture:**
- Use Redis Cluster (3 masters, 3 replicas) in production
- Separate Redis instances for cache vs. session store vs. queue

## 9.4 Background Jobs & Queues

**Technology:** Bull (Node.js) or Celery (Python) backed by Redis or RabbitMQ.

**Job Types:**
| Job | Trigger | Priority |
|—|—|—|
| Payroll Processing | Manual trigger by admin | High |
| Payslip PDF Generation | After payroll lock | Medium |
| Bank File Generation | After payroll lock | Medium |
| Leave Accrual (Monthly) | Cron: 1st of each month | High |
| Attendance Sync (Biometric) | Cron: every 15 min | Medium |
| Email Notifications | Event-driven | Low |
| Workflow Escalation Check | Cron: every hour | Medium |
| Report Generation | Scheduled or on-demand | Low |
| Analytics Aggregation | Cron: nightly | Low |

**Queue Architecture:**
- Separate queues by priority: `high`, `medium`, `low`
- Dead letter queue for failed jobs (retry 3 times, then DLQ)
- Job idempotency: every job has a unique key to prevent duplicate processing

## 9.5 Logging & Monitoring

**Structured Logging:**
Every log entry includes: `timestamp`, `level`, `tenant_id`, `user_id`, `request_id`, `module`, `message`, `metadata`.

**Technology Stack:**
- **Logging:** Pino/Winston → Fluentd → Elasticsearch → Kibana (ELK)
- **Metrics:** Prometheus + Grafana (API latency, error rates, DB connection pool, Redis hit ratio, queue depth)
- **APM:** Datadog or New Relic (distributed tracing, slow query detection)
- **Alerting:** PagerDuty/Opsgenie integration for critical alerts (error rate spike, DB connection exhaustion, queue backlog)

**Key Dashboards:**
- API response time (p50, p95, p99) per module
- Error rate per module
- Active tenants and concurrent users
- Database query performance
- Background job throughput and failure rate
- Payroll processing time per tenant

## 9.6 Security

**Authentication:**
- JWT tokens (access token: 15 min, refresh token: 7 days)
- SSO via SAML 2.0 (for enterprise clients) and OAuth 2.0
- MFA via TOTP (Google Authenticator, Authy)
- Password policy enforcement (min 10 chars, complexity rules, no reuse of last 5)

**Authorization:**
- RBAC enforced on every API request (see Section 6)
- Field-level access control for sensitive data (salary, bank details)

**Data Security:**
- Encryption at rest (AES-256 via AWS RDS encryption)
- Encryption in transit (TLS 1.3 everywhere)
- PII fields (Aadhaar, PAN, bank account) encrypted at application level with tenant-specific keys
- Database credentials rotated monthly via AWS Secrets Manager

**Infrastructure:**
- WAF (Web Application Firewall) at the API gateway
- Rate limiting: 100 req/min per user, 1000 req/min per tenant
- IP whitelisting for admin APIs
- DDoS protection via CloudFlare or AWS Shield
- Penetration testing quarterly

**Compliance:**
- SOC 2 Type II audit readiness
- GDPR-compliant data deletion (right to be forgotten)
- Data retention policies configurable per tenant

---

# 🔷 10. BEST PRACTICES

## 10.1 Modular Architecture

**Directory Structure (Modular Monolith):**

```
src/
├── modules/
│   ├── core-hr/
│   │   ├── controllers/
│   │   ├── services/
│   │   ├── repositories/
│   │   ├── entities/
│   │   ├── dtos/
│   │   ├── events/
│   │   └── tests/
│   ├── leave/
│   │   ├── controllers/
│   │   ├── services/
│   │   ├── repositories/
│   │   ├── entities/
│   │   ├── dtos/
│   │   ├── events/
│   │   └── tests/
│   ├── payroll/
│   ├── attendance/
│   └── ...
├── shared/
│   ├── auth/
│   ├── rbac/
│   ├── workflow-engine/
│   ├── notifications/
│   ├── file-upload/
│   ├── audit/
│   └── database/
├── config/
└── main.ts
```

**Rules:**
- Modules can only depend on `shared/` and their own internals
- Modules communicate via the event bus (not direct imports)
- Exception: modules can import shared DTOs and interfaces from other modules (read-only), but never services or repositories

## 10.2 Avoiding Tight Coupling

**DO:**
- Use event-driven communication between modules
- Define clear interfaces (TypeScript interfaces / Python ABCs) for cross-module dependencies
- Use dependency injection for all services
- Use the adapter pattern for external integrations (biometric, job boards, email providers)

**DON’T:**
- Import another module’s service directly
- Share database models across module boundaries (each module owns its tables)
- Hardcode business rules (use configurable policies/rules)
- Put tenant-specific logic in code (use the settings/config system)

## 10.3 Extensibility for Future Modules

**Custom Fields System:**

```sql
CREATE TABLE custom_field_definitions (
    id UUID PRIMARY KEY,
    tenant_id UUID NOT NULL,
    entity_type VARCHAR(100) NOT NULL,  -- 'employee', 'candidate', etc.
    field_name VARCHAR(100) NOT NULL,
    field_label VARCHAR(255) NOT NULL,
    field_type VARCHAR(50) NOT NULL,    -- 'text', 'number', 'date', 'select', 'multi_select'
    options JSONB,                       -- for select types
    is_required BOOLEAN DEFAULT FALSE,
    display_order INT,
    UNIQUE(tenant_id, entity_type, field_name)
);

CREATE TABLE custom_field_values (
    id UUID PRIMARY KEY,
    tenant_id UUID NOT NULL,
    custom_field_definition_id UUID NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id UUID NOT NULL,
    value TEXT,
    UNIQUE(custom_field_definition_id, entity_id)
);
```

This allows tenants to add custom attributes to any entity without schema changes.

**Plugin Architecture (Future):**
- Define extension points (hooks) at key moments (e.g., before_employee_create, after_payroll_process)
- Allow tenants to register webhook URLs that are called at extension points
- Support custom validation rules via a simple expression language

## 10.4 Migration Strategies

**Database Migrations:**
- Use a migration tool (Flyway, Knex migrations, Prisma Migrate)
- Every migration must be backward-compatible (no column drops in the same release as code changes)
- Two-phase migration for breaking changes: (1) add new column with default, (2) backfill data, (3) update code to use new column, (4) drop old column in next release
- Migration testing: run all migrations against a copy of production data before deploying

**Data Migration for Tenant Onboarding:**
- CSV/Excel import tool for employees, leave balances, attendance history
- Validation engine that checks imported data against schema and business rules before committing
- Dry-run mode: import validates and reports errors without committing

**Zero-Downtime Deployments:**
- Blue-green deployment via AWS ECS or Kubernetes
- Database migrations run before code deployment (backward-compatible)
- Feature flags for large features (gradual rollout to tenants)
- Canary deployments: new version serves 5% traffic, monitor for errors, then roll out to 100%

---
