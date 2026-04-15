# NovaTech Solutions — Testing Guide

**Login URL:** `http://novatech.lvh.me:5173/login`
**Password for ALL accounts:** `password123`
**Backend:** `http://novatech.lvh.me:3001/api/v1`

---

## All 22 Test Accounts

| # | Email | Name | Emp # | Role | Designation | Department | Location | Reports To |
|---|-------|------|-------|------|-------------|-----------|----------|-----------|
| 1 | rajesh.ceo@novatech.com | Rajesh Kapoor | NT-00001 | Tenant Admin | CEO | Engineering | BLR | — |
| 2 | sunita.cto@novatech.com | Sunita Rajan | NT-00002 | Tenant Admin | CTO | Engineering | BLR | Rajesh |
| 3 | meena.hr@novatech.com | Meena Sharma | NT-00003 | HR Director | HR Director | HR | BLR | Rajesh |
| 4 | kavita.hr@novatech.com | Kavita Desai | NT-00004 | HR Manager | HR Manager | HR | BLR | Meena |
| 5 | pooja.hr@novatech.com | Pooja Nair | NT-00005 | Employee | HR Executive | HR | BLR | Kavita |
| 6 | vikram.vpe@novatech.com | Vikram Singh | NT-00006 | Dept Manager | VP Engineering | Engineering | BLR | Sunita |
| 7 | arun.em@novatech.com | Arun Mehta | NT-00007 | Dept Manager | Eng Manager | Backend Eng | BLR | Vikram |
| 8 | deepak.tl@novatech.com | Deepak Verma | NT-00008 | Dept Manager | Tech Lead | Backend Eng | BLR | Arun |
| 9 | neha.dev@novatech.com | Neha Patel | NT-00009 | Employee | Sr. SWE | Backend Eng | BLR | Deepak |
| 10 | arjun.dev@novatech.com | Arjun Kumar | NT-00010 | Employee | SWE | Backend Eng | HYD | Deepak |
| 11 | priya.dev@novatech.com | Priya Iyer | NT-00011 | Employee | SWE | Backend Eng | BLR | Deepak |
| 12 | rahul.intern@novatech.com | Rahul Gupta | NT-00012 | Employee | Intern | Backend Eng | BLR | Deepak |
| 13 | anita.fe@novatech.com | Anita Rao | NT-00013 | Dept Manager | Tech Lead | Frontend Eng | HYD | Vikram |
| 14 | karan.fe@novatech.com | Karan Reddy | NT-00014 | Employee | Sr. SWE | Frontend Eng | HYD | Anita |
| 15 | divya.fe@novatech.com | Divya Menon | NT-00015 | Employee | SWE | Frontend Eng | HYD | Anita |
| 16 | ravi.qa@novatech.com | Ravi Shankar | NT-00016 | Dept Manager | QA Lead | QA | BLR | Vikram |
| 17 | megha.qa@novatech.com | Megha Joshi | NT-00017 | Employee | Sr. QA | QA | BLR | Ravi |
| 18 | sanjay.devops@novatech.com | Sanjay Mishra | NT-00018 | Dept Manager | Sr. DevOps | DevOps | BLR | Sunita |
| 19 | nisha.pm@novatech.com | Nisha Agarwal | NT-00019 | Dept Manager | Sr. PM | Product | MUM | Rajesh |
| 20 | amit.design@novatech.com | Amit Saxena | NT-00020 | Employee | UI/UX Designer | Product | MUM | Nisha |
| 21 | suresh.fin@novatech.com | Suresh Pillai | NT-00021 | Dept Manager | Finance Mgr | Finance | BLR | Rajesh |
| 22 | anjali.fin@novatech.com | Anjali Tiwari | NT-00022 | Employee | Finance Analyst | Finance | BLR | Suresh |

---

## Org Chart

