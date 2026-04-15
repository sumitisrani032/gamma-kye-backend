What's Implemented
1. Multi-tenant Auth (login, register, workspace discovery)
What	How to verify
Workspace finder	Go to lvh.me:5173/login — type acme, it should redirect to acme.lvh.me:5173/login
Login	On acme.lvh.me:5173/login — enter admin@acme.com / password123
Register tenant	Go to lvh.me:5173/register — fill company details + admin account
Register user	Go to acme.lvh.me:5173/register — fill user account on existing tenant
Token refresh	Access token auto-refreshes on 401 via the API client
2. RBAC Permission System
What	How to verify
Permission-gated sidebar	Login as employee1@acme.com — should see Dashboard, Approvals, Employees, Leaves, Attendance, Payroll only. Login as admin@acme.com — should see everything including Workflows, Audit Logs, Roles, Settings
<Can> component	Workflow Settings and Audit Logs pages show a "no permission" alert for unauthorized users
Auth context exposes can(), canWithScope(), canAccessModule()	Used throughout for conditional rendering
3. Notifications
What	How to verify
Bell icon with unread badge	Visible in top-right of every authenticated page. Login as manager@acme.com — should show badge with unread count
Notification dropdown	Click the bell — shows list with type badges, timestamps, read/unread indicators
Mark as read	Click a notification — marks it read, badge count decreases
Mark all as read	Click "Mark all as read" in the dropdown header
Polling	Notifications auto-refresh every 30 seconds
Deep linking	Clicking a notification with reference_type: WorkflowInstance navigates to /approvals/:id
4. Approvals (Workflow Instances)
What	How to verify
My Requests tab	Login as employee1@acme.com → Approvals page — sees her leave request (in_progress) and expense (rejected)
Pending Approvals tab	Login as manager@acme.com → Approvals — sees Neha's leave request needing approval
All tab	Login as admin@acme.com → Approvals — sees all 4 workflow instances
Tab visibility	Employee sees only "My Requests". Manager/HR sees "My Requests" + "Pending Approvals". Admin sees all three
Detail view	Click any approval → shows step timeline with status dots, approver names, comments
Approve/Reject buttons	Only visible to the assigned approver of the current pending step (e.g., Vikram on step 1)
Cancel button	Only visible to the initiator (Neha on her own request) or admin
Approve action	Login as manager@acme.com → Pending Approvals → click Neha's leave → Approve with comment → status updates, step advances
Reject action	Login as hr.manager@acme.com → Pending Approvals → Reject with comment → workflow becomes "rejected"
5. Workflow Definitions (Admin Settings)
What	How to verify
List page	Login as admin@acme.com → Workflows in sidebar → sees 3 definitions (Leave Approval, Expense Approval, Asset Request) with active/inactive badges and step counts
Create new	Click "New Workflow" → fill name, entity type, add steps with approver type + reject action → submit
Edit existing	Click "Edit" on a definition → form pre-fills, modify and save
Step reorder	Use up/down arrows to reorder steps
Approver value	Select "Specific User" as approver type → User ID input appears
Delete	Click "Delete" on a definition → confirms and removes
Permission gate	Login as employee1@acme.com → navigate to /settings/workflows → sees "no permission" alert
6. Audit Logs (Admin Settings)
What	How to verify
Table view	Login as admin@acme.com → Audit Logs in sidebar → sees 8 log entries with user, action badge (create/update/delete colored), resource type, changes diff
Filters	Filter by resource type (User, Tenant, etc.), action (create/update/delete), date range
Changes diff	Update actions show old → new values inline (strikethrough red → green)
Pagination	If >25 entries, Previous/Next buttons appear
Permission gate	Login as employee1@acme.com → /settings/audit-logs → sees "no permission" alert
7. File Attachments (Reusable component)
What	How to verify
Not yet wired to a page	This is a reusable component/hook for future use by employee documents, expense receipts, etc.
To test the service directly	Import useAttachments in any component, call addAttachment(file, s3Key)
8. Shared Layout
What	How to verify
TopBar with notification bell	Every authenticated page (dashboard, approvals, approval detail, workflow settings, audit logs) has the same top bar with title + description + notification bell
TenantSidebar	All pages share the same sidebar with permission-gated nav items
StatusBadge	Color-coded badges: pending=yellow, in_progress=blue, approved=green, rejected=red, cancelled=gray
Quick Test Script (5 minutes)

1. Start backend:    docker compose up
2. Start frontend:   npm run dev
3. Open:             http://acme.lvh.me:5173/login

4. Login as admin@acme.com / password123
   ✓ Dashboard loads with bell icon, full sidebar
   ✓ Click bell → notifications dropdown
   ✓ Click Approvals → 3 tabs (My Requests, Pending, All)
   ✓ Click Workflows → 3 definitions listed
   ✓ Click Audit Logs → 8 entries with filters

5. Login as manager@acme.com / password123
   ✓ Sidebar: no Workflows, no Audit Logs, no Roles, no Settings
   ✓ Approvals → 2 tabs (My Requests, Pending)
   ✓ Pending tab → Neha's leave request
   ✓ Click it → Approve button visible, Cancel hidden

6. Login as employee1@acme.com / password123
   ✓ Sidebar: no Workflows, no Audit Logs
   ✓ Approvals → 1 tab (My Requests only)
   ✓ Click leave request → Cancel visible, Approve/Reject hidden