module Api
  module V1
    module Manage
      class LocationsController < Api::BaseController
        before_action -> { authorize!("location", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("location", "create") }, only: [ :create ]
        before_action -> { authorize!("location", "update") }, only: [ :update ]
        before_action -> { authorize!("location", "delete") }, only: [ :destroy ]
        before_action :set_location, only: [ :show, :update, :destroy ]

        def index
          render_success(locations: Location.all.map { |l| LocationSerializer.basic(l) })
        end

        def show
          render_success(location: LocationSerializer.detailed(@location))
        end

        def create
          location = Location.create!(location_params)
          render_created(message: "Location created", location: LocationSerializer.detailed(location))
        end

        def update
          @location.update!(location_params)
          render_success(message: "Location updated", location: LocationSerializer.detailed(@location))
        end

        def destroy
          @location.destroy!
          render_success(message: "Location deleted")
        end

        private

        def set_location
          @location = Location.find(params[:id])
        end

        def location_params
          params.require(:location).permit(:name, :code, :address, :city, :state, :country,
            :pincode, :timezone, :latitude, :longitude, :is_headquarters, :status)
        end
      end
    end
  end
end
