# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_04_20_140001) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"

  create_table "attachments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.uuid "entity_id"
    t.string "entity_type", limit: 100
    t.string "file_name", limit: 255, null: false
    t.bigint "file_size"
    t.string "file_type", limit: 50
    t.text "s3_key", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.uuid "uploaded_by_id", null: false
    t.index ["entity_type", "entity_id"], name: "idx_attachments_entity"
    t.index ["tenant_id"], name: "index_attachments_on_tenant_id"
    t.index ["uploaded_by_id"], name: "index_attachments_on_uploaded_by_id"
  end

  create_table "attendance_records", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "clock_in"
    t.datetime "clock_out"
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.decimal "effective_hours", precision: 5, scale: 2
    t.uuid "employee_id", null: false
    t.boolean "is_early_departure", default: false, null: false
    t.boolean "is_late", default: false, null: false
    t.boolean "is_regularized", default: false, null: false
    t.integer "late_minutes", default: 0
    t.integer "overtime_minutes", default: 0
    t.text "remarks"
    t.uuid "shift_id"
    t.string "source", limit: 20, default: "manual"
    t.string "status", limit: 20, default: "absent", null: false
    t.uuid "tenant_id", null: false
    t.decimal "total_hours", precision: 5, scale: 2
    t.datetime "updated_at", null: false
    t.string "work_mode", limit: 20, default: "office", null: false
    t.string "work_mode_source", limit: 20, default: "auto", null: false
    t.index ["date"], name: "index_attendance_records_on_date"
    t.index ["employee_id"], name: "index_attendance_records_on_employee_id"
    t.index ["shift_id"], name: "index_attendance_records_on_shift_id"
    t.index ["status"], name: "index_attendance_records_on_status"
    t.index ["tenant_id", "employee_id", "date"], name: "idx_attendance_records_unique", unique: true
    t.index ["tenant_id"], name: "index_attendance_records_on_tenant_id"
  end

  create_table "attendance_regularizations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "approved_at"
    t.uuid "approved_by_id"
    t.uuid "attendance_record_id", null: false
    t.datetime "created_at", null: false
    t.uuid "employee_id", null: false
    t.datetime "original_clock_in"
    t.datetime "original_clock_out"
    t.text "reason", null: false
    t.datetime "requested_clock_in", null: false
    t.datetime "requested_clock_out", null: false
    t.string "status", limit: 20, default: "pending", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.uuid "workflow_instance_id"
    t.index ["attendance_record_id"], name: "index_attendance_regularizations_on_attendance_record_id"
    t.index ["employee_id"], name: "index_attendance_regularizations_on_employee_id"
    t.index ["status"], name: "index_attendance_regularizations_on_status"
    t.index ["tenant_id"], name: "index_attendance_regularizations_on_tenant_id"
  end

  create_table "attendance_sessions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "attendance_record_id", null: false
    t.datetime "clock_in", null: false
    t.datetime "clock_out"
    t.datetime "created_at", null: false
    t.uuid "employee_id", null: false
    t.decimal "hours", precision: 5, scale: 2
    t.integer "session_number", default: 1, null: false
    t.string "source", limit: 20, default: "web"
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["attendance_record_id", "session_number"], name: "idx_att_sessions_record_number", unique: true
    t.index ["attendance_record_id"], name: "index_attendance_sessions_on_attendance_record_id"
    t.index ["employee_id"], name: "index_attendance_sessions_on_employee_id"
    t.index ["tenant_id"], name: "index_attendance_sessions_on_tenant_id"
  end

  create_table "attendance_summaries", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "days_absent", default: 0, null: false
    t.integer "days_half_day", default: 0, null: false
    t.integer "days_holiday", default: 0, null: false
    t.integer "days_on_leave", default: 0, null: false
    t.integer "days_present", default: 0, null: false
    t.integer "days_weekly_off", default: 0, null: false
    t.integer "early_exit_count", default: 0, null: false
    t.uuid "employee_id", null: false
    t.integer "late_count", default: 0, null: false
    t.integer "month", null: false
    t.uuid "tenant_id", null: false
    t.decimal "total_hours_worked", precision: 7, scale: 2, default: "0.0", null: false
    t.decimal "total_overtime_hours", precision: 7, scale: 2, default: "0.0", null: false
    t.integer "total_working_days", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "year", null: false
    t.index ["employee_id"], name: "index_attendance_summaries_on_employee_id"
    t.index ["tenant_id", "employee_id", "year", "month"], name: "idx_attendance_summaries_unique", unique: true
    t.index ["tenant_id"], name: "index_attendance_summaries_on_tenant_id"
  end

  create_table "audit_logs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "action", limit: 50, null: false
    t.jsonb "changes_data", default: {}, null: false
    t.datetime "created_at", null: false
    t.inet "ip_address"
    t.uuid "resource_id"
    t.string "resource_type", limit: 100, null: false
    t.uuid "tenant_id", null: false
    t.text "user_agent"
    t.uuid "user_id"
    t.index ["action"], name: "index_audit_logs_on_action"
    t.index ["created_at"], name: "index_audit_logs_on_created_at"
    t.index ["resource_type", "resource_id"], name: "idx_audit_logs_resource"
    t.index ["tenant_id"], name: "index_audit_logs_on_tenant_id"
    t.index ["user_id"], name: "index_audit_logs_on_user_id"
  end

  create_table "business_units", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", limit: 50
    t.uuid "company_id", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.uuid "head_employee_id"
    t.string "name", limit: 255, null: false
    t.string "status", limit: 20, default: "active", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_business_units_on_company_id"
    t.index ["tenant_id", "name"], name: "index_business_units_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_business_units_on_tenant_id"
  end

  create_table "comp_off_credits", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "approved_by_id"
    t.datetime "created_at", null: false
    t.decimal "days_credited", precision: 3, scale: 1, default: "1.0", null: false
    t.decimal "days_used", precision: 3, scale: 1, default: "0.0", null: false
    t.date "earned_date", null: false
    t.uuid "employee_id", null: false
    t.date "expires_at"
    t.text "reason", null: false
    t.string "status", limit: 20, default: "active", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_comp_off_credits_on_employee_id"
    t.index ["expires_at"], name: "index_comp_off_credits_on_expires_at"
    t.index ["status"], name: "index_comp_off_credits_on_status"
    t.index ["tenant_id", "employee_id"], name: "idx_comp_off_credits_employee"
    t.index ["tenant_id"], name: "index_comp_off_credits_on_tenant_id"
  end

  create_table "companies", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "address"
    t.string "city", limit: 100
    t.string "country", limit: 100, default: "India", null: false
    t.datetime "created_at", null: false
    t.string "email", limit: 255
    t.date "incorporation_date"
    t.boolean "is_primary", default: false, null: false
    t.string "legal_name", limit: 255
    t.text "logo_url"
    t.string "name", limit: 255, null: false
    t.string "phone", limit: 20
    t.string "pincode", limit: 20
    t.string "registration_number", limit: 100
    t.string "state", limit: 100
    t.string "status", limit: 20, default: "active", null: false
    t.string "tax_id", limit: 100
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.string "website", limit: 255
    t.index ["tenant_id", "name"], name: "index_companies_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_companies_on_tenant_id"
  end

  create_table "departments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", limit: 50
    t.uuid "company_id", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.uuid "head_employee_id"
    t.string "name", limit: 255, null: false
    t.uuid "parent_department_id"
    t.string "status", limit: 20, default: "active", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_departments_on_company_id"
    t.index ["parent_department_id"], name: "index_departments_on_parent_department_id"
    t.index ["tenant_id", "company_id", "name"], name: "idx_departments_tenant_company_name", unique: true
    t.index ["tenant_id"], name: "index_departments_on_tenant_id"
  end

  create_table "designations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", limit: 50
    t.datetime "created_at", null: false
    t.text "description"
    t.integer "level"
    t.string "name", limit: 255, null: false
    t.string "status", limit: 20, default: "active", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "name"], name: "index_designations_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_designations_on_tenant_id"
  end

  create_table "document_requirements", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "allowed_file_types", limit: 255
    t.jsonb "applicable_ids", default: [], null: false
    t.string "applicable_to", limit: 20, default: "all", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "document_type", limit: 50, null: false
    t.boolean "has_expiry", default: false, null: false
    t.boolean "is_active", default: true, null: false
    t.boolean "is_mandatory", default: true, null: false
    t.integer "max_file_size_mb"
    t.string "name", limit: 255, null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["document_type"], name: "index_document_requirements_on_document_type"
    t.index ["tenant_id", "name"], name: "idx_doc_requirements_tenant_name", unique: true
    t.index ["tenant_id"], name: "index_document_requirements_on_tenant_id"
  end

  create_table "employee_bank_details", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "account_number", limit: 50, null: false
    t.string "account_type", limit: 20, default: "savings", null: false
    t.string "bank_name", limit: 255, null: false
    t.string "branch_name", limit: 255
    t.datetime "created_at", null: false
    t.uuid "employee_id", null: false
    t.string "ifsc_code", limit: 20, null: false
    t.boolean "is_primary", default: false, null: false
    t.string "status", limit: 20, default: "active", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_employee_bank_details_on_employee_id"
    t.index ["tenant_id", "employee_id", "account_number"], name: "idx_emp_bank_tenant_employee_account", unique: true
    t.index ["tenant_id"], name: "index_employee_bank_details_on_tenant_id"
  end

  create_table "employee_custom_field_definitions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "display_order", default: 0
    t.string "field_key", limit: 100, null: false
    t.string "field_name", limit: 255, null: false
    t.string "field_type", limit: 20, null: false
    t.boolean "is_active", default: true, null: false
    t.boolean "is_required", default: false, null: false
    t.jsonb "options", default: [], null: false
    t.string "section", limit: 50, default: "custom"
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "field_key"], name: "idx_emp_custom_fields_tenant_key", unique: true
    t.index ["tenant_id"], name: "index_employee_custom_field_definitions_on_tenant_id"
  end

  create_table "employee_custom_field_values", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.uuid "employee_id", null: false
    t.uuid "field_definition_id", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.text "value"
    t.index ["employee_id"], name: "index_employee_custom_field_values_on_employee_id"
    t.index ["field_definition_id"], name: "index_employee_custom_field_values_on_field_definition_id"
    t.index ["tenant_id", "employee_id", "field_definition_id"], name: "idx_emp_custom_values_unique", unique: true
    t.index ["tenant_id"], name: "index_employee_custom_field_values_on_tenant_id"
  end

  create_table "employee_documents", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "attachment_id", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "document_name", limit: 255, null: false
    t.uuid "document_requirement_id"
    t.string "document_type", limit: 50, null: false
    t.uuid "employee_id", null: false
    t.datetime "expires_at"
    t.text "rejection_reason"
    t.string "status", limit: 20, default: "pending", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.boolean "verified", default: false, null: false
    t.datetime "verified_at"
    t.uuid "verified_by_id"
    t.index ["attachment_id"], name: "index_employee_documents_on_attachment_id"
    t.index ["document_requirement_id"], name: "index_employee_documents_on_document_requirement_id"
    t.index ["document_type"], name: "index_employee_documents_on_document_type"
    t.index ["employee_id"], name: "index_employee_documents_on_employee_id"
    t.index ["status"], name: "index_employee_documents_on_status"
    t.index ["tenant_id", "employee_id", "document_requirement_id"], name: "idx_emp_docs_tenant_emp_req", unique: true, where: "(document_requirement_id IS NOT NULL)"
    t.index ["tenant_id"], name: "index_employee_documents_on_tenant_id"
  end

  create_table "employee_lifecycle_events", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.date "effective_date", null: false
    t.uuid "employee_id", null: false
    t.date "event_date", null: false
    t.string "event_type", limit: 50, null: false
    t.jsonb "new_data", default: {}, null: false
    t.uuid "performed_by_id"
    t.jsonb "previous_data", default: {}, null: false
    t.text "remarks"
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.uuid "workflow_instance_id"
    t.index ["employee_id"], name: "index_employee_lifecycle_events_on_employee_id"
    t.index ["event_date"], name: "index_employee_lifecycle_events_on_event_date"
    t.index ["event_type"], name: "index_employee_lifecycle_events_on_event_type"
    t.index ["tenant_id"], name: "index_employee_lifecycle_events_on_tenant_id"
  end

  create_table "employee_personal_details", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "aadhaar_number", limit: 20
    t.datetime "created_at", null: false
    t.text "current_address"
    t.string "current_city", limit: 100
    t.string "current_country", limit: 100
    t.string "current_pincode", limit: 20
    t.string "current_state", limit: 100
    t.string "emergency_contact_name", limit: 200
    t.string "emergency_contact_phone", limit: 20
    t.string "emergency_contact_relation", limit: 50
    t.uuid "employee_id", null: false
    t.string "pan_number", limit: 20
    t.date "passport_expiry"
    t.string "passport_number", limit: 20
    t.text "permanent_address"
    t.string "permanent_city", limit: 100
    t.string "permanent_country", limit: 100
    t.string "permanent_pincode", limit: 20
    t.string "permanent_state", limit: 100
    t.uuid "tenant_id", null: false
    t.string "uan_number", limit: 20
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_employee_personal_details_on_employee_id"
    t.index ["tenant_id", "employee_id"], name: "idx_emp_personal_details_tenant_employee", unique: true
    t.index ["tenant_id"], name: "index_employee_personal_details_on_tenant_id"
  end

  create_table "employees", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "blood_group", limit: 10
    t.uuid "business_unit_id"
    t.uuid "company_id", null: false
    t.datetime "created_at", null: false
    t.date "date_of_birth"
    t.date "date_of_confirmation"
    t.date "date_of_exit"
    t.date "date_of_joining", null: false
    t.uuid "department_id"
    t.uuid "designation_id"
    t.string "email_official", limit: 255, null: false
    t.string "email_personal", limit: 255
    t.string "employee_number", limit: 50, null: false
    t.string "employment_status", limit: 20, default: "active", null: false
    t.string "employment_type", limit: 20, default: "full_time", null: false
    t.text "exit_reason"
    t.string "first_name", limit: 100, null: false
    t.string "gender", limit: 20
    t.uuid "grade_id"
    t.string "last_name", limit: 100, null: false
    t.uuid "location_id"
    t.string "marital_status", limit: 20
    t.string "middle_name", limit: 100
    t.string "nationality", limit: 50, default: "Indian"
    t.integer "notice_period_days", default: 0
    t.string "onboarding_status", limit: 20, default: "invited"
    t.string "phone", limit: 20
    t.date "probation_end_date"
    t.text "profile_photo_url"
    t.uuid "reporting_manager_id"
    t.string "status", limit: 20, default: "active", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.string "work_mode", limit: 20, default: "office", null: false
    t.index ["business_unit_id"], name: "index_employees_on_business_unit_id"
    t.index ["company_id"], name: "index_employees_on_company_id"
    t.index ["date_of_joining"], name: "index_employees_on_date_of_joining"
    t.index ["department_id"], name: "index_employees_on_department_id"
    t.index ["designation_id"], name: "index_employees_on_designation_id"
    t.index ["employment_status"], name: "index_employees_on_employment_status"
    t.index ["grade_id"], name: "index_employees_on_grade_id"
    t.index ["location_id"], name: "index_employees_on_location_id"
    t.index ["onboarding_status"], name: "index_employees_on_onboarding_status"
    t.index ["reporting_manager_id"], name: "index_employees_on_reporting_manager_id"
    t.index ["tenant_id", "employee_number"], name: "index_employees_on_tenant_id_and_employee_number", unique: true
    t.index ["tenant_id", "user_id"], name: "index_employees_on_tenant_id_and_user_id", unique: true
    t.index ["tenant_id"], name: "index_employees_on_tenant_id"
    t.index ["user_id"], name: "index_employees_on_user_id"
    t.index ["work_mode"], name: "index_employees_on_work_mode"
  end

  create_table "grades", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", limit: 20
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", limit: 100, null: false
    t.integer "rank", null: false
    t.string "status", limit: 20, default: "active", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "name"], name: "index_grades_on_tenant_id_and_name", unique: true
    t.index ["tenant_id", "rank"], name: "index_grades_on_tenant_id_and_rank", unique: true
    t.index ["tenant_id"], name: "index_grades_on_tenant_id"
  end

  create_table "holiday_calendars", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "is_active", default: true, null: false
    t.uuid "location_id"
    t.string "name", limit: 255, null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.integer "year", null: false
    t.index ["location_id"], name: "index_holiday_calendars_on_location_id"
    t.index ["tenant_id", "location_id", "year"], name: "idx_holiday_calendars_unique", unique: true
    t.index ["tenant_id"], name: "index_holiday_calendars_on_tenant_id"
  end

  create_table "holidays", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.text "description"
    t.uuid "holiday_calendar_id", null: false
    t.string "holiday_type", limit: 20, default: "mandatory", null: false
    t.boolean "is_half_day", default: false, null: false
    t.string "name", limit: 255, null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["holiday_calendar_id"], name: "index_holidays_on_holiday_calendar_id"
    t.index ["tenant_id", "holiday_calendar_id", "date"], name: "idx_holidays_unique", unique: true
    t.index ["tenant_id"], name: "index_holidays_on_tenant_id"
  end

  create_table "leave_balances", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.decimal "accrued", precision: 5, scale: 1, default: "0.0", null: false
    t.decimal "adjusted", precision: 5, scale: 1, default: "0.0", null: false
    t.decimal "balance", precision: 5, scale: 1, default: "0.0", null: false
    t.decimal "carry_forwarded", precision: 5, scale: 1, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.uuid "employee_id", null: false
    t.decimal "entitled", precision: 5, scale: 1, default: "0.0", null: false
    t.uuid "leave_type_id", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.decimal "used", precision: 5, scale: 1, default: "0.0", null: false
    t.integer "year", null: false
    t.index ["employee_id"], name: "index_leave_balances_on_employee_id"
    t.index ["leave_type_id"], name: "index_leave_balances_on_leave_type_id"
    t.index ["tenant_id", "employee_id", "leave_type_id", "year"], name: "idx_leave_balances_unique", unique: true
    t.index ["tenant_id"], name: "index_leave_balances_on_tenant_id"
  end

  create_table "leave_policies", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "accrual_type", limit: 20, default: "annual", null: false
    t.integer "advance_days_required", default: 0
    t.decimal "annual_quota", precision: 5, scale: 1, null: false
    t.jsonb "applicable_ids", default: [], null: false
    t.string "applicable_to", limit: 20, default: "all", null: false
    t.datetime "created_at", null: false
    t.date "effective_from", null: false
    t.date "effective_to"
    t.boolean "is_active", default: true, null: false
    t.uuid "leave_type_id", null: false
    t.decimal "max_days_per_request", precision: 5, scale: 1
    t.decimal "min_days_per_request", precision: 3, scale: 1
    t.decimal "monthly_accrual", precision: 5, scale: 2
    t.string "name", limit: 255, null: false
    t.boolean "prorate_on_exit", default: true, null: false
    t.boolean "prorate_on_joining", default: true, null: false
    t.string "proration_basis", limit: 20, default: "calendar_days"
    t.boolean "requires_approval", default: true, null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["leave_type_id"], name: "index_leave_policies_on_leave_type_id"
    t.index ["tenant_id", "leave_type_id", "name"], name: "idx_leave_policies_unique", unique: true
    t.index ["tenant_id"], name: "index_leave_policies_on_tenant_id"
  end

  create_table "leave_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "approved_at"
    t.uuid "approved_by_id"
    t.text "cancellation_reason"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.uuid "employee_id", null: false
    t.date "end_date", null: false
    t.string "end_half", limit: 15
    t.uuid "leave_type_id", null: false
    t.decimal "number_of_days", precision: 5, scale: 1, null: false
    t.text "reason"
    t.date "start_date", null: false
    t.string "start_half", limit: 15
    t.string "status", limit: 20, default: "pending", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.uuid "workflow_instance_id"
    t.index ["employee_id"], name: "index_leave_requests_on_employee_id"
    t.index ["leave_type_id"], name: "index_leave_requests_on_leave_type_id"
    t.index ["start_date", "end_date"], name: "idx_leave_requests_dates"
    t.index ["status"], name: "index_leave_requests_on_status"
    t.index ["tenant_id"], name: "index_leave_requests_on_tenant_id"
  end

  create_table "leave_types", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", limit: 20, null: false
    t.string "color_code", limit: 10
    t.datetime "created_at", null: false
    t.text "description"
    t.string "gender_applicable", limit: 20
    t.boolean "is_active", default: true, null: false
    t.boolean "is_carry_forward", default: false, null: false
    t.boolean "is_encashable", default: false, null: false
    t.boolean "is_half_day_allowed", default: true, null: false
    t.boolean "is_negative_balance_allowed", default: false, null: false
    t.boolean "is_paid", default: true, null: false
    t.decimal "max_carry_forward_days", precision: 5, scale: 1, default: "0.0"
    t.integer "max_consecutive_days"
    t.decimal "max_encashment_days", precision: 5, scale: 1, default: "0.0"
    t.decimal "max_negative_days", precision: 5, scale: 1, default: "0.0"
    t.integer "min_days_before_application", default: 0
    t.string "name", limit: 100, null: false
    t.boolean "requires_attachment", default: false, null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "code"], name: "index_leave_types_on_tenant_id_and_code", unique: true
    t.index ["tenant_id", "name"], name: "index_leave_types_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_leave_types_on_tenant_id"
  end

  create_table "locations", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "address"
    t.string "city", limit: 100
    t.string "code", limit: 50
    t.string "country", limit: 100, default: "India", null: false
    t.datetime "created_at", null: false
    t.boolean "is_headquarters", default: false, null: false
    t.decimal "latitude", precision: 10, scale: 7
    t.decimal "longitude", precision: 10, scale: 7
    t.string "name", limit: 255, null: false
    t.string "pincode", limit: 20
    t.string "state", limit: 100
    t.string "status", limit: 20, default: "active", null: false
    t.uuid "tenant_id", null: false
    t.string "timezone", limit: 50, default: "Asia/Kolkata", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "name"], name: "index_locations_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_locations_on_tenant_id"
  end

  create_table "notifications", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "body"
    t.datetime "created_at", null: false
    t.boolean "is_read", default: false, null: false
    t.string "notification_type", limit: 50, null: false
    t.datetime "read_at"
    t.uuid "reference_id"
    t.string "reference_type", limit: 100
    t.uuid "tenant_id", null: false
    t.string "title", limit: 255, null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.index ["reference_type", "reference_id"], name: "idx_notifications_reference"
    t.index ["tenant_id"], name: "index_notifications_on_tenant_id"
    t.index ["user_id", "is_read"], name: "idx_notifications_user_read"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "overtime_records", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "approved_by_id"
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.uuid "employee_id", null: false
    t.boolean "is_holiday_ot", default: false, null: false
    t.decimal "overtime_hours", precision: 5, scale: 2, null: false
    t.uuid "overtime_rule_id", null: false
    t.decimal "rate_multiplier", precision: 4, scale: 2, null: false
    t.string "status", limit: 20, default: "computed", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_overtime_records_on_employee_id"
    t.index ["overtime_rule_id"], name: "index_overtime_records_on_overtime_rule_id"
    t.index ["status"], name: "index_overtime_records_on_status"
    t.index ["tenant_id", "employee_id", "date"], name: "idx_overtime_records_unique", unique: true
    t.index ["tenant_id"], name: "index_overtime_records_on_tenant_id"
  end

  create_table "overtime_rules", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "applicable_on_holidays", default: true, null: false
    t.datetime "created_at", null: false
    t.decimal "holiday_rate_multiplier", precision: 4, scale: 2, default: "2.0"
    t.boolean "is_active", default: true, null: false
    t.decimal "max_daily_ot_hours", precision: 4, scale: 2
    t.decimal "max_monthly_ot_hours", precision: 5, scale: 2
    t.string "name", limit: 255, null: false
    t.decimal "rate_multiplier", precision: 4, scale: 2, default: "1.5", null: false
    t.uuid "tenant_id", null: false
    t.decimal "threshold_hours", precision: 4, scale: 2, null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "name"], name: "index_overtime_rules_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_overtime_rules_on_tenant_id"
  end

  create_table "permissions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "action", limit: 50, null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "resource", limit: 100, null: false
    t.string "scope", limit: 20, default: "self", null: false
    t.datetime "updated_at", null: false
    t.index ["resource", "action", "scope"], name: "index_permissions_on_resource_and_action_and_scope", unique: true
    t.index ["resource"], name: "index_permissions_on_resource"
  end

  create_table "policy_acknowledgements", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "acknowledged_at"
    t.datetime "created_at", null: false
    t.uuid "employee_id", null: false
    t.text "ip_address"
    t.uuid "policy_document_id", null: false
    t.string "status", limit: 20, default: "pending", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_policy_acknowledgements_on_employee_id"
    t.index ["policy_document_id"], name: "index_policy_acknowledgements_on_policy_document_id"
    t.index ["status"], name: "index_policy_acknowledgements_on_status"
    t.index ["tenant_id", "policy_document_id", "employee_id"], name: "idx_policy_acks_unique", unique: true
    t.index ["tenant_id"], name: "index_policy_acknowledgements_on_tenant_id"
  end

  create_table "policy_documents", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.boolean "acknowledgement_required", default: false, null: false
    t.jsonb "applicable_ids", default: [], null: false
    t.string "applicable_to", limit: 20, default: "all", null: false
    t.uuid "attachment_id", null: false
    t.string "category", limit: 50, null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.date "effective_date"
    t.date "expiry_date"
    t.uuid "previous_version_id"
    t.datetime "published_at"
    t.uuid "published_by_id"
    t.string "status", limit: 20, default: "draft", null: false
    t.uuid "tenant_id", null: false
    t.string "title", limit: 255, null: false
    t.datetime "updated_at", null: false
    t.integer "version_number", default: 1, null: false
    t.index ["attachment_id"], name: "index_policy_documents_on_attachment_id"
    t.index ["category"], name: "index_policy_documents_on_category"
    t.index ["status"], name: "index_policy_documents_on_status"
    t.index ["tenant_id", "title", "version_number"], name: "idx_policy_docs_tenant_title_version", unique: true
    t.index ["tenant_id"], name: "index_policy_documents_on_tenant_id"
  end

  create_table "refresh_tokens", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "ip_address"
    t.datetime "revoked_at"
    t.uuid "tenant_id", null: false
    t.string "token_digest", null: false
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.uuid "user_id", null: false
    t.index ["expires_at"], name: "index_refresh_tokens_on_expires_at"
    t.index ["tenant_id"], name: "index_refresh_tokens_on_tenant_id"
    t.index ["token_digest"], name: "index_refresh_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_refresh_tokens_on_user_id"
  end

  create_table "role_permissions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.uuid "permission_id", null: false
    t.uuid "role_id", null: false
    t.datetime "updated_at", null: false
    t.index ["permission_id"], name: "index_role_permissions_on_permission_id"
    t.index ["role_id", "permission_id"], name: "index_role_permissions_on_role_id_and_permission_id", unique: true
    t.index ["role_id"], name: "index_role_permissions_on_role_id"
  end

  create_table "roles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.boolean "is_system_role", default: false, null: false
    t.string "name", limit: 100, null: false
    t.integer "rank", default: 0, null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "name"], name: "index_roles_on_tenant_id_and_name", unique: true
    t.index ["tenant_id", "rank"], name: "index_roles_on_tenant_id_and_rank"
    t.index ["tenant_id"], name: "index_roles_on_tenant_id"
  end

  create_table "shift_assignments", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "assigned_by_id"
    t.datetime "created_at", null: false
    t.date "effective_from", null: false
    t.date "effective_to"
    t.uuid "employee_id", null: false
    t.uuid "shift_id", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_shift_assignments_on_employee_id"
    t.index ["shift_id"], name: "index_shift_assignments_on_shift_id"
    t.index ["tenant_id", "employee_id", "effective_from"], name: "idx_shift_assignments_unique"
    t.index ["tenant_id"], name: "index_shift_assignments_on_tenant_id"
  end

  create_table "shifts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "code", limit: 20
    t.datetime "created_at", null: false
    t.time "end_time", null: false
    t.decimal "full_day_hours", precision: 4, scale: 2, null: false
    t.integer "grace_minutes", default: 0, null: false
    t.decimal "half_day_hours", precision: 4, scale: 2
    t.boolean "is_active", default: true, null: false
    t.boolean "is_default", default: false, null: false
    t.boolean "is_flexible", default: false, null: false
    t.boolean "is_night_shift", default: false, null: false
    t.decimal "min_hours", precision: 4, scale: 2
    t.string "name", limit: 255, null: false
    t.time "start_time", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.jsonb "weekly_offs", default: ["saturday", "sunday"], null: false
    t.index ["tenant_id", "name"], name: "index_shifts_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_shifts_on_tenant_id"
  end

  create_table "tenants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "domain", limit: 255
    t.text "logo_url"
    t.string "name", limit: 255, null: false
    t.string "plan", default: "starter", null: false
    t.jsonb "settings", default: {}, null: false
    t.datetime "setup_completed_at"
    t.jsonb "setup_steps", default: {}, null: false
    t.string "status", default: "trial", null: false
    t.string "subdomain", limit: 100, null: false
    t.datetime "updated_at", null: false
    t.index ["domain"], name: "index_tenants_on_domain", unique: true, where: "(domain IS NOT NULL)"
    t.index ["status"], name: "index_tenants_on_status"
    t.index ["subdomain"], name: "index_tenants_on_subdomain", unique: true
  end

  create_table "user_roles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "assigned_at", default: -> { "now()" }, null: false
    t.datetime "created_at", null: false
    t.uuid "role_id", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.uuid "user_id", null: false
    t.index ["role_id"], name: "index_user_roles_on_role_id"
    t.index ["tenant_id"], name: "index_user_roles_on_tenant_id"
    t.index ["user_id", "role_id"], name: "index_user_roles_on_user_id_and_role_id", unique: true
    t.index ["user_id"], name: "index_user_roles_on_user_id"
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", limit: 255, null: false
    t.string "first_name", limit: 100, null: false
    t.datetime "last_login_at"
    t.string "last_name", limit: 100, null: false
    t.boolean "mfa_enabled", default: false, null: false
    t.string "mfa_secret", limit: 255
    t.string "password_digest", limit: 255, null: false
    t.string "status", default: "active", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["status"], name: "index_users_on_status"
    t.index ["tenant_id", "email"], name: "index_users_on_tenant_id_and_email", unique: true
    t.index ["tenant_id"], name: "index_users_on_tenant_id"
  end

  create_table "wfh_policies", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.jsonb "allowed_days", default: [], null: false
    t.boolean "allowed_on_probation", default: false, null: false
    t.jsonb "applicable_ids", default: [], null: false
    t.string "applicable_to", limit: 20, default: "all", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.date "effective_from", null: false
    t.date "effective_to"
    t.boolean "is_active", default: true, null: false
    t.integer "max_wfh_per_month", default: 0, null: false
    t.integer "min_days_advance", default: 0, null: false
    t.string "name", limit: 100, null: false
    t.integer "priority", default: 0, null: false
    t.boolean "requires_approval", default: true, null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "is_active"], name: "index_wfh_policies_on_tenant_id_and_is_active"
    t.index ["tenant_id", "name"], name: "index_wfh_policies_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_wfh_policies_on_tenant_id"
  end

  create_table "wfh_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "approved_at"
    t.text "cancellation_reason"
    t.datetime "cancelled_at"
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.uuid "employee_id", null: false
    t.text "reason"
    t.string "status", limit: 20, default: "pending", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.uuid "wfh_policy_id"
    t.uuid "workflow_instance_id"
    t.index ["date"], name: "index_wfh_requests_on_date"
    t.index ["employee_id"], name: "index_wfh_requests_on_employee_id"
    t.index ["status"], name: "index_wfh_requests_on_status"
    t.index ["tenant_id", "employee_id", "date"], name: "idx_wfh_requests_active_unique", unique: true, where: "((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying])::text[]))"
    t.index ["tenant_id"], name: "index_wfh_requests_on_tenant_id"
    t.index ["wfh_policy_id"], name: "index_wfh_requests_on_wfh_policy_id"
    t.index ["workflow_instance_id"], name: "index_wfh_requests_on_workflow_instance_id"
  end

  create_table "workflow_definitions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "entity_type", limit: 100, null: false
    t.boolean "is_active", default: true, null: false
    t.string "name", limit: 255, null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "entity_type"], name: "idx_workflow_defs_tenant_entity"
    t.index ["tenant_id"], name: "index_workflow_definitions_on_tenant_id"
  end

  create_table "workflow_instances", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.integer "current_step_order", default: 1, null: false
    t.uuid "entity_id", null: false
    t.string "entity_type", limit: 100, null: false
    t.uuid "initiated_by_id", null: false
    t.string "status", limit: 20, default: "pending", null: false
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.uuid "workflow_definition_id", null: false
    t.index ["entity_type", "entity_id"], name: "idx_workflow_instances_entity"
    t.index ["initiated_by_id"], name: "index_workflow_instances_on_initiated_by_id"
    t.index ["status"], name: "index_workflow_instances_on_status"
    t.index ["tenant_id"], name: "index_workflow_instances_on_tenant_id"
    t.index ["workflow_definition_id"], name: "index_workflow_instances_on_workflow_definition_id"
  end

  create_table "workflow_step_instances", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "acted_at"
    t.uuid "assigned_to_id"
    t.text "comments"
    t.datetime "created_at", null: false
    t.string "status", limit: 20, default: "pending", null: false
    t.datetime "updated_at", null: false
    t.uuid "workflow_instance_id", null: false
    t.uuid "workflow_step_id", null: false
    t.index ["assigned_to_id"], name: "index_workflow_step_instances_on_assigned_to_id"
    t.index ["status"], name: "index_workflow_step_instances_on_status"
    t.index ["workflow_instance_id"], name: "index_workflow_step_instances_on_workflow_instance_id"
    t.index ["workflow_step_id"], name: "index_workflow_step_instances_on_workflow_step_id"
  end

  create_table "workflow_steps", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "action_on_reject", limit: 20, default: "terminate", null: false
    t.string "approver_type", limit: 50, null: false
    t.string "approver_value", limit: 255
    t.integer "auto_escalation_hours"
    t.datetime "created_at", null: false
    t.integer "step_order", null: false
    t.datetime "updated_at", null: false
    t.uuid "workflow_definition_id", null: false
    t.index ["workflow_definition_id", "step_order"], name: "idx_workflow_steps_def_order", unique: true
    t.index ["workflow_definition_id"], name: "index_workflow_steps_on_workflow_definition_id"
  end

  add_foreign_key "attachments", "tenants"
  add_foreign_key "attachments", "users", column: "uploaded_by_id"
  add_foreign_key "attendance_records", "employees"
  add_foreign_key "attendance_records", "shifts"
  add_foreign_key "attendance_records", "tenants"
  add_foreign_key "attendance_regularizations", "attendance_records"
  add_foreign_key "attendance_regularizations", "employees"
  add_foreign_key "attendance_regularizations", "tenants"
  add_foreign_key "attendance_regularizations", "users", column: "approved_by_id"
  add_foreign_key "attendance_regularizations", "workflow_instances"
  add_foreign_key "attendance_sessions", "attendance_records"
  add_foreign_key "attendance_sessions", "employees"
  add_foreign_key "attendance_sessions", "tenants"
  add_foreign_key "attendance_summaries", "employees"
  add_foreign_key "attendance_summaries", "tenants"
  add_foreign_key "audit_logs", "tenants"
  add_foreign_key "audit_logs", "users"
  add_foreign_key "business_units", "companies"
  add_foreign_key "business_units", "employees", column: "head_employee_id"
  add_foreign_key "business_units", "tenants"
  add_foreign_key "comp_off_credits", "employees"
  add_foreign_key "comp_off_credits", "tenants"
  add_foreign_key "comp_off_credits", "users", column: "approved_by_id"
  add_foreign_key "companies", "tenants"
  add_foreign_key "departments", "companies"
  add_foreign_key "departments", "departments", column: "parent_department_id"
  add_foreign_key "departments", "employees", column: "head_employee_id"
  add_foreign_key "departments", "tenants"
  add_foreign_key "designations", "tenants"
  add_foreign_key "document_requirements", "tenants"
  add_foreign_key "employee_bank_details", "employees"
  add_foreign_key "employee_bank_details", "tenants"
  add_foreign_key "employee_custom_field_definitions", "tenants"
  add_foreign_key "employee_custom_field_values", "employee_custom_field_definitions", column: "field_definition_id"
  add_foreign_key "employee_custom_field_values", "employees"
  add_foreign_key "employee_custom_field_values", "tenants"
  add_foreign_key "employee_documents", "attachments"
  add_foreign_key "employee_documents", "document_requirements"
  add_foreign_key "employee_documents", "employees"
  add_foreign_key "employee_documents", "tenants"
  add_foreign_key "employee_documents", "users", column: "verified_by_id"
  add_foreign_key "employee_lifecycle_events", "employees"
  add_foreign_key "employee_lifecycle_events", "tenants"
  add_foreign_key "employee_lifecycle_events", "users", column: "performed_by_id"
  add_foreign_key "employee_lifecycle_events", "workflow_instances"
  add_foreign_key "employee_personal_details", "employees"
  add_foreign_key "employee_personal_details", "tenants"
  add_foreign_key "employees", "business_units"
  add_foreign_key "employees", "companies"
  add_foreign_key "employees", "departments"
  add_foreign_key "employees", "designations"
  add_foreign_key "employees", "employees", column: "reporting_manager_id"
  add_foreign_key "employees", "grades"
  add_foreign_key "employees", "locations"
  add_foreign_key "employees", "tenants"
  add_foreign_key "employees", "users"
  add_foreign_key "grades", "tenants"
  add_foreign_key "holiday_calendars", "locations"
  add_foreign_key "holiday_calendars", "tenants"
  add_foreign_key "holidays", "holiday_calendars"
  add_foreign_key "holidays", "tenants"
  add_foreign_key "leave_balances", "employees"
  add_foreign_key "leave_balances", "leave_types"
  add_foreign_key "leave_balances", "tenants"
  add_foreign_key "leave_policies", "leave_types"
  add_foreign_key "leave_policies", "tenants"
  add_foreign_key "leave_requests", "employees"
  add_foreign_key "leave_requests", "leave_types"
  add_foreign_key "leave_requests", "tenants"
  add_foreign_key "leave_requests", "users", column: "approved_by_id"
  add_foreign_key "leave_requests", "workflow_instances"
  add_foreign_key "leave_types", "tenants"
  add_foreign_key "locations", "tenants"
  add_foreign_key "notifications", "tenants"
  add_foreign_key "notifications", "users"
  add_foreign_key "overtime_records", "employees"
  add_foreign_key "overtime_records", "overtime_rules"
  add_foreign_key "overtime_records", "tenants"
  add_foreign_key "overtime_records", "users", column: "approved_by_id"
  add_foreign_key "overtime_rules", "tenants"
  add_foreign_key "policy_acknowledgements", "employees"
  add_foreign_key "policy_acknowledgements", "policy_documents"
  add_foreign_key "policy_acknowledgements", "tenants"
  add_foreign_key "policy_documents", "attachments"
  add_foreign_key "policy_documents", "policy_documents", column: "previous_version_id"
  add_foreign_key "policy_documents", "tenants"
  add_foreign_key "policy_documents", "users", column: "published_by_id"
  add_foreign_key "refresh_tokens", "tenants"
  add_foreign_key "refresh_tokens", "users"
  add_foreign_key "role_permissions", "permissions"
  add_foreign_key "role_permissions", "roles"
  add_foreign_key "roles", "tenants"
  add_foreign_key "shift_assignments", "employees"
  add_foreign_key "shift_assignments", "shifts"
  add_foreign_key "shift_assignments", "tenants"
  add_foreign_key "shift_assignments", "users", column: "assigned_by_id"
  add_foreign_key "shifts", "tenants"
  add_foreign_key "user_roles", "roles"
  add_foreign_key "user_roles", "tenants"
  add_foreign_key "user_roles", "users"
  add_foreign_key "users", "tenants"
  add_foreign_key "wfh_policies", "tenants"
  add_foreign_key "wfh_requests", "employees"
  add_foreign_key "wfh_requests", "tenants"
  add_foreign_key "wfh_requests", "wfh_policies"
  add_foreign_key "wfh_requests", "workflow_instances"
  add_foreign_key "workflow_definitions", "tenants"
  add_foreign_key "workflow_instances", "tenants"
  add_foreign_key "workflow_instances", "users", column: "initiated_by_id"
  add_foreign_key "workflow_instances", "workflow_definitions"
  add_foreign_key "workflow_step_instances", "users", column: "assigned_to_id"
  add_foreign_key "workflow_step_instances", "workflow_instances"
  add_foreign_key "workflow_step_instances", "workflow_steps"
  add_foreign_key "workflow_steps", "workflow_definitions"
end
