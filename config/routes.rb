Rails.application.routes.draw do
  root "home#index"

  get "up" => "rails/health#show", as: :rails_health_check

  # Sitemaps (an index, and files of up to 45,000 URLs each)
  get "sitemap", to: "sitemaps#index", defaults: { format: "xml" }, format: true, as: :sitemap
  get "sitemaps/:kind/:page", to: "sitemaps#show", as: :sitemap_file, format: true, defaults: { format: "xml" },
                              constraints: { kind: /pages|tags|quotes/, page: /\d+/ }

  # Quotes
  get "quotes/random(/:tag)", to: "quotes#random", as: :random_quote
  resources :quotes, only: :show, param: :slug do
    resources :hearts, only: :create
  end
  resources :tags, only: :show, param: :name
  get "search", to: "search#index"

  # Public API: /api/1.0/random and friends. The version segment is accepted
  # but ignored, so existing /api/v1/random URLs keep working.
  get "api", to: "api#index", as: :api_docs
  get "api/:version/random(.:format)", to: "api#random", as: :api_random, constraints: { version: /[^\/]+/ }

  # The MCP server for AI assistants (POST only).
  post "mcp", to: "mcp#create"
  match "mcp", to: "mcp#preflight", via: :options
  match "mcp", to: "mcp#unsupported", via: [ :get, :delete ]

  get "terms", to: "pages#terms"

  # Links from the original site, from when quotes were called fortunes.
  get "fortune", to: redirect("/")
  get "fortune/list", to: redirect("/")
  get "fortune/rand(/:tag)", to: redirect { |params, _| "/quotes/random#{"/#{params[:tag]}" if params[:tag]}" }
  get "fortune/show/:name", to: redirect("/quotes/%{name}")
end
