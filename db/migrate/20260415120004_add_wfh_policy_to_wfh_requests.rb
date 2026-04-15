class AddWfhPolicyToWfhRequests < ActiveRecord::Migration[8.1]
  def change
    add_reference :wfh_requests, :wfh_policy, type: :uuid, foreign_key: true, index: true
  end
end
