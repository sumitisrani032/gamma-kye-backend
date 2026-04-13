Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    base_domain = ENV.fetch("BASE_DOMAIN", "lvh.me")
    cors_origins = ENV.fetch("CORS_ORIGINS", "http://localhost:5173,http://localhost:3000")
                      .split(",").map(&:strip)

    allowed = [
      /\Ahttps?:\/\/.*\.#{Regexp.escape(base_domain)}(:\d+)?\z/,  # any subdomain
      /\Ahttps?:\/\/#{Regexp.escape(base_domain)}(:\d+)?\z/,      # base domain itself
      *cors_origins
    ]

    origins(*allowed)

    resource "*",
      headers: :any,
      methods: [:get, :post, :put, :patch, :delete, :options, :head],
      expose: ["Authorization"],
      max_age: 600
  end
end
