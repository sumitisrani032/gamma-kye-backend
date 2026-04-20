puts "=" * 70
puts "  GAMMA KYE — IT COMPANY SEED DATA (Aggressive Testing)"
puts "  Company: NovaTech Solutions | Subdomain: novatech"
puts "  All users password: password123"
puts "=" * 70

# ─── 1. Permissions ────────────────────────────────────────
puts "\n--- Seeding permissions ---"
RbacSeedService.seed_permissions!
puts "  ✓ #{Permission.count} permissions"

# ─── 2. Tenant ──────────────────────────────────────────────
puts "\n--- Seeding tenant ---"
tenant = Tenant.find_or_initialize_by(subdomain: "novatech")
tenant.assign_attributes(
  name: "NovaTech Solutions",
  domain: "novatech.hrms.com",
  status: "trial",
  plan: "enterprise",
  settings: {
    timezone: "Asia/Kolkata", locale: "en", currency: "INR", date_format: "DD/MM/YYYY", financial_year_start: "April",
    employee_number_format: "NT-XXXXX",
    wfh_enabled: true
  }
)
tenant.save!
Current.tenant = tenant
RbacSeedService.create_default_roles!(tenant)
puts "  ✓ Tenant: #{tenant.name} (#{tenant.subdomain}) — #{tenant.status}/#{tenant.plan}"

# ─── 3. Company ─────────────────────────────────────────────
puts "\n--- Seeding company ---"
company = Company.find_or_create_by!(tenant: tenant, name: "NovaTech Solutions") do |c|
  c.legal_name = "NovaTech Solutions Private Limited"
  c.registration_number = "U72200KA2023PTC198765"
  c.tax_id = "29AANTN4321K1ZP"
  c.incorporation_date = Date.new(2023, 6, 15)
  c.address = "Tower B, 12th Floor, Prestige Tech Park"
  c.city = "Bengaluru"
  c.state = "Karnataka"
  c.country = "India"
  c.pincode = "560103"
  c.phone = "+91-80-4567-8900"
  c.email = "info@novatech.com"
  c.website = "https://novatech.com"
  c.is_primary = true
end
puts "  ✓ #{company.name}"

# ─── 4. Locations ───────────────────────────────────────────
puts "\n--- Seeding locations ---"
locations = {}
[
  { name: "Bengaluru HQ", code: "BLR", city: "Bengaluru", state: "Karnataka", pincode: "560103", is_headquarters: true },
  { name: "Hyderabad Office", code: "HYD", city: "Hyderabad", state: "Telangana", pincode: "500081", is_headquarters: false },
  { name: "Mumbai Office", code: "MUM", city: "Mumbai", state: "Maharashtra", pincode: "400076", is_headquarters: false }
].each do |data|
  loc = Location.find_or_create_by!(tenant: tenant, name: data[:name]) do |l|
    l.assign_attributes(data.merge(country: "India", timezone: "Asia/Kolkata"))
  end
  locations[data[:code]] = loc
end
puts "  ✓ #{locations.size} locations"

# ─── 5. Grades ──────────────────────────────────────────────
puts "\n--- Seeding grades ---"
grades = {}
[
  { name: "G1 - Intern/Trainee", code: "G1", rank: 1, description: "Freshers and interns" },
  { name: "G2 - Junior Engineer", code: "G2", rank: 2, description: "0-2 years experience" },
  { name: "G3 - Engineer", code: "G3", rank: 3, description: "2-4 years experience" },
  { name: "G4 - Senior Engineer", code: "G4", rank: 4, description: "4-7 years experience" },
  { name: "G5 - Lead", code: "G5", rank: 5, description: "7-10 years, team leads" },
  { name: "G6 - Manager", code: "G6", rank: 6, description: "10+ years, people managers" },
  { name: "G7 - Sr. Manager/Director", code: "G7", rank: 7, description: "Directors and Sr. Managers" },
  { name: "G8 - VP/CXO", code: "G8", rank: 8, description: "VP and C-suite" }
].each do |data|
  g = Grade.find_or_create_by!(tenant: tenant, name: data[:name]) { |gr| gr.assign_attributes(data) }
  grades[data[:code]] = g
end
puts "  ✓ #{grades.size} grades"

# ─── 6. Designations ───────────────────────────────────────
puts "\n--- Seeding designations ---"
designations = {}
[
  { name: "Software Engineer Intern", code: "SWE-INT", level: 1 },
  { name: "Software Engineer", code: "SWE", level: 2 },
  { name: "Senior Software Engineer", code: "SR-SWE", level: 3 },
  { name: "Tech Lead", code: "TL", level: 4 },
  { name: "Engineering Manager", code: "EM", level: 5 },
  { name: "Sr. Engineering Manager", code: "SEM", level: 6 },
  { name: "Director of Engineering", code: "DOE", level: 7 },
  { name: "QA Engineer", code: "QA", level: 2 },
  { name: "Senior QA Engineer", code: "SR-QA", level: 3 },
  { name: "QA Lead", code: "QA-LEAD", level: 4 },
  { name: "DevOps Engineer", code: "DEVOPS", level: 3 },
  { name: "Sr. DevOps Engineer", code: "SR-DEVOPS", level: 4 },
  { name: "Product Manager", code: "PM", level: 4 },
  { name: "Senior Product Manager", code: "SR-PM", level: 5 },
  { name: "UI/UX Designer", code: "DESIGN", level: 3 },
  { name: "HR Executive", code: "HR-EXEC", level: 2 },
  { name: "HR Manager", code: "HRM", level: 4 },
  { name: "HR Director", code: "HRD", level: 6 },
  { name: "Finance Analyst", code: "FIN", level: 3 },
  { name: "Finance Manager", code: "FIN-MGR", level: 5 },
  { name: "CEO", code: "CEO", level: 8 },
  { name: "CTO", code: "CTO", level: 8 },
  { name: "VP of Engineering", code: "VPE", level: 7 }
].each do |data|
  d = Designation.find_or_create_by!(tenant: tenant, name: data[:name]) { |des| des.assign_attributes(data) }
  designations[data[:code]] = d
end
puts "  ✓ #{designations.size} designations"

# ─── 7. Departments ─────────────────────────────────────────
puts "\n--- Seeding departments ---"
depts = {}

