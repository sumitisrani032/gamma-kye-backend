module Api
  module V1
    module Manage
      class GradesController < Api::BaseController
        before_action -> { authorize!("grade", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("grade", "create") }, only: [ :create ]
        before_action -> { authorize!("grade", "update") }, only: [ :update ]
        before_action -> { authorize!("grade", "delete") }, only: [ :destroy ]
        before_action :set_grade, only: [ :show, :update, :destroy ]

        def index
          render_success(grades: Grade.ordered.map { |g| GradeSerializer.basic(g) })
        end

        def show
          render_success(grade: GradeSerializer.basic(@grade))
        end

        def create
          grade = Grade.create!(grade_params)
          render_created(message: "Grade created", grade: GradeSerializer.basic(grade))
        end

        def update
          @grade.update!(grade_params)
          render_success(message: "Grade updated", grade: GradeSerializer.basic(@grade))
        end

        def destroy
          @grade.destroy!
          render_success(message: "Grade deleted")
        end

        private

        def set_grade = @grade = Grade.find(params[:id])

        def grade_params
          params.require(:grade).permit(:name, :code, :rank, :description, :status)
        end
      end
    end
  end
end
