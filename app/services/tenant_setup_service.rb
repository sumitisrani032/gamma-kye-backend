class TenantSetupService
  # Steps the tenant MUST complete before the app unlocks.
  # Order matters — frontend shows the wizard in this sequence.
  MANDATORY_STEPS = [
    { key: "company",          label: "Company Details",      check: -> { Company.exists? } },
    { key: "location",         label: "Office Location",      check: -> { Location.exists? } },
    { key: "department",       label: "Departments",          check: -> { Department.exists? } },
    { key: "designation",      label: "Designations",         check: -> { Designation.exists? } },
    { key: "grade",            label: "Grades",               check: -> { Grade.exists? } },
    { key: "shift",            label: "Work Shift",           check: -> { Shift.where(is_default: true).exists? } },
    { key: "leave_type",       label: "Leave Types",          check: -> { LeaveType.exists? } },
    { key: "leave_policy",     label: "Leave Policies",       check: -> { LeavePolicy.exists? } },
    { key: "holiday_calendar", label: "Holiday Calendar",     check: -> { HolidayCalendar.exists? } },
    { key: "leave_workflow",   label: "Leave Approval Flow",  check: -> { WorkflowDefinition.where(entity_type: "leave_request", is_active: true).exists? } },
  ].freeze

  # Optional steps — can be completed later, shown as recommendations.
  OPTIONAL_STEPS = [
    { key: "overtime_rule",    label: "Overtime Rules",       check: -> { OvertimeRule.exists? } },
    { key: "business_unit",    label: "Business Units",       check: -> { BusinessUnit.exists? } },
    { key: "reg_workflow",     label: "Regularization Workflow", check: -> { WorkflowDefinition.where(entity_type: "attendance_regularization", is_active: true).exists? } },
  ].freeze

  class << self
    def status(tenant)
      mandatory = MANDATORY_STEPS.map do |step|
        completed = step[:check].call
        { key: step[:key], label: step[:label], completed: completed }
      end

      optional = OPTIONAL_STEPS.map do |step|
        completed = step[:check].call
        { key: step[:key], label: step[:label], completed: completed }
      end

      all_mandatory_done = mandatory.all? { |s| s[:completed] }
      completed_count = mandatory.count { |s| s[:completed] }

      {
        setup_required: !tenant.setup_completed?,
        setup_completed_at: tenant.setup_completed_at,
        mandatory_steps: mandatory,
        optional_steps: optional,
        progress: { completed: completed_count, total: mandatory.size },
        can_complete: all_mandatory_done
      }
    end

    def complete!(tenant)
      setup = status(tenant)
      unless setup[:can_complete]
        pending = setup[:mandatory_steps].reject { |s| s[:completed] }.map { |s| s[:label] }
        raise SetupIncompleteError, "Pending steps: #{pending.join(', ')}"
      end

      tenant.update!(
        setup_completed_at: Time.current,
        setup_steps: build_steps_snapshot,
        status: "active"
      )
    end

    # Returns true if the given path is allowed during setup
    def setup_allowed_path?(path)
      ALLOWED_PATHS.any? { |pattern| path.match?(pattern) }
    end

    private

    ALLOWED_PATHS = [
      %r{\A/api/v1/auth/},                          # login, me, refresh, logout
      %r{\A/api/v1/tenant},                          # tenant info + setup status
      %r{\A/api/v1/manage/companies},                # setup wizard steps
      %r{\A/api/v1/manage/locations},
      %r{\A/api/v1/manage/departments},
      %r{\A/api/v1/manage/designations},
      %r{\A/api/v1/manage/grades},
      %r{\A/api/v1/manage/business_units},
      %r{\A/api/v1/manage/shifts},
      %r{\A/api/v1/manage/leave_types},
      %r{\A/api/v1/manage/leave_policies},
      %r{\A/api/v1/manage/holiday_calendars},
      %r{\A/api/v1/manage/workflow_definitions},
      %r{\A/api/v1/manage/overtime_rules},
      %r{\A/api/v1/manage/permissions},               # needed for role setup
      %r{\A/api/v1/manage/roles},
      %r{\A/api/v1/notifications},
      %r{\A/up\z},                                    # health check
    ].freeze

    def build_steps_snapshot
      snapshot = {}
      (MANDATORY_STEPS + OPTIONAL_STEPS).each do |step|
        snapshot[step[:key]] = { completed: step[:check].call, completed_at: Time.current.iso8601 }
      end
      snapshot
    end
  end

  class SetupIncompleteError < StandardError; end
end