# Root departments
[
  { name: "Engineering", code: "ENG" },
  { name: "Product", code: "PROD" },
  { name: "Human Resources", code: "HR" },
  { name: "Finance & Admin", code: "FIN" },
  { name: "Quality Assurance", code: "QA" },
  { name: "DevOps & Infrastructure", code: "DEVOPS" }
].each do |data|
  d = Department.find_or_create_by!(tenant: tenant, company: company, name: data[:name]) { |dep| dep.code = data[:code] }
  depts[data[:code]] = d
end

# Sub-departments under Engineering
[
  { name: "Backend Engineering", code: "ENG-BE", parent: "ENG" },
  { name: "Frontend Engineering", code: "ENG-FE", parent: "ENG" },
  { name: "Mobile Engineering", code: "ENG-MOB", parent: "ENG" }
].each do |data|
  d = Department.find_or_create_by!(tenant: tenant, company: company, name: data[:name]) do |dep|
    dep.code = data[:code]
    dep.parent_department = depts[data[:parent]]
  end
  depts[data[:code]] = d
end
puts "  ✓ #{depts.size} departments (#{depts.values.count { |d| d.parent_department_id.nil? }} root + #{depts.values.count { |d| d.parent_department_id.present? }} sub)"

# ─── 8. Shift ───────────────────────────────────────────────
puts "\n--- Seeding shifts ---"
general_shift = Shift.find_or_create_by!(tenant: tenant, name: "General Shift") do |s|
  s.code = "GEN"
  s.start_time = "09:30"
  s.end_time = "18:30"
  s.grace_minutes = 15
  s.full_day_hours = 8.0
  s.half_day_hours = 4.0
  s.weekly_offs = [ "saturday", "sunday" ]
  s.is_default = true
end
puts "  ✓ #{general_shift.name} (#{general_shift.start_time.strftime('%H:%M')}-#{general_shift.end_time.strftime('%H:%M')})"

# ─── 9. Employees ───────────────────────────────────────────
puts "\n--- Seeding employees ---"

people = [
  # C-Suite
  { email: "rajesh.ceo@novatech.com",     first: "Rajesh",    last: "Kapoor",      role: "Tenant Admin",       dept: "ENG",     desig: "CEO",       grade: "G8", loc: "BLR", doj: "2023-06-15", manager: nil },
  { email: "sunita.cto@novatech.com",     first: "Sunita",    last: "Rajan",       role: "Tenant Admin",       dept: "ENG",     desig: "CTO",       grade: "G8", loc: "BLR", doj: "2023-07-01", manager: "rajesh.ceo@novatech.com" },

  # HR Department
  { email: "meena.hr@novatech.com",       first: "Meena",     last: "Sharma",      role: "HR Director",        dept: "HR",      desig: "HRD",       grade: "G7", loc: "BLR", doj: "2023-08-01", manager: "rajesh.ceo@novatech.com" },
  { email: "kavita.hr@novatech.com",      first: "Kavita",    last: "Desai",       role: "HR Manager",         dept: "HR",      desig: "HRM",       grade: "G5", loc: "BLR", doj: "2024-01-15", manager: "meena.hr@novatech.com" },
  { email: "pooja.hr@novatech.com",       first: "Pooja",     last: "Nair",        role: "Employee",           dept: "HR",      desig: "HR-EXEC",   grade: "G2", loc: "BLR", doj: "2024-06-01", manager: "kavita.hr@novatech.com" },

  # Engineering Leadership
  { email: "vikram.vpe@novatech.com",     first: "Vikram",    last: "Singh",       role: "Department Manager", dept: "ENG",     desig: "VPE",       grade: "G7", loc: "BLR", doj: "2023-09-01", manager: "sunita.cto@novatech.com" },

  # Backend Engineering
  { email: "arun.em@novatech.com",        first: "Arun",      last: "Mehta",       role: "Department Manager", dept: "ENG-BE",  desig: "EM",        grade: "G6", loc: "BLR", doj: "2023-10-01", manager: "vikram.vpe@novatech.com" },
  { email: "deepak.tl@novatech.com",      first: "Deepak",    last: "Verma",       role: "Department Manager", dept: "ENG-BE",  desig: "TL",        grade: "G5", loc: "BLR", doj: "2024-01-10", manager: "arun.em@novatech.com" },
  { email: "neha.dev@novatech.com",       first: "Neha",      last: "Patel",       role: "Employee",           dept: "ENG-BE",  desig: "SR-SWE",    grade: "G4", loc: "BLR", doj: "2024-03-15", manager: "deepak.tl@novatech.com" },
  { email: "arjun.dev@novatech.com",      first: "Arjun",     last: "Kumar",       role: "Employee",           dept: "ENG-BE",  desig: "SWE",       grade: "G3", loc: "HYD", doj: "2024-07-01", manager: "deepak.tl@novatech.com" },
  { email: "priya.dev@novatech.com",      first: "Priya",     last: "Iyer",        role: "Employee",           dept: "ENG-BE",  desig: "SWE",       grade: "G2", loc: "BLR", doj: "2025-01-15", manager: "deepak.tl@novatech.com" },
  { email: "rahul.intern@novatech.com",   first: "Rahul",     last: "Gupta",       role: "Employee",           dept: "ENG-BE",  desig: "SWE-INT",   grade: "G1", loc: "BLR", doj: "2026-03-01", manager: "deepak.tl@novatech.com" },

  # Frontend Engineering
  { email: "anita.fe@novatech.com",       first: "Anita",     last: "Rao",         role: "Department Manager", dept: "ENG-FE",  desig: "TL",        grade: "G5", loc: "HYD", doj: "2024-02-01", manager: "vikram.vpe@novatech.com" },
  { email: "karan.fe@novatech.com",       first: "Karan",     last: "Reddy",       role: "Employee",           dept: "ENG-FE",  desig: "SR-SWE",    grade: "G4", loc: "HYD", doj: "2024-05-01", manager: "anita.fe@novatech.com" },
  { email: "divya.fe@novatech.com",       first: "Divya",     last: "Menon",       role: "Employee",           dept: "ENG-FE",  desig: "SWE",       grade: "G3", loc: "HYD", doj: "2025-02-01", manager: "anita.fe@novatech.com" },

  # QA
  { email: "ravi.qa@novatech.com",        first: "Ravi",      last: "Shankar",     role: "Department Manager", dept: "QA",      desig: "QA-LEAD",   grade: "G5", loc: "BLR", doj: "2024-03-01", manager: "vikram.vpe@novatech.com" },
  { email: "megha.qa@novatech.com",       first: "Megha",     last: "Joshi",       role: "Employee",           dept: "QA",      desig: "SR-QA",     grade: "G3", loc: "BLR", doj: "2024-08-01", manager: "ravi.qa@novatech.com" },

  # DevOps
  { email: "sanjay.devops@novatech.com",  first: "Sanjay",    last: "Mishra",      role: "Department Manager", dept: "DEVOPS",  desig: "SR-DEVOPS", grade: "G5", loc: "BLR", doj: "2024-04-01", manager: "sunita.cto@novatech.com" },

  # Product
  { email: "nisha.pm@novatech.com",       first: "Nisha",     last: "Agarwal",     role: "Department Manager", dept: "PROD",    desig: "SR-PM",     grade: "G5", loc: "MUM", doj: "2024-02-15", manager: "rajesh.ceo@novatech.com" },
  { email: "amit.design@novatech.com",    first: "Amit",      last: "Saxena",      role: "Employee",           dept: "PROD",    desig: "DESIGN",    grade: "G3", loc: "MUM", doj: "2024-09-01", manager: "nisha.pm@novatech.com" },

  # Finance
  { email: "suresh.fin@novatech.com",     first: "Suresh",    last: "Pillai",      role: "Department Manager", dept: "FIN",     desig: "FIN-MGR",   grade: "G5", loc: "BLR", doj: "2024-01-01", manager: "rajesh.ceo@novatech.com" },
  { email: "anjali.fin@novatech.com",     first: "Anjali",    last: "Tiwari",      role: "Employee",           dept: "FIN",     desig: "FIN",       grade: "G3", loc: "BLR", doj: "2024-10-01", manager: "suresh.fin@novatech.com" }
]

