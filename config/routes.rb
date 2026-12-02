Rails.application.routes.draw do
  if ENV["NOSIA_NATIVE_LOCAL"] == "1"
    get "/native/ready", to: "nosia/native_readinesses#show"
  end

  # First run
  resource :first_run

  # Authentication routes
  resources :users, only: [ :create ]
  get "login", to: "sessions#new", as: :new_session
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  resource :language_preference, only: :update

  # Disk PUT URLs are short-lived capabilities issued to authorized uploaders.
  # Downloads stream through the account-authorized application controllers.
  put "/rails/active_storage/disk/:encoded_token", to: "active_storage/disk#update", as: :update_rails_disk_service

  # The controller authenticates without retaining the provider's query on sign-in.
  get "/mcp/oauth/callback", to: "mcp_servers/oauth_callbacks#show", as: :mcp_oauth_callback, format: false

  # API routes
  get "v1/models", to: "api/v1/models#index"
  post "v1/chat/completions", to: "api/v1/completions#create"
  post "v1/completions", to: "api/v1/completions#create"
  namespace :api do
    namespace :v1 do
      resources :completions, only: [ :create ]
      resources :files, only: [ :create ]
      resources :qnas, only: [ :create ]
      resources :texts, only: [ :create ]
      resources :websites, only: [ :create ]
      resources :agent_skills, only: [ :index, :create, :show, :update, :destroy ]
    end
  end

  # User routes
  constraints Authentication::Authenticated do
    post "/rails/active_storage/direct_uploads", to: "document_uploads#create", as: :rails_direct_uploads
    get "/document_uploads/:signed_id/*filename", to: "document_uploads#show", as: :rails_service_blob

    resource :workspace_account, only: :update
    resource :notes_entry, path: "notes", only: :show, controller: "notes/entries"
    resources :accounts, only: [ :index, :show, :new, :edit, :create, :update ] do
      resources :account_users, only: [ :index, :create, :destroy ], module: :accounts
      resource :settings, only: [ :show ], module: :accounts
      resource :system_prompt, only: [ :show, :edit, :update ], module: :accounts

      resources :chats, only: :index, module: :accounts
      scope module: :notes do
        resource :notes_workspace, path: "notes", only: :show, controller: "workspaces"
        resources :note_imports, path: "note-imports", controller: "imports", only: %i[ new create show ] do
          scope module: :imports do
            resources :batches, only: :create
            resource :seal, only: :create
            resource :cancellation, only: :create
          end
        end
        resources :note_folders, path: "note-folders", controller: "folders", only: %i[ new create edit update ] do
          resource :trashing, only: %i[ create destroy ], controller: "folder_trashings"
          resource :purge, only: :destroy, controller: "folder_purges"
          resource :tree_notes, only: :show, controller: "folder_tree_notes"
        end
        resources :notes, only: %i[ new create show update ] do
          resource :index_status, only: :show
          resource :index_retry, only: :create
          resource :movement, only: :create
          resource :pin, only: %i[ create destroy ]
          resource :icon, only: :update, controller: "note_icons"
          resource :trashing, only: %i[ create destroy ], controller: "note_trashings"
          resource :purge, only: :destroy, controller: "note_purges"
        end
      end
      resource :search, only: :show, controller: "workspace_searches"
      resources :sources, only: :index
      resource :token_usage, only: :show, controller: "token_usages"
      resources :agent_skills do
        scope module: :agent_skills do
          resource :enablement, only: [ :create, :destroy ]
        end
      end
      resources :api_tokens, only: [ :index, :create, :destroy ]
      resources :mcp_catalog, only: [ :index, :show, :create ]
      resources :mcp_servers do
        scope module: :mcp_servers do
          resource :connection, only: [ :create, :destroy ]
          resource :connection_test, only: :create
          resource :tool_execution, only: :create
          resource :oauth_authorization, only: [ :create, :destroy ]
        end
      end
      namespace :sources do
        resources :documents, except: :index do
          resource :file, only: :show, module: :documents
          resource :retry, only: :create, module: :documents
        end
        resources :texts, except: :index do
          resource :retry, only: :create, module: :texts
        end
        resources :qnas, except: :index do
          resource :retry, only: :create, module: :qnas
        end
        resources :websites, except: :index do
          resource :retry, only: :create, module: :websites
        end
      end
    end
    resources :api_tokens, only: [ :index, :create, :destroy ]
    resources :chats, only: [ :show, :new, :create, :destroy ] do
      member do
        post :stop
      end
      resources :messages, only: [ :create ]
      resources :mcp_sessions, only: [ :create, :destroy ], controller: "chat_mcp_sessions"
    end
    resources :chat_sources, only: [ :create ]
    resources :chunks, only: [ :show ]
    resources :dashboards, only: [ :show ]
    resource :token_usage, only: [ :show ], controller: "token_usages"
    resources :agent_skills, only: [ :index, :new, :create, :show, :edit, :update, :destroy ] do
      scope module: :agent_skills do
        resource :enablement, only: [ :create, :destroy ]
      end
    end
    patch "agent_skills/:id/toggle", to: "agent_skills/toggles#update", as: :toggle_agent_skill
    resources :mcp_catalog, only: [ :index, :show, :create ]
    resources :mcp_servers do
      member do
        post :test_connection, to: "mcp_servers/connection_tests#create"
        post :connect, to: "mcp_servers/connections#create"
        post :disconnect, to: "mcp_servers/connections#destroy"
        post :execute_tool, to: "mcp_servers/tool_executions#create"
      end
    end
    resources :models, only: [ :index, :show ] do
      collection do
        post :refresh
      end
    end
    resource :profile, only: :show do
      scope module: :profiles do
        resource :email, only: :update
        resource :password, only: :update
      end
    end
    resources :system_prompts, only: [ :index, :show, :edit, :update, :destroy ]
    resource :settings, only: [ :show ]
    resources :sources, only: [ :index ]
    namespace :sources do
      resources :documents do
        member { post :retry }
      end
      resources :qnas do
        member { post :retry }
      end
      resources :texts do
        member { post :retry }
      end
      resources :websites do
        member { post :retry }
      end
    end

    root to: "dashboards#show", as: :user_root
  end

  # Living style guide of the design system: local development and tests only.
  if Rails.env.local?
    resource :design, only: :show, controller: "design_system"
  end

  root "static#index"

  # Admin routes
  constraints Authentication::Admin do
    mount MissionControl::Jobs::Engine, at: "/jobs"
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
end
