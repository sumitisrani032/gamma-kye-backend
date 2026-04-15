module Api
  module V1
    module Manage
      class DocumentRequirementsController < Api::BaseController
        before_action -> { authorize!("document_requirement", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("document_requirement", "create") }, only: [ :create ]
        before_action -> { authorize!("document_requirement", "update") }, only: [ :update ]
        before_action -> { authorize!("document_requirement", "delete") }, only: [ :destroy ]
        before_action :set_requirement, only: [ :show, :update, :destroy ]

        def index
          reqs = DocumentRequirement.all
          reqs = reqs.active if params[:active] == "true"

          render_success(document_requirements: reqs.map { |r| DocumentRequirementSerializer.basic(r) })
        end

        def show
          render_success(document_requirement: DocumentRequirementSerializer.basic(@requirement))
        end

        def create
          req = DocumentRequirement.create!(requirement_params)
          render_created(message: "Document requirement created", document_requirement: DocumentRequirementSerializer.basic(req))
        end

        def update
          @requirement.update!(requirement_params)
          render_success(message: "Document requirement updated", document_requirement: DocumentRequirementSerializer.basic(@requirement))
        end

        def destroy
          @requirement.destroy!
          render_success(message: "Document requirement deleted")
        end

        private

        def set_requirement
          @requirement = DocumentRequirement.find(params[:id])
        end

        def requirement_params
          params.require(:document_requirement).permit(:name, :document_type, :description,
            :is_mandatory, :is_active, :applicable_to, :has_expiry,
            :allowed_file_types, :max_file_size_mb, applicable_ids: [])
        end
      end
    end
  end
end