created = {}
emp_counter = 0

people.each do |data|
  user = User.find_or_initialize_by(email: data[:email], tenant: tenant)
  user.assign_attributes(first_name: data[:first], last_name: data[:last], password: "password123", password_confirmation: "password123", status: "active")
  user.save!
  RbacSeedService.assign_role!(user, data[:role])
  RbacSeedService.assign_role!(user, "Employee") if data[:role] != "Employee"

  emp = Employee.find_or_initialize_by(user: user, tenant: tenant)
  unless emp.persisted?
    emp_counter += 1
    emp.assign_attributes(
      company: company,
      department: depts[data[:dept]],
      designation: designations[data[:desig]],
      grade: grades[data[:grade]],
      location: locations[data[:loc]],
      first_name: data[:first],
      last_name: data[:last],
      email_official: data[:email],
      date_of_joining: Date.parse(data[:doj]),
      employment_type: "full_time",
      employment_status: "active",
      employee_number: format("NT-%05d", emp_counter),
      onboarding_status: "active"
    )
    emp.save!
    ShiftAssignment.find_or_create_by!(tenant: tenant, employee: emp, shift: general_shift, effective_from: emp.date_of_joining)
  end

  created[data[:email]] = { user: user, employee: emp, data: data }
  puts "  ✓ #{emp.employee_number} #{user.full_name.ljust(20)} #{data[:desig].ljust(10)} #{depts[data[:dept]].name}"
end

# Set reporting managers (second pass — all employees exist now)
people.each do |data|
  next unless data[:manager]
  emp = created[data[:email]][:employee]
  mgr = created[data[:manager]][:employee]
  emp.update!(reporting_manager: mgr) if emp.reporting_manager_id != mgr.id
end

# Set department heads
{
  "ENG" => "vikram.vpe@novatech.com",
  "ENG-BE" => "arun.em@novatech.com",
  "ENG-FE" => "anita.fe@novatech.com",
  "HR" => "meena.hr@novatech.com",
  "QA" => "ravi.qa@novatech.com",
  "DEVOPS" => "sanjay.devops@novatech.com",
  "PROD" => "nisha.pm@novatech.com",
  "FIN" => "suresh.fin@novatech.com"
}.each do |dept_code, email|
  depts[dept_code].update!(head_employee: created[email][:employee])
end
puts "  ✓ Reporting hierarchy + department heads set"

# ─── 10. Leave Types & Policies ─────────────────────────────
puts "\n--- Seeding leave config ---"

leave_data = [
  { name: "Casual Leave",     code: "CL",  paid: true,  cf: false, color: "#3B82F6", quota: 12 },
  { name: "Sick Leave",       code: "SL",  paid: true,  cf: false, color: "#EF4444", quota: 7,  attachment: true },
  { name: "Earned Leave",     code: "EL",  paid: true,  cf: true,  color: "#10B981", quota: 15, max_cf: 10, encash: true },
  { name: "Loss of Pay",      code: "LOP", paid: false, cf: false, color: "#6B7280", quota: 0,  negative: true, max_neg: 30 },
  { name: "Maternity Leave",  code: "ML",  paid: true,  cf: false, color: "#EC4899", quota: 182, gender: "female", max_consec: 182 },
  { name: "Paternity Leave",  code: "PL",  paid: true,  cf: false, color: "#8B5CF6", quota: 15, gender: "male", max_consec: 15 },
  { name: "Comp Off",         code: "CO",  paid: true,  cf: false, color: "#F59E0B", quota: 0 }
]

leave_data.each do |d|
  lt = LeaveType.find_or_create_by!(tenant: tenant, code: d[:code]) do |t|
    t.name = d[:name]; t.is_paid = d[:paid]; t.is_carry_forward = d[:cf]
    t.max_carry_forward_days = d[:max_cf] || 0; t.is_encashable = d.fetch(:encash, false)
    t.is_negative_balance_allowed = d.fetch(:negative, false); t.max_negative_days = d[:max_neg] || 0
    t.requires_attachment = d.fetch(:attachment, false); t.gender_applicable = d[:gender]
    t.max_consecutive_days = d[:max_consec]; t.color_code = d[:color]
  end
  next if d[:quota] == 0 && d[:code] != "LOP"
  LeavePolicy.find_or_create_by!(tenant: tenant, leave_type: lt, name: "#{lt.name} - Default") do |p|
    p.effective_from = Date.new(2025, 1, 1); p.accrual_type = "annual"
    p.annual_quota = d[:quota]; p.prorate_on_joining = true; p.applicable_to = "all"
    p.requires_approval = true
  end
end
puts "  ✓ #{LeaveType.where(tenant: tenant).count} leave types, #{LeavePolicy.where(tenant: tenant).count} policies"

