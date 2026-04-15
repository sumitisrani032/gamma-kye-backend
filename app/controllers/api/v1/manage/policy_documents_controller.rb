module Api
  module V1
    module Manage
      class PolicyDocumentsController < Api::BaseController
        before_action -> { authorize!("policy_document", "read") }, only: [ :index, :show, :acknowledgement_report ]
        before_action -> { authorize!("policy_document", "create") }, only: [ :create ]
        before_action -> { authorize!("policy_document", "update") }, only: [ :update, :new_version ]
        before_action -> { authorize!("policy_document", "publish") }, only: [ :publish, :archive, :remind ]
        before_action -> { authorize!("policy_document", "delete") }, only: [ :destroy ]
        before_action :set_policy, only: [ :show, :update, :destroy, :publish, :archive, :new_version, :acknowledgement_report, :remind ]

        def index
          policies = PolicyDocument.includes(:attachment).order(created_at: :desc)
          policies = policies.where(status: params[:status]) if params[:status].present?
          policies = policies.by_category(params[:category]) if params[:category].present?

          render_success(policy_documents: policies.map { |p| PolicyDocumentSerializer.basic(p) })
        end

        def show
          render_success(policy_document: PolicyDocumentSerializer.detailed(@policy))
        end

        def create
          policy = PolicyDocumentService.create(
            params: policy_params,
            attachment_id: params[:attachment_id],
            user: current_user
          )
          render_created(message: "Policy created as draft", policy_document: PolicyDocumentSerializer.detailed(policy))
        end

        def update
          @policy.update!(policy_params)
          render_success(message: "Policy updated", policy_document: PolicyDocumentSerializer.detailed(@policy))
        end

        def destroy
          @policy.destroy!
          render_success(message: "Policy deleted")
        end

        def publish
          PolicyDocumentService.publish(policy_document: @policy, user: current_user)
          render_success(message: "Policy published and employees notified", policy_document: PolicyDocumentSerializer.detailed(@policy.reload))
        rescue PolicyDocumentService::PolicyError => e
          render_error(e.message, status: :unprocessable_entity)
        end

        def archive
          PolicyDocumentService.archive(policy_document: @policy)
          render_success(message: "Policy archived", policy_document: PolicyDocumentSerializer.basic(@policy.reload))
        rescue PolicyDocumentService::PolicyError => e
          render_error(e.message, status: :unprocessable_entity)
        end

        def new_version
          new_doc = PolicyDocumentService.new_version(
            policy_document: @policy,
            attachment_id: params[:attachment_id],
            user: current_user,
            params: params.permit(:description, :acknowledgement_required, :applicable_to, :effective_date, applicable_ids: [])
          )
          render_created(message: "New version created as draft", policy_document: PolicyDocumentSerializer.detailed(new_doc))
        rescue PolicyDocumentService::PolicyError => e
          render_error(e.message, status: :unprocessable_entity)
        end

        def acknowledgement_report
          report = PolicyAcknowledgementService.compliance_report(policy_document: @policy)
          render_success(report)
        end

        def remind
          result = PolicyAcknowledgementService.bulk_remind(policy_document: @policy)
          render_success(message: "Reminders sent to #{result[:reminded]} employees")
        end

        private

        def set_policy
          @policy = PolicyDocument.find(params[:id])
        end

        def policy_params
          params.require(:policy_document).permit(:title, :description, :category,
            :acknowledgement_required, :effective_date, :expiry_date,
            :applicable_to, applicable_ids: [])
        end
      end
    end
  end
end
