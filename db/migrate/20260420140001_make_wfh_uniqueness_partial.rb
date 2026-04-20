class MakeWfhUniquenessPartial < ActiveRecord::Migration[8.1]
  # The original unique index blocked re-applying for a date even after a
  # WFH request was cancelled or rejected. Replace with a partial index that
  # only enforces uniqueness across active statuses (pending / approved).
  def up
    remove_index :wfh_requests, name: "idx_wfh_requests_unique"
    add_index :wfh_requests, [ :tenant_id, :employee_id, :date ],
              unique: true,
              where: "status IN ('pending', 'approved')",
              name: "idx_wfh_requests_active_unique"
  end

  def down
    remove_index :wfh_requests, name: "idx_wfh_requests_active_unique"
    add_index :wfh_requests, [ :tenant_id, :employee_id, :date ],
              unique: true,
              name: "idx_wfh_requests_unique"
  end
end