# Initialize leave balances
year = Date.current.year
Employee.where(tenant: tenant).each do |emp|
  LeaveType.active.where(tenant: tenant).each do |lt|
    policy = LeavePolicy.active.where(leave_type: lt, tenant: tenant).first
    next unless policy
    next if lt.gender_applicable.present? && emp.gender != lt.gender_applicable
    entitled = LeaveBalanceCalculator.calculate_entitlement(employee: emp, policy: policy, year: year)
    LeaveBalance.find_or_create_by!(tenant: tenant, employee: emp, leave_type: lt, year: year) do |b|
      b.entitled = entitled; b.accrued = entitled; b.balance = entitled
    end
  end
end
puts "  ✓ Leave balances initialized for #{year}"

# ─── 11. Holiday Calendar ───────────────────────────────────
puts "\n--- Seeding holidays ---"
cal = HolidayCalendar.find_or_create_by!(tenant: tenant, year: year, location: nil) do |c|
  c.name = "India National Holidays #{year}"
end

Holiday.where(tenant: tenant, holiday_calendar: cal).destroy_all
[
  { name: "Republic Day",       date: "#{year}-01-26" },
  { name: "Holi",               date: "#{year}-03-14" },
  { name: "Good Friday",        date: "#{year}-04-03", type: "optional" },
  { name: "Eid ul-Fitr",        date: "#{year}-03-31", type: "optional" },
  { name: "May Day",            date: "#{year}-05-01" },
  { name: "Independence Day",   date: "#{year}-08-15" },
  { name: "Ganesh Chaturthi",   date: "#{year}-08-27", type: "optional" },
  { name: "Gandhi Jayanti",     date: "#{year}-10-02" },
  { name: "Dussehra",           date: "#{year}-10-02" },
  { name: "Diwali",             date: "#{year}-10-20" },
  { name: "Diwali (Day 2)",     date: "#{year}-10-21" },
  { name: "Christmas",          date: "#{year}-12-25" }
].each do |h|
  Holiday.find_or_create_by!(tenant: tenant, holiday_calendar: cal, date: h[:date]) do |hol|
    hol.name = h[:name]; hol.holiday_type = h.fetch(:type, "mandatory")
  end
end
puts "  ✓ #{cal.holidays.count} holidays"

# ─── 12. Workflow Definitions ───────────────────────────────
puts "\n--- Seeding workflows ---"

leave_wf = WorkflowDefinition.find_or_create_by!(tenant: tenant, entity_type: "leave_request") do |wf|
  wf.name = "Leave Approval"; wf.is_active = true
end
if leave_wf.workflow_steps.empty?
  leave_wf.workflow_steps.create!(step_order: 1, approver_type: "reporting_manager", action_on_reject: "terminate")
  leave_wf.workflow_steps.create!(step_order: 2, approver_type: "role:HR Manager", action_on_reject: "terminate", auto_escalation_hours: 48)
end

reg_wf = WorkflowDefinition.find_or_create_by!(tenant: tenant, entity_type: "attendance_regularization") do |wf|
  wf.name = "Attendance Regularization"; wf.is_active = true
end
if reg_wf.workflow_steps.empty?
  reg_wf.workflow_steps.create!(step_order: 1, approver_type: "reporting_manager", action_on_reject: "terminate")
end

expense_wf = WorkflowDefinition.find_or_create_by!(tenant: tenant, entity_type: "expense_claim") do |wf|
  wf.name = "Expense Approval"; wf.is_active = true
end
if expense_wf.workflow_steps.empty?
  expense_wf.workflow_steps.create!(step_order: 1, approver_type: "reporting_manager", action_on_reject: "terminate")
  expense_wf.workflow_steps.create!(step_order: 2, approver_type: "role:HR Director", action_on_reject: "send_back")
end

wfh_wf = WorkflowDefinition.find_or_create_by!(tenant: tenant, entity_type: "wfh_request") do |wf|
  wf.name = "WFH Request Approval"; wf.is_active = true
end
if wfh_wf.workflow_steps.empty?
  wfh_wf.workflow_steps.create!(step_order: 1, approver_type: "reporting_manager", action_on_reject: "terminate")
end

puts "  ✓ #{WorkflowDefinition.where(tenant: tenant).count} workflows"

# ─── 12b. WFH Policies (department-level) ────────────────
puts "\n--- Seeding WFH policies ---"
WfhPolicy.where(tenant: tenant).destroy_all

# Default policy for ALL employees
WfhPolicy.create!(tenant: tenant, name: "Default WFH Policy", description: "Organization-wide default",
  requires_approval: true, max_wfh_per_month: 4, min_days_advance: 0,
  allowed_on_probation: false, allowed_days: [],
  applicable_to: "all", applicable_ids: [], priority: 0,
  effective_from: Date.new(2025, 1, 1))

# Engineering gets more WFH (dept-specific, higher priority)
WfhPolicy.create!(tenant: tenant, name: "Engineering WFH Policy", description: "Flexible WFH for engineering teams",
  requires_approval: true, max_wfh_per_month: 10, min_days_advance: 0,
  allowed_on_probation: false, allowed_days: [],
  applicable_to: "department", applicable_ids: [ depts["ENG-BE"].id, depts["ENG-FE"].id, depts["DEVOPS"].id ],
  priority: 10, effective_from: Date.new(2025, 1, 1))

# Finance — restricted (Mon/Fri only, 2/month)
WfhPolicy.create!(tenant: tenant, name: "Finance WFH Policy", description: "Restricted WFH for finance",
  requires_approval: true, max_wfh_per_month: 2, min_days_advance: 1,
  allowed_on_probation: false, allowed_days: %w[monday friday],
  applicable_to: "department", applicable_ids: [ depts["FIN"].id ],
  priority: 10, effective_from: Date.new(2025, 1, 1))

puts "  ✓ #{WfhPolicy.where(tenant: tenant).count} WFH policies (default + dept-level)"

# ─── 13. Attendance Records with Sessions (last 7 working days) ──
puts "\n--- Seeding attendance ---"
AttendanceSession.joins(:attendance_record).where(attendance_records: { tenant_id: tenant.id }).destroy_all
AttendanceRecord.where(tenant: tenant).destroy_all

active_employees = Employee.where(tenant: tenant, employment_status: "active")
working_days = (1..10).map { |i| Date.current - i }.reject { |d| d.saturday? || d.sunday? }.first(7)

