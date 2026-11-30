Rails.application.routes.draw do
  root "dashboard#index"

  resource :session
  resources :passwords, param: :token

  # First-run onboarding
  get  "setup", to: "setup#new", as: :setup
  post "setup", to: "setup#create"

  # Capture
  get  "quick_add", to: "quick_add#new", as: :quick_add
  post "quick_add", to: "quick_add#create"
  get  "quick_add/done", to: "quick_add#done", as: :quick_add_done

  # Library
  get "library", to: "links#index", as: :library
  get "inbox", to: "links#index", defaults: { status: "unread" }, as: :inbox
  get "favorites", to: "links#index", defaults: { status: "favorites" }, as: :favorites
  get "archive", to: "links#index", defaults: { status: "archived" }, as: :archive
  resources :links do
    member do
      patch :toggle_favorite
      patch :mark_read
      patch :mark_unread
      patch :archive
      patch :unarchive
      patch :save_notes
      post  :reclassify
      post  :refresh_metadata
    end
  end

  resources :media_items, path: "media", only: [ :index, :show, :destroy ] do
    member do
      get :file
      get :download
      post :reclassify
    end
  end

  resources :memories, path: "memoria", only: [ :index, :show, :new, :create, :edit, :update, :destroy ] do
    member do
      get :reveal
      post :reclassify
    end
  end

  resources :guides, only: [ :index, :show, :new, :create, :destroy ] do
    member do
      get :preview
      get :download
      post :reclassify
    end
  end

  resources :tags, only: [ :index, :show, :update, :destroy ]
  get "collections", to: "collections#index", as: :collections

  # Bulk import
  resources :imports, only: [ :index, :new, :create ]

  # Ask your library
  get  "ask", to: "ask#index", as: :ask
  post "ask", to: "ask#create"
  resources :queries, only: [ :show ]

  # Settings
  resource :settings, only: [ :show, :update ] do
    post :test_ai
    post :test_telegram
    post :regenerate_token
    post :reprocess
    delete :delete_links
  end

  # Search (command palette)
  get "search", to: "search#index", as: :search

  # Exports
  get "export/links.csv", to: "exports#links", as: :export_links
  get "export/bookmarks.html", to: "exports#bookmarks", as: :export_bookmarks

  # PWA
  get "manifest", to: "pwa#manifest", as: :pwa_manifest
  get "service-worker", to: "pwa#service_worker", as: :pwa_service_worker
  get "offline", to: "pwa#offline", as: :offline

  # Mobile / integrations API
  namespace :api do
    namespace :v1 do
      resources :links, only: [ :index, :show, :create ]
    end
  end

  # Telegram (polling is the default transport, webhook kept for completeness)
  post "telegram/webhook", to: "telegram#webhook", as: :telegram_webhook

  get "up" => "rails/health#show", as: :rails_health_check
end
