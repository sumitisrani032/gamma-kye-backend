module Api
  module V1
    module Manage
      class DepartmentsController < Api::BaseController
        before_action -> { authorize!("department", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("department", "create") }, only: [ :create ]
        before_action -> { authorize!("department", "update") }, only: [ :update, :assign_head ]
        before_action -> { authorize!("department", "delete") }, only: [ :destroy ]
        before_action :set_department, only: [ :show, :update, :destroy, :assign_head ]

        def index
          depts = Department.includes(:employees, :sub_departments)
          depts = depts.where(company_id: params[:company_id]) if params[:company_id].present?
          depts = depts.root_departments if params[:root] == "true"

          render_success(departments: depts.map { |d| DepartmentSerializer.basic(d) })
        end

        def show
          render_success(department: DepartmentSerializer.detailed(@department))
        end

        def create
          dept = Department.create!(department_params)
          render_created(message: "Department created", department: DepartmentSerializer.detailed(dept))
        end

        def update
          @department.update!(department_params)
          render_success(message: "Department updated", department: DepartmentSerializer.detailed(@department))
        end

        def destroy
          @department.destroy!
          render_success(message: "Department deleted")
        end

        def assign_head
          @department.update!(head_employee_id: params[:head_employee_id])
          render_success(message: "Department head assigned", department: DepartmentSerializer.detailed(@department))
        end

        private

        def set_department = @department = Department.find(params[:id])

        def department_params
          params.require(:department).permit(:name, :code, :description, :company_id,
            :parent_department_id, :head_employee_id, :status)
        end
      end
    end
  end
end
