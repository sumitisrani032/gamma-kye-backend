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

ActiveRecord::Schema[8.1].define(version: 2026_04_13_070007) do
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
    t.uuid "tenant_id", null: false
    t.datetime "updated_at", null: false
    t.index ["tenant_id", "name"], name: "index_roles_on_tenant_id_and_name", unique: true
    t.index ["tenant_id"], name: "index_roles_on_tenant_id"
  end

  create_table "tenants", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "domain", limit: 255
    t.text "logo_url"
    t.string "name", limit: 255, null: false
    t.string "plan", default: "starter", null: false
    t.jsonb "settings", default: {}, null: false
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
    t.uuid "assigned_to_id", null: false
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
  add_foreign_key "audit_logs", "tenants"
  add_foreign_key "audit_logs", "users"
  add_foreign_key "notifications", "tenants"
  add_foreign_key "notifications", "users"
  add_foreign_key "refresh_tokens", "tenants"
  add_foreign_key "refresh_tokens", "users"
  add_foreign_key "role_permissions", "permissions"
  add_foreign_key "role_permissions", "roles"
  add_foreign_key "roles", "tenants"
  add_foreign_key "user_roles", "roles"
  add_foreign_key "user_roles", "tenants"
  add_foreign_key "user_roles", "users"
  add_foreign_key "users", "tenants"
  add_foreign_key "workflow_definitions", "tenants"
  add_foreign_key "workflow_instances", "tenants"
  add_foreign_key "workflow_instances", "users", column: "initiated_by_id"
  add_foreign_key "workflow_instances", "workflow_definitions"
  add_foreign_key "workflow_step_instances", "users", column: "assigned_to_id"
  add_foreign_key "workflow_step_instances", "workflow_instances"
  add_foreign_key "workflow_step_instances", "workflow_steps"
  add_foreign_key "workflow_steps", "workflow_definitions"
end
