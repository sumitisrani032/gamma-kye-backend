module Api
  module V1
    module Manage
      class LeavePoliciesController < Api::BaseController
        before_action -> { authorize!("leave_policy", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("leave_policy", "create") }, only: [ :create ]
        before_action -> { authorize!("leave_policy", "update") }, only: [ :update ]
        before_action -> { authorize!("leave_policy", "delete") }, only: [ :destroy ]
        before_action :set_policy, only: [ :show, :update, :destroy ]

        def index
          policies = LeavePolicy.includes(:leave_type)
          policies = policies.where(leave_type_id: params[:leave_type_id]) if params[:leave_type_id].present?
          render_success(leave_policies: policies.map { |p| LeavePolicySerializer.basic(p) })
        end

        def show
          render_success(leave_policy: LeavePolicySerializer.detailed(@policy))
        end

        def create
          policy = LeavePolicy.create!(policy_params)
          render_created(message: "Leave policy created", leave_policy: LeavePolicySerializer.detailed(policy))
        end

        def update
          @policy.update!(policy_params)
          render_success(message: "Leave policy updated", leave_policy: LeavePolicySerializer.detailed(@policy))
        end

        def destroy
          @policy.destroy!
          render_success(message: "Leave policy deleted")
        end

        private

        def set_policy = @policy = LeavePolicy.find(params[:id])

        def policy_params
          params.require(:leave_policy).permit(:leave_type_id, :name, :effective_from, :effective_to,
            :accrual_type, :annual_quota, :monthly_accrual, :prorate_on_joining, :prorate_on_exit,
            :proration_basis, :applicable_to, :min_days_per_request, :max_days_per_request,
            :requires_approval, :advance_days_required, :is_active, applicable_ids: [])
        end
      end
    end
  end
end
