# Loads role seniority tiers from config/role_rank_tiers.yml.
#
# Why this exists: tier definitions used to be hardcoded in the Role model.
# Moving them to YAML lets devs adjust the labels, examples, and descriptions
# (which are UI copy, not logic) without touching Ruby.
#
# Behavior:
#   - Cached after first load in production/test (edit-then-restart cycle)
#   - Re-read on every call in development (edit-then-refresh cycle)
#
# Usage:
#   RoleRankTier.all                 → array of tier hashes (symbol keys)
#   RoleRankTier.label_for(rank: 35) → "Individual Contributor"
class RoleRankTier
  CONFIG_PATH = Rails.root.join("config/role_rank_tiers.yml").freeze

  class << self
    def all
      cached_tiers { load_from_yaml }
    end

    def label_for(rank:)
      tier = all.find { |t| rank >= t[:rank] } || all.last
      tier[:label]
    end

    # Reset the cache — used by tests or when the YAML has been edited
    # without a full app restart.
    def reset!
      @cache = nil
    end

    private

    def cached_tiers
      return yield if Rails.env.development?

      @cache ||= yield
    end

    def load_from_yaml
      unless File.exist?(CONFIG_PATH)
        raise "Missing #{CONFIG_PATH}. Seed tiers cannot be resolved."
      end

      data = YAML.safe_load_file(CONFIG_PATH, permitted_classes: [], aliases: true)
      tiers = data&.dig("tiers")
      raise "#{CONFIG_PATH} must define top-level `tiers:` array" unless tiers.is_a?(Array)

      tiers.map(&:deep_symbolize_keys).freeze
    end
  end
end
