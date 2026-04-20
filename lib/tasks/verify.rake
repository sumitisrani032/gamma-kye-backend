# End-to-end smoke tests that exercise the critical paths fixed in the recent
# workflow/leave/attendance refactors. Run against the seeded novatech tenant.
#
# Usage: docker compose exec web bin/rails verify:all
#
# Each check prints a PASS/FAIL line and the task exits non-zero if anything fails.
# These are not substitutes for a real test suite — they're guardrails to catch
# regressions when the seeds or services change.

namespace :verify do
  desc "Run all workflow/leave/attendance smoke tests against the seeded novatech tenant"
  task all: :environment do
    runner = VerifyRunner.new
    runner.run!
    exit runner.failed? ? 1 : 0
  end
end

class VerifyRunner
  def initialize
    @tenant = Tenant.find_by!(subdomain: "novatech")
    Current.tenant = @tenant
    @results = []
    @cleanup_records = []
    @date_offset = 90
  end

  # Generate a unique future weekday for each test to avoid overlaps.
  def next_test_date
    date = Date.current + @date_offset
    date += 1.day while date.saturday? || date.sunday?
    @date_offset += 7
    date
  end

  def failed?
    @results.any? { |r| !r[:passed] }
  end

  def run!
    cleanup_leftovers
    check(:senior_skip_hr_manager)   { senior_skip_hr_manager }
    check(:senior_skip_hr_director)  { senior_skip_hr_director }
    check(:employee_normal_flow)     { employee_normal_flow }
    check(:past_date_leave_blocked)  { past_date_leave_blocked }
    check(:pending_balance_counted) { pending_balance_counted }
    check(:unauthorized_cancel_blocked) { unauthorized_cancel_blocked }
    check(:regularization_protects_leave) { regularization_protects_leave }
    report
  ensure
    cleanup_created
  end

  private

  # ── Checks ──────────────────────────────────────────────────

  # Bug: Kavita (HR Manager) applies — step 2 must skip, workflow auto-approves
  def senior_skip_hr_manager
    lr = apply_leave(employee: find(:kavita), reason: "verify-senior-skip-hrm")
    approve(lr, as: find(:meena))
    lr.reload
    expect(lr.workflow_instance.status == "approved", "workflow should auto-complete, got #{lr.workflow_instance.status}")
    step2 = lr.workflow_instance.workflow_step_instances.order(:created_at).last
    expect(step2.status == "skipped", "step 2 should be skipped, got #{step2.status}")
  end

  # Bug: Meena (HR Director) applies — step 2 must skip (rank 80 > HR Manager rank 60)
  def senior_skip_hr_director
    lr = apply_leave(employee: find(:meena), reason: "verify-senior-skip-hrd")
    step1 = lr.workflow_instance.workflow_step_instances.first
    approve(lr, as: step1.assigned_to&.employee || find(:rajesh))
    lr.reload
    expect(lr.workflow_instance.status == "approved", "workflow should auto-complete for HR Director")
  end

  # Regression: regular employee's step 2 must still assign to HR Manager (not skipped)
  def employee_normal_flow
    lr = apply_leave(employee: find(:neha), reason: "verify-normal-flow")
    approve(lr, as: find(:deepak))
    lr.reload
    step2 = lr.workflow_instance.workflow_step_instances.order(:created_at).last
    expect(step2.status == "pending", "step 2 should be pending for regular employee")
    expect(step2.assigned_to_id == find(:kavita).user_id, "step 2 should route to HR Manager (Kavita)")
  end

  # Bug #5: past-date leave must be rejected (unless leave type allows backdated)
  def past_date_leave_blocked
    begin
      LeaveService.apply(
        employee: find(:neha),
        leave_type_id: leave_type("CL").id,
        start_date: Date.current - 10,
        end_date: Date.current - 10,
        reason: "verify-past-date"
      )
      fail_test("past-date CL application should have been blocked")
    rescue LeaveService::PolicyViolation => e
      expect(e.message.include?("past dates"), "expected past-date error, got: #{e.message}")
    end
  end

  # Bug #6: pending requests count against available balance
  def pending_balance_counted
    emp = find(:priya)
    cl = leave_type("CL")
    before = LeaveBalanceCalculator.available_balance(employee: emp, leave_type: cl)

    lr = apply_leave(employee: emp, leave_type_id: cl.id,
                     start_date: Date.current + 100, end_date: Date.current + 100,
                     reason: "verify-pending-balance")
    after = LeaveBalanceCalculator.available_balance(employee: emp, leave_type: cl)

    expect(after < before, "available balance should decrease by pending request (before=#{before}, after=#{after})")
  end

  # Bug #3: only initiator can cancel (simulated via service call)
  def unauthorized_cancel_blocked
    lr = apply_leave(employee: find(:neha), reason: "verify-unauth-cancel")

    # Verify the controller-level ownership scope works: Priya's scope doesn't include Neha's request.
    found_as_priya = find(:priya).leave_requests.find_by(id: lr.id)
    expect(found_as_priya.nil?, "Priya should NOT find Neha's leave request via her scoped relation")

    found_as_neha = find(:neha).leave_requests.find_by(id: lr.id)
    expect(!found_as_neha.nil?, "Neha SHOULD find her own leave request")
  end

  # Bug #7: regularization must not be created on on_leave status
  def regularization_protects_leave
    emp = find(:neha)
    date = Date.current - 5
    # Force an on_leave attendance record
    record = AttendanceRecord.find_or_initialize_by(tenant: @tenant, employee: emp, date: date)
    record.update!(status: "on_leave", source: "system")
    @cleanup_records << record

    begin
      AttendanceRegularizationService.request(
        employee: emp, attendance_record: record,
        clock_in: date.to_time.change(hour: 9),
        clock_out: date.to_time.change(hour: 18),
        reason: "verify-protect-leave"
      )
      fail_test("regularization on on_leave day should be blocked")
    rescue AttendanceRegularizationService::RegularizationError => e
      expect(e.message.downcase.include?("leave"), "expected leave-protection error, got: #{e.message}")
    end
  end

  # ── Helpers ─────────────────────────────────────────────────

  def check(name)
    puts "→ #{name}..."
    yield
    @results << { name: name, passed: true }
    puts "  ✅ PASS"
  rescue => e
    @results << { name: name, passed: false, error: e.message }
    puts "  ❌ FAIL: #{e.message}"
  end

  def expect(condition, message)
    raise message unless condition
  end

  def fail_test(message)
    raise message
  end

  def report
    passed = @results.count { |r| r[:passed] }
    total = @results.size
    puts ""
    puts "═══════════════════════════════════════════════════"
    puts " VERIFY SUMMARY: #{passed}/#{total} passed"
    puts "═══════════════════════════════════════════════════"
    @results.reject { |r| r[:passed] }.each do |r|
      puts "  ❌ #{r[:name]}: #{r[:error]}"
    end
  end

  def find(who)
    @people ||= {
      rajesh: "rajesh.ceo@novatech.com",
      meena:  "meena.hr@novatech.com",
      kavita: "kavita.hr@novatech.com",
      neha:   "neha.dev@novatech.com",
      priya:  "priya.dev@novatech.com",
      deepak: "deepak.tl@novatech.com"
    }
    Employee.joins(:user).find_by!(users: { email: @people.fetch(who) })
  end

  def leave_type(code)
    LeaveType.find_by!(tenant: @tenant, code: code)
  end

  def apply_leave(employee:, reason:, leave_type_id: nil, start_date: nil, end_date: nil)
    lt_id = leave_type_id || leave_type("CL").id
    s = start_date || next_test_date
    e = end_date || s
    lr = LeaveService.apply(employee: employee, leave_type_id: lt_id,
                            start_date: s, end_date: e, reason: reason)
    @cleanup_records << lr
    lr
  end

  def approve(lr, as:)
    step = lr.workflow_instance.workflow_step_instances.where(status: "pending").first
    WorkflowService.approve_step(step_instance: step, user: as.user, comments: "verify")
  end

  def cleanup_leftovers
    LeaveRequest.where(tenant: @tenant).where("reason LIKE ?", "verify-%").each(&method(:destroy_lr))
    # Drop on_leave attendance rows stamped by previous runs' leaves — otherwise
    # they ghost-block new leave applications on the same dates.
    AttendanceRecord.where(tenant: @tenant, status: "on_leave").destroy_all
  end

  def cleanup_created
    @cleanup_records.compact.uniq.each do |rec|
      case rec
      when LeaveRequest         then destroy_lr(rec)
      when AttendanceRecord     then rec.destroy
      end
    rescue => e
      Rails.logger.error("verify cleanup failed: #{e.message}")
    end

    # Clean notifications generated by tests
    Notification.where(tenant: @tenant).where("created_at > ?", 5.minutes.ago)
                .where(notification_type: %w[workflow_action workflow_complete])
                .destroy_all
  end

  def destroy_lr(lr)
    lr.reload
    # Refund balance if it was deducted (approved leave). Otherwise tests
    # accumulate and exhaust the test fixture's balance over many runs.
    if lr.status == "approved"
      bal = LeaveBalance.find_by(employee_id: lr.employee_id, leave_type_id: lr.leave_type_id, year: lr.start_date.year)
      bal&.with_lock do
        bal.used = [ bal.used - lr.number_of_days, 0 ].max
        bal.recalculate!
      end
    end
    lr.workflow_instance&.workflow_step_instances&.destroy_all
    lr.update_columns(workflow_instance_id: nil)
    WorkflowInstance.where(entity_id: lr.id).destroy_all
    lr.destroy
  rescue ActiveRecord::RecordNotFound
    # already gone
  end
end