active_employees.each do |emp|
  working_days.each do |date|
    morning_in = date.to_time.change(hour: 9, min: 20 + rand(20))
    morning_out = date.to_time.change(hour: 13, min: rand(15))
    afternoon_in = date.to_time.change(hour: 13, min: 30 + rand(30))
    afternoon_out = date.to_time.change(hour: 18, min: 15 + rand(30))

    session1_hours = ((morning_out - morning_in) / 3600.0).round(2)
    session2_hours = ((afternoon_out - afternoon_in) / 3600.0).round(2)
    effective = (session1_hours + session2_hours).round(2)
    gross = ((afternoon_out - morning_in) / 3600.0).round(2)

    record = AttendanceRecord.create!(
      tenant: tenant, employee: emp, shift: general_shift, date: date,
      clock_in: morning_in, clock_out: afternoon_out,
      total_hours: gross, effective_hours: effective,
      status: "present", source: "web",
      is_late: morning_in.min > 45, late_minutes: [ morning_in.min - 45, 0 ].max
    )

    # Morning session
    AttendanceSession.create!(
      tenant: tenant, attendance_record: record, employee: emp,
      clock_in: morning_in, clock_out: morning_out, hours: session1_hours,
      source: "web", session_number: 1
    )

    # Afternoon session
    AttendanceSession.create!(
      tenant: tenant, attendance_record: record, employee: emp,
      clock_in: afternoon_in, clock_out: afternoon_out, hours: session2_hours,
      source: "web", session_number: 2
    )
  end
end
puts "  ✓ #{AttendanceRecord.where(tenant: tenant).count} records, #{AttendanceSession.joins(:attendance_record).where(attendance_records: { tenant_id: tenant.id }).count} sessions (2 per day)"

# ─── 14. Leave Requests ────────────────────────────────────
puts "\n--- Seeding leave requests ---"
WfhRequest.where(tenant: tenant).destroy_all
LeaveRequest.where(tenant: tenant).destroy_all
WorkflowStepInstance.joins(:workflow_instance).where(workflow_instances: { tenant_id: tenant.id }).destroy_all
WorkflowInstance.where(tenant: tenant).destroy_all

cl = LeaveType.find_by!(tenant: tenant, code: "CL")
sl = LeaveType.find_by!(tenant: tenant, code: "SL")
el = LeaveType.find_by!(tenant: tenant, code: "EL")

neha = created["neha.dev@novatech.com"][:employee]
arjun = created["arjun.dev@novatech.com"][:employee]
priya = created["priya.dev@novatech.com"][:employee]
karan = created["karan.fe@novatech.com"][:employee]
deepak = created["deepak.tl@novatech.com"][:employee]
anita = created["anita.fe@novatech.com"][:employee]
kavita = created["kavita.hr@novatech.com"][:employee]

# 1. Neha: CL pending (step 1 with Tech Lead Deepak)
lr1 = LeaveRequest.create!(tenant: tenant, employee: neha, leave_type: cl,
  start_date: Date.current + 5, end_date: Date.current + 7, number_of_days: 3,
  reason: "Sister's wedding", status: "pending")
wi1 = WorkflowInstance.create!(workflow_definition: leave_wf, tenant: tenant,
  entity_type: "leave_request", entity_id: lr1.id, initiated_by: neha.user,
  current_step_order: 1, status: "in_progress")
WorkflowStepInstance.create!(workflow_instance: wi1,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 1),
  assigned_to: deepak.user, status: "pending")
lr1.update!(workflow_instance: wi1)
puts "  ✓ Neha: 3d CL pending → Deepak (Tech Lead)"

# 2. Arjun: SL at step 2 (Deepak approved, pending with HR Kavita)
lr2 = LeaveRequest.create!(tenant: tenant, employee: arjun, leave_type: sl,
  start_date: Date.current + 3, end_date: Date.current + 4, number_of_days: 2,
  reason: "Doctor appointment", status: "pending")
wi2 = WorkflowInstance.create!(workflow_definition: leave_wf, tenant: tenant,
  entity_type: "leave_request", entity_id: lr2.id, initiated_by: arjun.user,
  current_step_order: 2, status: "in_progress")
WorkflowStepInstance.create!(workflow_instance: wi2,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 1),
  assigned_to: deepak.user, status: "approved", comments: "Take care", acted_at: 1.day.ago)
WorkflowStepInstance.create!(workflow_instance: wi2,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 2),
  assigned_to: kavita.user, status: "pending")
lr2.update!(workflow_instance: wi2)
puts "  ✓ Arjun: 2d SL step1=approved → pending with Kavita (HR)"

# 3. Karan: EL approved (past)
lr3 = LeaveRequest.create!(tenant: tenant, employee: karan, leave_type: el,
  start_date: Date.current - 15, end_date: Date.current - 13, number_of_days: 3,
  reason: "Family vacation", status: "approved", approved_at: (Date.current - 17).to_time)
puts "  ✓ Karan: 3d EL approved (past)"

# 4. Priya: CL rejected
lr4 = LeaveRequest.create!(tenant: tenant, employee: priya, leave_type: cl,
  start_date: Date.current + 2, end_date: Date.current + 2, number_of_days: 1,
  reason: "Personal work", status: "rejected")
wi4 = WorkflowInstance.create!(workflow_definition: leave_wf, tenant: tenant,
  entity_type: "leave_request", entity_id: lr4.id, initiated_by: priya.user,
  current_step_order: 1, status: "rejected", completed_at: 2.days.ago)
WorkflowStepInstance.create!(workflow_instance: wi4,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 1),
  assigned_to: deepak.user, status: "rejected", comments: "Sprint deadline this week", acted_at: 2.days.ago)
lr4.update!(workflow_instance: wi4)
puts "  ✓ Priya: 1d CL rejected by Deepak"

# 5. Kavita (HR Manager, rank 60): leave auto-approved at step 2 — demonstrates senior-skip
meena = created["meena.hr@novatech.com"][:employee]
lr5 = LeaveRequest.create!(tenant: tenant, employee: kavita, leave_type: cl,
  start_date: Date.current + 20, end_date: Date.current + 20, number_of_days: 1,
  reason: "Personal commitment", status: "approved", approved_at: 1.hour.ago)
wi5 = WorkflowInstance.create!(workflow_definition: leave_wf, tenant: tenant,
  entity_type: "leave_request", entity_id: lr5.id, initiated_by: kavita.user,
  current_step_order: 2, status: "approved", completed_at: 1.hour.ago)
WorkflowStepInstance.create!(workflow_instance: wi5,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 1),
  assigned_to: meena.user, status: "approved", comments: "OK", acted_at: 2.hours.ago)
