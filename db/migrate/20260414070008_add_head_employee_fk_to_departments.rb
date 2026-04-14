class AddHeadEmployeeFkToDepartments < ActiveRecord::Migration[8.1]
  def change
    add_foreign_key :departments, :employees, column: :head_employee_id
    add_foreign_key :business_units, :employees, column: :head_employee_id
  end
end
