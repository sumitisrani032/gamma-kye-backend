module Api
  module V1
    module Manage
      class DesignationsController < Api::BaseController
        before_action -> { authorize!("designation", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("designation", "create") }, only: [ :create ]
        before_action -> { authorize!("designation", "update") }, only: [ :update ]
        before_action -> { authorize!("designation", "delete") }, only: [ :destroy ]
        before_action :set_designation, only: [ :show, :update, :destroy ]

        def index
          render_success(designations: Designation.ordered.map { |d| DesignationSerializer.basic(d) })
        end

        def show
          render_success(designation: DesignationSerializer.basic(@designation))
        end

        def create
          designation = Designation.create!(designation_params)
          render_created(message: "Designation created", designation: DesignationSerializer.basic(designation))
        end

        def update
          @designation.update!(designation_params)
          render_success(message: "Designation updated", designation: DesignationSerializer.basic(@designation))
        end

        def destroy
          @designation.destroy!
          render_success(message: "Designation deleted")
        end

        private

        def set_designation = @designation = Designation.find(params[:id])

        def designation_params
          params.require(:designation).permit(:name, :code, :level, :description, :status)
        end
      end
    end
  end
end