WorkflowStepInstance.create!(workflow_instance: wi5,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 2),
  assigned_to: nil, status: "skipped",
  comments: "Auto-skipped: initiator already holds an equal or more senior role.",
  acted_at: 1.hour.ago)
lr5.update!(workflow_instance: wi5)
puts "  ✓ Kavita: 1d CL approved (step 2 auto-skipped — senior rank)"

# 6. Rajesh (CEO, no manager + Tenant Admin rank 100): leave auto-approved with both steps skipped
rajesh = created["rajesh.ceo@novatech.com"][:employee]
lr6 = LeaveRequest.create!(tenant: tenant, employee: rajesh, leave_type: cl,
  start_date: Date.current + 25, end_date: Date.current + 25, number_of_days: 1,
  reason: "Board meeting follow-up", status: "approved", approved_at: 30.minutes.ago)
wi6 = WorkflowInstance.create!(workflow_definition: leave_wf, tenant: tenant,
  entity_type: "leave_request", entity_id: lr6.id, initiated_by: rajesh.user,
  current_step_order: 2, status: "approved", completed_at: 30.minutes.ago)
WorkflowStepInstance.create!(workflow_instance: wi6,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 1),
  assigned_to: nil, status: "skipped",
  comments: "Auto-skipped: initiator has no reporting manager assigned.",
  acted_at: 31.minutes.ago)
WorkflowStepInstance.create!(workflow_instance: wi6,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 2),
  assigned_to: nil, status: "skipped",
  comments: "Auto-skipped: initiator already holds an equal or more senior role.",
  acted_at: 30.minutes.ago)
lr6.update!(workflow_instance: wi6)
puts "  ✓ Rajesh (CEO): 1d CL auto-approved (both steps skipped)"

# 7. Divya: CL cancelled — demonstrates cancelled state in My Requests
divya = created["divya.fe@novatech.com"][:employee]
lr7 = LeaveRequest.create!(tenant: tenant, employee: divya, leave_type: cl,
  start_date: Date.current + 10, end_date: Date.current + 10, number_of_days: 1,
  reason: "Doctor appointment - rescheduled", status: "cancelled",
  cancelled_at: 3.hours.ago, cancellation_reason: "Appointment rescheduled to next month")
wi7 = WorkflowInstance.create!(workflow_definition: leave_wf, tenant: tenant,
  entity_type: "leave_request", entity_id: lr7.id, initiated_by: divya.user,
  current_step_order: 1, status: "cancelled", completed_at: 3.hours.ago)
WorkflowStepInstance.create!(workflow_instance: wi7,
  workflow_step: leave_wf.workflow_steps.find_by!(step_order: 1),
  assigned_to: anita.user, status: "skipped", acted_at: 3.hours.ago)
lr7.update!(workflow_instance: wi7)
puts "  ✓ Divya: 1d CL cancelled by employee"

# ─── 14b. Employee Work Modes & WFH Requests ──────────────
puts "\n--- Seeding WFH data ---"
WfhRequest.where(tenant: tenant).destroy_all

# Set some employees as hybrid (they can request WFH)
[ arjun, karan, created["divya.fe@novatech.com"][:employee], created["sanjay.devops@novatech.com"][:employee] ].each do |emp|
  emp.update!(work_mode: "hybrid")
end
# Set Sanjay (DevOps) as permanent WFH
created["sanjay.devops@novatech.com"][:employee].update!(work_mode: "wfh")
puts "  ✓ Work modes: #{Employee.where(tenant: tenant, work_mode: 'hybrid').count} hybrid, #{Employee.where(tenant: tenant, work_mode: 'wfh').count} permanent WFH"

eng_wfh_policy = WfhPolicy.find_by!(tenant: tenant, name: "Engineering WFH Policy")

# WFH request 1: Arjun — approved WFH for tomorrow
wfh1 = WfhRequest.create!(tenant: tenant, employee: arjun, wfh_policy: eng_wfh_policy,
  date: Date.current + 1, reason: "Internet installation at home", status: "approved", approved_at: 1.hour.ago)
puts "  ✓ Arjun: WFH approved for #{Date.current + 1}"

# WFH request 2: Karan — pending WFH (awaiting manager Anita's approval)
wfh2 = WfhRequest.create!(tenant: tenant, employee: karan, wfh_policy: eng_wfh_policy,
  date: Date.current + 3, reason: "Plumber visit scheduled", status: "pending")
wfh_wi = WorkflowInstance.create!(workflow_definition: wfh_wf, tenant: tenant,
  entity_type: "wfh_request", entity_id: wfh2.id, initiated_by: karan.user,
  current_step_order: 1, status: "in_progress")
WorkflowStepInstance.create!(workflow_instance: wfh_wi,
  workflow_step: wfh_wf.workflow_steps.find_by!(step_order: 1),
  assigned_to: anita.user, status: "pending")
wfh2.update!(workflow_instance: wfh_wi)
puts "  ✓ Karan: WFH pending for #{Date.current + 3} → Anita (TL)"

# WFH request 3: Megha — cancelled WFH (employee changed mind)
megha = created["megha.qa@novatech.com"][:employee]
default_policy = WfhPolicy.find_by!(tenant: tenant, name: "Default WFH Policy")
wfh3 = WfhRequest.create!(tenant: tenant, employee: megha, wfh_policy: default_policy,
  date: Date.current + 5, reason: "Will work from cafe instead",
  status: "cancelled", cancelled_at: 2.hours.ago,
  cancellation_reason: "Decided to come to office")
wfh_wi3 = WorkflowInstance.create!(workflow_definition: wfh_wf, tenant: tenant,
  entity_type: "wfh_request", entity_id: wfh3.id, initiated_by: megha.user,
  current_step_order: 1, status: "cancelled", completed_at: 2.hours.ago)
WorkflowStepInstance.create!(workflow_instance: wfh_wi3,
  workflow_step: wfh_wf.workflow_steps.find_by!(step_order: 1),
  assigned_to: created["ravi.qa@novatech.com"][:user], status: "skipped", acted_at: 2.hours.ago)
wfh3.update!(workflow_instance: wfh_wi3)
puts "  ✓ Megha: WFH cancelled by employee"

# Vary work_mode_source on past attendance for richer demo data:
#   - Arjun's past WFH days: marked via approved request (source: request)
#   - Karan's past WFH days: marked manually by HR override (source: manual)
#   - Sanjay (permanent WFH): every day (source: auto)
arjun.attendance_records.where(tenant: tenant).order(date: :desc).limit(2).each do |rec|
  rec.update!(work_mode: "wfh", work_mode_source: "request")
