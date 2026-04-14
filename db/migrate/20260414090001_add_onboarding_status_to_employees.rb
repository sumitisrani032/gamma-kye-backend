class AddOnboardingStatusToEmployees < ActiveRecord::Migration[8.1]
  def change
    add_column :employees, :onboarding_status, :string, limit: 20, default: "invited"
    add_index :employees, :onboarding_status
  end
end
