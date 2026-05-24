Rails.application.routes.draw do
  resource :registration, only: %i[ new create ], controller: :registrations, path: :registro
  resource :session, only: %i[ new create destroy ], path: :sesion
  resources :passwords, only: %i[ new create edit update ], param: :token, path: :acceso
  resources :groups, only: %i[ index create update ], path: :grupos do
    collection do
      post :join, path: :unirse
    end

    member do
      patch :activate, path: :activar
      post :regenerate_invitation_code, path: :regenerar_codigo
    end

    resources :group_memberships, only: :destroy, path: :miembros
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "dashboard#show"
  get :manual, to: "manual#show", as: :manual

  get :panel, to: "dashboard#show", as: :dashboard
  get "panel/importar-exportar", to: "dashboard#import_export", as: :import_export_dashboard
  post "panel/importar-exportar/comparar", to: "dashboard#compare_external", as: :compare_import_export_dashboard
  post "panel/importar-exportar/enlace-publico", to: "public_inventory_shares#generate", as: :generate_public_inventory_share
  get "panel/faltantes-tabla", to: "dashboard#missing_table", as: :missing_table_dashboard
  get :progreso, to: "progress#show", as: :progress
  get :estadisticas, to: "statistics#show", as: :statistics
  get "publico/:token", to: "public_inventory_shares#show", as: :public_inventory_share
  post "publico/:token/analizar", to: "public_inventory_shares#analyze", as: :analyze_public_inventory_share
  post "publico/:token/proponer", to: "public_inventory_shares#create_offer", as: :create_public_inventory_share_offer
  resource :profile, only: %i[ edit update ], path: :perfil do
    member do
      delete :destroy_missing_inventory, path: :faltantes
      delete :destroy_duplicate_inventory, path: :repetidas
      patch :mark_all_inventory_missing, path: :marcar_todo_como_faltante
    end
  end
  resources :inventory_items, only: %i[ create update destroy ], path: :inventario do
    collection do
      post :import, path: :importar
      post :add_new, path: :nuevas
      post :consume, path: :consumir
    end
  end
  get :mercado, to: "matches#index", as: :matches
  resources :swap_offers, only: %i[ index create ], path: :intercambios
  patch "intercambios/:id/aceptar", to: "swap_offers#accept", as: :accept_swap_offer
  patch "intercambios/:id/rechazar", to: "swap_offers#decline", as: :decline_swap_offer
  patch "intercambios-publicos/:id/aceptar", to: "external_swap_offers#accept", as: :accept_external_swap_offer
  patch "intercambios-publicos/:id/rechazar", to: "external_swap_offers#decline", as: :decline_external_swap_offer
end