end
karan.attendance_records.where(tenant: tenant).order(date: :desc).limit(2).each do |rec|
  rec.update!(work_mode: "wfh", work_mode_source: "manual")
end
sanjay = created["sanjay.devops@novatech.com"][:employee]
sanjay.attendance_records.where(tenant: tenant).update_all(work_mode: "wfh", work_mode_source: "auto")
puts "  ✓ Past WFH attendance marked with varied work_mode_source (request/manual/auto)"

# ─── 14c. Attendance Regularizations ──────────────────────
puts "\n--- Seeding attendance regularizations ---"
AttendanceRegularization.where(tenant: tenant).destroy_all

# Pick attendance records to regularize. Use Priya (no on_leave conflicts) + Megha.
# Both should have past attendance from the seed.
priya_late = priya.attendance_records.where(tenant: tenant, is_late: true).first ||
             priya.attendance_records.where(tenant: tenant).order(date: :desc).first

if priya_late
  reg1 = AttendanceRegularization.create!(
    tenant: tenant,
    employee: priya,
    attendance_record: priya_late,
    original_clock_in: priya_late.clock_in,
    original_clock_out: priya_late.clock_out,
    requested_clock_in: priya_late.clock_in - 30.minutes,
    requested_clock_out: priya_late.clock_out,
    reason: "Was at the office at 9 AM but biometric was down",
    status: "pending"
  )
  reg_wi1 = WorkflowInstance.create!(workflow_definition: reg_wf, tenant: tenant,
    entity_type: "attendance_regularization", entity_id: reg1.id,
    initiated_by: priya.user, current_step_order: 1, status: "in_progress")
  WorkflowStepInstance.create!(workflow_instance: reg_wi1,
    workflow_step: reg_wf.workflow_steps.find_by!(step_order: 1),
    assigned_to: deepak.user, status: "pending")
  reg1.update!(workflow_instance: reg_wi1)
  puts "  ✓ Priya: pending regularization for #{priya_late.date} → Deepak"
end

# Megha — approved regularization (history)
megha_rec = megha.attendance_records.where(tenant: tenant).order(date: :desc).second
if megha_rec
  reg2 = AttendanceRegularization.create!(
    tenant: tenant,
    employee: megha,
    attendance_record: megha_rec,
    original_clock_in: megha_rec.clock_in,
    original_clock_out: nil,
    requested_clock_in: megha_rec.clock_in,
    requested_clock_out: megha_rec.date.to_time.change(hour: 18, min: 30),
    reason: "Forgot to clock out — left at 6:30 PM",
    status: "approved",
    approved_by_id: created["ravi.qa@novatech.com"][:user].id,
    approved_at: 2.hours.ago
  )
  reg_wi2 = WorkflowInstance.create!(workflow_definition: reg_wf, tenant: tenant,
    entity_type: "attendance_regularization", entity_id: reg2.id,
    initiated_by: megha.user, current_step_order: 1, status: "approved", completed_at: 2.hours.ago)
  WorkflowStepInstance.create!(workflow_instance: reg_wi2,
    workflow_step: reg_wf.workflow_steps.find_by!(step_order: 1),
    assigned_to: created["ravi.qa@novatech.com"][:user], status: "approved",
    comments: "Approved", acted_at: 2.hours.ago)
  reg2.update!(workflow_instance: reg_wi2)
  megha_rec.update!(is_regularized: true, status: "regularized",
                     clock_out: reg2.requested_clock_out)
  puts "  ✓ Megha: approved regularization for #{megha_rec.date}"
end

# ─── 14d. Custom Role Example ─────────────────────────────
# Demonstrates that tenants can create their own roles with custom ranks.
# This one sits between Department Manager (40) and Senior Manager (60).
puts "\n--- Seeding custom role example ---"
custom_role = Role.find_or_create_by!(tenant: tenant, name: "Tech Lead") do |r|
  r.description = "Technical team lead — approves leave/WFH for direct reports, between Department Manager and HR Manager in seniority."
  r.is_system_role = false
  r.rank = 50
end
# Assign it to Deepak so the role is in use (won't be deletable, demonstrates guard)
RbacSeedService.assign_role!(deepak.user, custom_role.name) if !deepak.user.roles.exists?(id: custom_role.id)
puts "  ✓ Custom role 'Tech Lead' (rank 50) assigned to Deepak"

# ─── 15. Notifications ─────────────────────────────────────
puts "\n--- Seeding notifications ---"
Notification.where(tenant: tenant).destroy_all

[
  { user: deepak.user, title: "Leave request pending", body: "Neha Patel applied for 3 days CL (Sister's wedding).", type: "workflow_action", ref_type: "WorkflowInstance", ref_id: wi1.id },
  { user: kavita.user, title: "Leave request pending (Step 2)", body: "Arjun Kumar's SL needs HR approval. Manager already approved.", type: "workflow_action", ref_type: "WorkflowInstance", ref_id: wi2.id },
  { user: neha.user, title: "Leave request submitted", body: "Your CL (#{lr1.start_date.strftime('%d %b')} - #{lr1.end_date.strftime('%d %b')}) is pending approval.", type: "info" },
  { user: arjun.user, title: "Manager approved your leave", body: "Deepak approved your SL. Awaiting HR approval.", type: "info", ref_type: "WorkflowInstance", ref_id: wi2.id },
  { user: priya.user, title: "Leave request rejected", body: "Your CL was rejected. Reason: Sprint deadline this week.", type: "workflow_complete", ref_type: "WorkflowInstance", ref_id: wi4.id },
  { user: karan.user, title: "Leave approved", body: "Your EL has been approved.", type: "workflow_complete" },
  { user: created["rajesh.ceo@novatech.com"][:user], title: "Welcome to NovaTech HRMS", body: "Your organization is set up and ready.", type: "system" },
  { user: created["meena.hr@novatech.com"][:user], title: "New employee joined", body: "Rahul Gupta (Intern) has been onboarded to Backend Engineering.", type: "info" },
  { user: anita.user, title: "WFH request pending", body: "Karan Reddy requested WFH on #{(Date.current + 3).strftime('%d %b')}. Reason: Plumber visit scheduled.", type: "workflow_action", ref_type: "WorkflowInstance", ref_id: wfh_wi.id },
  { user: karan.user, title: "WFH request submitted", body: "Your WFH request for #{(Date.current + 3).strftime('%d %b')} is pending approval.", type: "info" },
  { user: arjun.user, title: "WFH approved", body: "Your WFH request for #{(Date.current + 1).strftime('%d %b')} has been approved.", type: "workflow_complete" }
].each do |n|
  Notification.create!(tenant: tenant, user: n[:user], title: n[:title], body: n[:body],
    notification_type: n[:type], reference_type: n[:ref_type], reference_id: n[:ref_id])
