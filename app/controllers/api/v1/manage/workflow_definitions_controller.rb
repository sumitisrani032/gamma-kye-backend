module Api
  module V1
    module Manage
      class WorkflowDefinitionsController < Api::BaseController
        before_action -> { authorize!("workflow", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("workflow", "create") }, only: [ :create ]
        before_action -> { authorize!("workflow", "update") }, only: [ :update ]
        before_action -> { authorize!("workflow", "delete") }, only: [ :destroy ]
        before_action :set_definition, only: [ :show, :update, :destroy ]

        def index
          definitions = WorkflowDefinition.includes(:workflow_steps)
          definitions = definitions.for_entity(params[:entity_type]) if params[:entity_type].present?

          render_success(
            workflow_definitions: definitions.map { |d| WorkflowDefinitionSerializer.basic(d) }
          )
        end

        def show
          render_success(
            workflow_definition: WorkflowDefinitionSerializer.detailed(@definition)
          )
        end

        def create
          definition = nil

          ActiveRecord::Base.transaction do
            definition = WorkflowDefinition.create!(definition_params)

            if params[:steps].present?
              params[:steps].each do |step_params|
                definition.workflow_steps.create!(step_params.permit(:step_order, :approver_type, :approver_value, :action_on_reject, :auto_escalation_hours))
              end
            end
          end

          render_created(
            message: "Workflow definition created",
            workflow_definition: WorkflowDefinitionSerializer.detailed(definition)
          )
        end

        def update
          @definition.update!(definition_params)

          render_success(
            message: "Workflow definition updated",
            workflow_definition: WorkflowDefinitionSerializer.detailed(@definition)
          )
        end

        def destroy
          @definition.destroy!
          render_success(message: "Workflow definition deleted")
        end

        private

        def set_definition
          @definition = WorkflowDefinition.find(params[:id])
        end

        def definition_params
          params.require(:workflow_definition).permit(:name, :entity_type, :is_active)
        end
      end
    end
  end
end
