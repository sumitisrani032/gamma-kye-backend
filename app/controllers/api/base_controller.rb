module Api
  class BaseController < ApplicationController
    include Authorizable
    include Paginatable

    rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable
    rescue_from ActionController::ParameterMissing, with: :render_bad_request

    private

    def render_created(data = nil, **kwargs)
      render_success(data, status: :created, **kwargs)
    end

    def render_validation_errors(record)
      render json: { errors: record.errors }, status: :unprocessable_entity
    end

    def render_not_found(_exception = nil)
      render_error("Not found", status: :not_found)
    end

    def render_unprocessable(exception)
      render json: { errors: exception.record.errors }, status: :unprocessable_entity
    end

    def render_bad_request(exception)
      render_error(exception.message, status: :bad_request)
    end
  end
end