```
Rajesh Kapoor (CEO) ─── BLR
├── Sunita Rajan (CTO) ─── BLR
│   ├── Vikram Singh (VP Engineering) ─── BLR
│   │   ├── Arun Mehta (EM, Backend) ─── BLR
│   │   │   └── Deepak Verma (TL, Backend) ─── BLR
│   │   │       ├── Neha Patel (Sr. SWE) ─── BLR
│   │   │       ├── Arjun Kumar (SWE) ─── HYD
│   │   │       ├── Priya Iyer (SWE) ─── BLR
│   │   │       └── Rahul Gupta (Intern) ─── BLR
│   │   ├── Anita Rao (TL, Frontend) ─── HYD
│   │   │   ├── Karan Reddy (Sr. SWE) ─── HYD
│   │   │   └── Divya Menon (SWE) ─── HYD
│   │   └── Ravi Shankar (QA Lead) ─── BLR
│   │       └── Megha Joshi (Sr. QA) ─── BLR
│   └── Sanjay Mishra (Sr. DevOps) ─── BLR
├── Meena Sharma (HR Director) ─── BLR
│   └── Kavita Desai (HR Manager) ─── BLR
│       └── Pooja Nair (HR Executive) ─── BLR
├── Nisha Agarwal (Sr. PM) ─── MUM
│   └── Amit Saxena (Designer) ─── MUM
└── Suresh Pillai (Finance Mgr) ─── BLR
    └── Anjali Tiwari (Finance Analyst) ─── BLR
```

---

## Pre-loaded Data

| Entity | Count | Detail |
|--------|-------|--------|
| Company | 1 | NovaTech Solutions Pvt Ltd |
| Locations | 3 | Bengaluru HQ, Hyderabad, Mumbai |
| Grades | 8 | G1 (Intern) → G8 (VP/CXO) |
| Designations | 23 | SWE Intern → CEO |
| Departments | 9 | 6 root + 3 sub (Backend, Frontend, Mobile under Engineering) |
| Employees | 22 | Full hierarchy, 3 locations |
| Shift | 1 | General 09:30-18:30, Sat-Sun off |
| Leave Types | 7 | CL=12, SL=7, EL=15, LOP, ML=182, PL=15, Comp Off |
| Leave Policies | 6 | One per type (except Comp Off) |
| Holiday Calendar | 1 | India 2026, 11 holidays |
| Workflows | 3 | Leave (2 steps), Regularization (1), Expense (2) |
| Attendance Records | 132 | 22 employees × 6 working days |
| Leave Requests | 4 | 1 pending, 1 at step 2, 1 approved, 1 rejected |
| Notifications | 8 | Spread across roles |
| Audit Logs | 7 | Company/dept/employee actions |
| Permissions | 100 | Across 20 resources |

---

## Pre-loaded Leave Requests

| Employee | Type | Days | Status | Approver Queue |
|----------|------|------|--------|---------------|
| Neha Patel | CL | 3 | Pending (Step 1) | → Deepak (TL) → Kavita (HR) |
| Arjun Kumar | SL | 2 | Pending (Step 2) | Deepak approved → → Kavita (HR) |
| Karan Reddy | EL | 3 | Approved | Past dates, fully done |
| Priya Iyer | CL | 1 | Rejected | Deepak rejected ("Sprint deadline") |

---

## Test Matrix by Role

### Test as: rajesh.ceo@novatech.com (Tenant Admin / CEO)

**Can access everything. Test these:**

| # | Test | Page | Expected |
|---|------|------|----------|
| 1 | Login | /login | Dashboard loads, full sidebar |
| 2 | All employees visible | /employees | 22 employees listed |
| 3 | All approvals | /approvals → All tab | 4 workflow instances |
| 4 | Organization settings | /settings/organization | Companies, Locations (3), Departments (9), Grades (8), Designations (23) |
| 5 | Leave config | /settings/leave-config | 7 leave types, 6 policies, 1 calendar with 11 holidays |
| 6 | Attendance config | /settings/attendance-config | 1 shift, 0 overtime rules |
| 7 | Roles | /settings/roles | 5 system + 0 custom roles |
| 8 | Audit logs | /settings/audit-logs | 7 entries |
| 9 | Workflows | /settings/workflows | 3 definitions |
| 10 | Create overtime rule | /settings/attendance-config | Create "Standard OT", threshold 1hr, 1.5x |
| 11 | Onboard new employee | /employees → Onboard | Fill form with password, verify employee can login |
| 12 | Promote Neha | /employees → Neha → Promote | Change to Tech Lead + G5 |

---

### Test as: deepak.tl@novatech.com (Tech Lead / Dept Manager)

**Backend team's immediate manager. Has approval duties.**

