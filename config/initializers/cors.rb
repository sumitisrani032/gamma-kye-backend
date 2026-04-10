Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins /\Ahttps?:\/\/.*\.lvh\.me(:\d+)?\z/,   # any subdomain of lvh.me (dev)
            /\Ahttps?:\/\/lvh\.me(:\d+)?\z/,        # lvh.me itself (tenant registration)
            "http://localhost:5173",                  # Vite dev server
            "http://localhost:3000"

    resource "*",
      headers: :any,
      methods: [:get, :post, :put, :patch, :delete, :options, :head],
      expose: ["Authorization"],
      max_age: 600
  end
end
