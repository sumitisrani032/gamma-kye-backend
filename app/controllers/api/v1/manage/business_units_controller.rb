module Api
  module V1
    module Manage
      class BusinessUnitsController < Api::BaseController
        before_action -> { authorize!("business_unit", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("business_unit", "create") }, only: [ :create ]
        before_action -> { authorize!("business_unit", "update") }, only: [ :update ]
        before_action -> { authorize!("business_unit", "delete") }, only: [ :destroy ]
        before_action :set_business_unit, only: [ :show, :update, :destroy ]

        def index
          render_success(business_units: BusinessUnit.all.map { |b| BusinessUnitSerializer.basic(b) })
        end

        def show
          render_success(business_unit: BusinessUnitSerializer.basic(@business_unit))
        end

        def create
          bu = BusinessUnit.create!(bu_params)
          render_created(message: "Business unit created", business_unit: BusinessUnitSerializer.basic(bu))
        end

        def update
          @business_unit.update!(bu_params)
          render_success(message: "Business unit updated", business_unit: BusinessUnitSerializer.basic(@business_unit))
        end

        def destroy
          @business_unit.destroy!
          render_success(message: "Business unit deleted")
        end

        private

        def set_business_unit = @business_unit = BusinessUnit.find(params[:id])

        def bu_params
          params.require(:business_unit).permit(:name, :code, :description, :company_id, :head_employee_id, :status)
        end
      end
    end
  end
end
