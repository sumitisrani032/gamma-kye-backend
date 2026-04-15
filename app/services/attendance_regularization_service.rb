class AttendanceRegularizationService
  include WorkflowRequestable

  class RegularizationError < StandardError; end

  ENTITY_TYPE = "attendance_regularization".freeze

  class << self
    # ── Required by WorkflowRequestable ──────────────────────
    def error_class      = RegularizationError
    def record_class     = AttendanceRegularization
    def record_label(r)  = "regularization request for #{r.attendance_record.date}"

    # ── Request regularization ───────────────────────────────
    def request(employee:, attendance_record:, clock_in:, clock_out:, reason:)
      regularization = nil

      ActiveRecord::Base.transaction do
        regularization = AttendanceRegularization.create!(
          tenant: Current.tenant,
          employee: employee,
          attendance_record: attendance_record,
          original_clock_in: attendance_record.clock_in,
          original_clock_out: attendance_record.clock_out,
          requested_clock_in: clock_in,
          requested_clock_out: clock_out,
          reason: reason,
          status: "pending"
        )

        initiate_workflow(regularization, employee)
      end

      regularization
    end

    # ── Domain-specific: what happens after approval ─────────
    def after_approval(regularization)
      record = regularization.attendance_record
      record.update!(
        clock_in: regularization.requested_clock_in,
        clock_out: regularization.requested_clock_out,
        is_regularized: true,
        status: "regularized"
      )
      record.compute_hours!
    end
  end
end