| # | Test | Expected |
|---|------|----------|
| 1 | Sidebar | Dashboard, My Profile, Attendance, Leaves, Approvals, Employees — NO Settings |
| 2 | My Profile | Shows Deepak Verma, NT-00008, Tech Lead, Backend Eng, reports to Arun |
| 3 | Notifications bell | 1 unread — Neha's leave pending |
| 4 | Approvals → Pending | 1 item: Neha's 3-day CL |
| 5 | Click Neha's request | Step timeline: Step 1 pending (you). Approve/Reject visible |
| 6 | Approve Neha's leave | Click Approve → Step 1 done, advances to Step 2 (Kavita HR) |
| 7 | Pending now empty | No more items in pending tab |
| 8 | My Requests tab | Empty (Deepak hasn't applied for leave) |
| 9 | Employees | Sees Backend team (self + 4 reports: Neha, Arjun, Priya, Rahul) |
| 10 | Attendance | 6 days of records, can clock in/out |
| 11 | Leaves → Apply | Apply for 1 day CL → goes to Arun (his manager) |

---

### Test as: kavita.hr@novatech.com (HR Manager)

**Second approver in leave chain. HR operations.**

| # | Test | Expected |
|---|------|----------|
| 1 | Sidebar | Has Settings: Leave Config (read/edit), Att Config (read), Users, Workflows (read) |
| 2 | Notifications | 1 unread — Arjun's SL at step 2 |
| 3 | Approvals → Pending | 1 item: Arjun's SL (Step 2, Deepak already approved Step 1) |
| 4 | Approve Arjun's SL | Fully approved → balance deducted, attendance marked on_leave |
| 5 | After Deepak approves Neha's (test above) | Neha's CL appears in Kavita's pending (Step 2) |
| 6 | Leave Config | Can view 7 types, edit types, but NOT create/delete |
| 7 | Holiday Calendar | Can view 11 holidays, edit, but NOT create new calendar |
| 8 | Users | Can see HR department users (dept scope) |

---

### Test as: neha.dev@novatech.com (Sr. Software Engineer / Employee)

**Regular employee. Tests self-service features.**

| # | Test | Expected |
|---|------|----------|
| 1 | Sidebar | Dashboard, My Profile, Attendance, Leaves, Approvals, Employees — NO Settings |
| 2 | My Profile | Neha Patel, NT-00009, Sr. SWE, Backend Eng, BLR, reports to Deepak |
| 3 | Leave balances | CL=12, SL=7, EL=15, LOP=0, PL=not shown (female, no PL) |
| 4 | Notifications | 1 — "Leave submitted, pending approval" |
| 5 | Approvals → My Requests | 1 pending CL (3 days). Cancel button visible. NO Pending tab |
| 6 | Attendance calendar | 6 green days (past week). Sat/Sun gray |
| 7 | Clock In | Click → clocked in. If after 09:45 → late badge |
| 8 | Clock Out | Click → shows total hours |
| 9 | Apply for SL | Select Sick Leave, 1 day, reason → submitted |
| 10 | Try CL overlap | Apply CL for same dates as pending → error "Overlapping request" |
| 11 | Try 20 days CL | → error "Insufficient balance" |
| 12 | Employees directory | Sees only herself (self scope) |

---

### Test as: anita.fe@novatech.com (Frontend TL / Dept Manager — Hyderabad)

**Tests cross-location team management.**

| # | Test | Expected |
|---|------|----------|
| 1 | Employees | Sees Frontend team: Karan + Divya (her reports) + herself |
| 2 | Approvals → Pending | Empty (no pending requests from her team in seed) |
| 3 | My Profile | Anita Rao, NT-00013, Tech Lead, Frontend Eng, HYD, reports to Vikram |
| 4 | Have Karan apply for leave | Login as karan.fe → apply CL → Anita gets notification + pending approval |

---

### Test as: priya.dev@novatech.com (SWE / Employee — rejected leave)

| # | Test | Expected |
|---|------|----------|
| 1 | Notifications | 1 — "Leave rejected. Reason: Sprint deadline this week" |
| 2 | Approvals → My Requests | 1 rejected CL |
| 3 | Leaves | Balance unchanged (rejection = no deduction) |

---

### Test as: arjun.dev@novatech.com (SWE / Employee — Hyderabad)

| # | Test | Expected |
|---|------|----------|
| 1 | Notifications | 1 — "Manager approved your SL. Awaiting HR" |
| 2 | Approvals → My Requests | 1 SL at step 2 (in_progress). Step 1 shows "Approved by Deepak" |
| 3 | My Profile | Arjun Kumar, NT-00010, SWE, Backend Eng, HYD, reports to Deepak |

---

### Test as: pooja.hr@novatech.com (HR Executive / Employee)

**Lowest-level HR. Tests minimal employee access.**

| # | Test | Expected |
|---|------|----------|
| 1 | Sidebar | Same as regular employee — NO settings, NO management pages |
| 2 | Employees | Sees only herself (employee:read:self) |
| 3 | Cannot access /settings/* | Blocked or redirect |

---

### Test as: meena.hr@novatech.com (HR Director)

| # | Test | Expected |
|---|------|----------|
| 1 | Sidebar | Settings: Organization (read/edit), Leave Config (full), Att Config (full), Users, Workflows, Audit Logs |
| 2 | Organization | Can read + edit, but NOT create/delete companies, depts |
| 3 | Employees | Sees all 22 (global scope) |
| 4 | Audit Logs | Can see all 7 entries with filters |
| 5 | Cannot see Roles page | Only Tenant Admin has role:read:global |

---

## End-to-End Flows to Execute

### Flow 1: Complete Leave Approval Chain

```
Step 1: Login as neha.dev@novatech.com
        → Verify pending CL in My Requests

Step 2: Login as deepak.tl@novatech.com
        → Approvals → Pending → Approve Neha's CL with comment
        → Verify: step advances to Step 2

Step 3: Login as kavita.hr@novatech.com
        → Approvals → Pending → Neha's CL now visible at Step 2
        → Approve with comment
        → Verify: workflow fully approved

Step 4: Login as neha.dev@novatech.com
        → Notification: "Leave approved"
        → Leave balance: CL reduced by 3 (was 12, now 9)
        → Attendance: leave dates show blue (on_leave)
```

### Flow 2: Clock In/Out + Late Detection

```
Step 1: Login as rahul.intern@novatech.com (or any employee)
Step 2: Go to Attendance
Step 3: Click Clock In (if after 09:45 → late badge shows)
Step 4: Wait a moment → Clock Out
Step 5: Verify: today shows green, total hours displayed
Step 6: Monthly summary: present count + 1
```

### Flow 3: Employee Onboarding

```
Step 1: Login as rajesh.ceo@novatech.com
Step 2: Employees → Onboard New Employee
Step 3: Fill: "Sneha Reddy", sneha@novatech.com, Backend Eng, SWE, G3, BLR
        Password: Welcome@123, Manager: Deepak Verma
Step 4: Submit → NT-00023 created
Step 5: Logout → Login as sneha@novatech.com / Welcome@123
Step 6: Verify: profile loads, leave balances initialized, can clock in
```

### Flow 4: Promote + Transfer

```
Step 1: Login as rajesh.ceo@novatech.com
Step 2: Employees → Neha Patel → Promote
        New designation: Tech Lead, New grade: G5, Effective: today
Step 3: Verify: Neha's card shows "Tech Lead", lifecycle history has "Promotion" event
Step 4: Employees → Arjun Kumar → Transfer
        New department: Frontend Eng, New location: HYD→BLR
Step 5: Verify: Arjun's department changed, lifecycle history has "Transfer" event
```

### Flow 5: Role Management

```
Step 1: Login as rajesh.ceo@novatech.com
Step 2: Settings → Roles → 5 system roles
Step 3: Click "HR Director" → see 57 permissions (read-only, system role)
Step 4: Create custom role "Report Viewer" → select report:read + report:export
Step 5: Employees → Anjali Tiwari → Roles tab → assign "Report Viewer"
Step 6: Login as anjali.fin@novatech.com → verify she now has report permissions
```

### Flow 6: Attendance Regularization

```
Step 1: Login as neha.dev@novatech.com
Step 2: Attendance → find a day showing absent/missing punch
Step 3: Request regularization: corrected times + reason
Step 4: Login as deepak.tl@novatech.com
Step 5: Approvals → Pending → Regularization request → Approve
Step 6: Login as neha.dev@novatech.com → day now shows "regularized" (green)
```

### Flow 7: Cross-Location Verification

```
Step 1: Login as anita.fe@novatech.com (Hyderabad)
Step 2: Employees → sees only HYD Frontend team
Step 3: Login as arun.em@novatech.com (Bengaluru)
Step 4: Employees → sees only BLR Backend team
Step 5: Login as vikram.vpe@novatech.com (VP)
Step 6: Employees → sees all Engineering (Backend + Frontend + QA)
Step 7: Login as rajesh.ceo@novatech.com
Step 8: Employees → sees ALL 22 employees across all locations
```

---

## Quick Re-seed

```bash
docker compose exec db psql -U gamma_kye -d postgres -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'gamma_kye_backend_development' AND pid != pg_backend_pid();"
docker compose restart web
sleep 3
docker compose exec web rails db:drop db:create db:migrate db:seed
```
