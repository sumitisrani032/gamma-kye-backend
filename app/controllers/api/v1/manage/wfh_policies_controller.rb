module Api
  module V1
    module Manage
      class WfhPoliciesController < Api::BaseController
        before_action -> { authorize!("wfh_policy", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("wfh_policy", "create") }, only: [ :create ]
        before_action -> { authorize!("wfh_policy", "update") }, only: [ :update ]
        before_action -> { authorize!("wfh_policy", "delete") }, only: [ :destroy ]
        before_action :set_policy, only: [ :show, :update, :destroy ]

        def index
          policies = WfhPolicy.all.order(priority: :desc, created_at: :desc)
          policies = policies.active if params[:active] == "true"
          render_success(wfh_policies: policies.map { |p| WfhPolicySerializer.basic(p) })
        end

        def show
          render_success(wfh_policy: WfhPolicySerializer.detailed(@policy))
        end

        def create
          policy = WfhPolicy.create!(policy_params)
          render_created(message: "WFH policy created", wfh_policy: WfhPolicySerializer.detailed(policy))
        end

        def update
          @policy.update!(policy_params)
          render_success(message: "WFH policy updated", wfh_policy: WfhPolicySerializer.detailed(@policy))
        end

        def destroy
          @policy.destroy!
          render_success(message: "WFH policy deleted")
        end

        private

        def set_policy = @policy = WfhPolicy.find(params[:id])

        def policy_params
          params.require(:wfh_policy).permit(
            :name, :description, :requires_approval, :max_wfh_per_month,
            :min_days_advance, :allowed_on_probation, :applicable_to,
            :priority, :effective_from, :effective_to, :is_active,
            applicable_ids: [], allowed_days: []
          )
        end
      end
    end
  end
end