end
puts "  ✓ #{Notification.where(tenant: tenant).count} notifications"

# ─── 16. Audit Logs ────────────────────────────────────────
puts "\n--- Seeding audit logs ---"
AuditLog.where(tenant: tenant).destroy_all
ceo_user = created["rajesh.ceo@novatech.com"][:user]
hr_dir_user = created["meena.hr@novatech.com"][:user]

[
  { user: ceo_user, action: "create", type: "Company", id: company.id, data: { name: company.name }, ago: 60.days },
  { user: ceo_user, action: "create", type: "Department", id: depts["ENG"].id, data: { name: "Engineering" }, ago: 59.days },
  { user: hr_dir_user, action: "create", type: "Employee", id: neha.id, data: { name: "Neha Patel", dept: "Backend Engineering" }, ago: 40.days },
  { user: hr_dir_user, action: "create", type: "Employee", id: arjun.id, data: { name: "Arjun Kumar", dept: "Backend Engineering" }, ago: 30.days },
  { user: hr_dir_user, action: "update", type: "Employee", id: neha.id, data: { designation: [ "Software Engineer", "Senior Software Engineer" ] }, ago: 10.days },
  { user: deepak.user, action: "update", type: "WorkflowStepInstance", data: { status: [ "pending", "rejected" ], comments: "Sprint deadline" }, ago: 2.days },
  { user: deepak.user, action: "update", type: "WorkflowStepInstance", data: { status: [ "pending", "approved" ], comments: "Take care" }, ago: 1.day }
].each do |d|
  AuditLog.create!(tenant: tenant, user: d[:user], action: d[:action], resource_type: d[:type],
    resource_id: d[:id], changes_data: d[:data], ip_address: "10.0.1.#{rand(2..254)}",
    user_agent: "Mozilla/5.0", created_at: d[:ago].ago)
end
puts "  ✓ #{AuditLog.where(tenant: tenant).count} audit logs"

# ─── 17. Complete Setup ────────────────────────────────────
puts "\n--- Completing setup ---"
TenantSetupService.complete!(tenant)
puts "  ✓ Setup complete — full app unlocked"

# ─── Summary ────────────────────────────────────────────────
puts "\n" + "=" * 70
puts "  SEED COMPLETE — NovaTech Solutions"
puts "=" * 70
puts ""
puts "  Login: http://novatech.lvh.me:5173/login"
puts "  Password for ALL accounts: password123"
puts ""
puts "  ┌────┬────────────────────────────────┬────────────────────┬─────────┬──────────────────────────┬────────────┐"
puts "  │ #  │ Email                          │ Name               │ Emp #   │ Role / Designation       │ Department │"
puts "  ├────┼────────────────────────────────┼────────────────────┼─────────┼──────────────────────────┼────────────┤"
people.each_with_index do |p, i|
  emp = created[p[:email]][:employee]
  puts "  │ %2d │ %-30s │ %-18s │ %-7s │ %-24s │ %-10s │" % [
    i+1, p[:email], "#{p[:first]} #{p[:last]}", emp.employee_number,
    "#{p[:role].split.last} / #{p[:desig]}", p[:dept]
  ]
end
puts "  └────┴────────────────────────────────┴────────────────────┴─────────┴──────────────────────────┴────────────┘"
puts ""
puts "  Organization Chart:"
puts "    Rajesh Kapoor (CEO)"
puts "    ├── Sunita Rajan (CTO)"
puts "    │   ├── Vikram Singh (VP Engineering)"
puts "    │   │   ├── Arun Mehta (EM, Backend)"
puts "    │   │   │   └── Deepak Verma (TL)"
puts "    │   │   │       ├── Neha Patel (Sr. SWE)"
puts "    │   │   │       ├── Arjun Kumar (SWE) [HYD]"
puts "    │   │   │       ├── Priya Iyer (SWE)"
puts "    │   │   │       └── Rahul Gupta (Intern)"
puts "    │   │   ├── Anita Rao (TL, Frontend) [HYD]"
puts "    │   │   │   ├── Karan Reddy (Sr. SWE) [HYD]"
puts "    │   │   │   └── Divya Menon (SWE) [HYD]"
puts "    │   │   └── Ravi Shankar (QA Lead)"
puts "    │   │       └── Megha Joshi (Sr. QA)"
puts "    │   └── Sanjay Mishra (Sr. DevOps)"
puts "    ├── Meena Sharma (HR Director)"
puts "    │   └── Kavita Desai (HR Manager)"
puts "    │       └── Pooja Nair (HR Executive)"
puts "    ├── Nisha Agarwal (Sr. PM, Product) [MUM]"
puts "    │   └── Amit Saxena (Designer) [MUM]"
puts "    └── Suresh Pillai (Finance Mgr)"
puts "        └── Anjali Tiwari (Finance Analyst)"
puts ""
puts "  Test Scenarios:"
puts "    1. Login as deepak.tl@novatech.com   → 1 pending leave (Neha's CL)"
puts "    2. Login as kavita.hr@novatech.com   → 1 pending leave (Arjun's SL at step 2)"
puts "    3. Login as neha.dev@novatech.com    → 1 pending request, can clock in/out"
puts "    4. Login as priya.dev@novatech.com   → 1 rejected leave, notification"
puts "    5. Login as rajesh.ceo@novatech.com  → full admin, sees all employees"
puts "    6. Login as anita.fe@novatech.com    → sees Frontend team, Hyderabad location"
puts "    7. Login as pooja.hr@novatech.com    → employee view, HR dept, minimal access"
puts ""
puts "  Features to test:"
puts "    • Attendance: clock in/out, monthly calendar, late detection"
puts "    • Leaves: apply, balance check, approval chain (manager→HR)"
puts "    • Approvals: pending inbox, step timeline, approve/reject"
puts "    • Org structure: departments tree, reporting hierarchy"
puts "    • Roles: system roles (read-only), create custom role"
puts "    • Settings: leave types, shifts, holiday calendar, audit logs"
puts "    • Employee onboard: create new employee from admin"
puts "    • Promote/Transfer: lifecycle events, history"
puts ""
puts "=" * 70
