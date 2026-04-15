module Api
  module V1
    module Manage
      class OvertimeRulesController < Api::BaseController
        before_action -> { authorize!("overtime_rule", "read") }, only: [ :index, :show ]
        before_action -> { authorize!("overtime_rule", "create") }, only: [ :create ]
        before_action -> { authorize!("overtime_rule", "update") }, only: [ :update ]
        before_action :set_rule, only: [ :show, :update ]

        def index
          render_success(overtime_rules: OvertimeRule.all.map { |r|
            { id: r.id, name: r.name, threshold_hours: r.threshold_hours, rate_multiplier: r.rate_multiplier,
              max_daily_ot_hours: r.max_daily_ot_hours, max_monthly_ot_hours: r.max_monthly_ot_hours,
              applicable_on_holidays: r.applicable_on_holidays, holiday_rate_multiplier: r.holiday_rate_multiplier,
              is_active: r.is_active }
          })
        end

        def show
          render_success(overtime_rule: { id: @rule.id, name: @rule.name, threshold_hours: @rule.threshold_hours,
            rate_multiplier: @rule.rate_multiplier, max_daily_ot_hours: @rule.max_daily_ot_hours,
            max_monthly_ot_hours: @rule.max_monthly_ot_hours, applicable_on_holidays: @rule.applicable_on_holidays,
            holiday_rate_multiplier: @rule.holiday_rate_multiplier, is_active: @rule.is_active })
        end

        def create
          rule = OvertimeRule.create!(rule_params)
          render_created(message: "Overtime rule created")
        end

        def update
          @rule.update!(rule_params)
          render_success(message: "Overtime rule updated")
        end

        private

        def set_rule = @rule = OvertimeRule.find(params[:id])

        def rule_params
          params.require(:overtime_rule).permit(:name, :threshold_hours, :rate_multiplier,
            :max_daily_ot_hours, :max_monthly_ot_hours, :applicable_on_holidays,
            :holiday_rate_multiplier, :is_active)
        end
      end
    end
  end
end
