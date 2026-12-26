Rails.application.routes.draw do
    namespace :api do
      namespace :v1 do
        # マスタは削除しない。使わなくなったら無効にする
        masters = %i[index show create update]
        get "health", to: "health#show"
        resource :session, only: %i[show create destroy]
        resource :operator, only: %i[update destroy] do
          put :pin, action: :set_pin
        end
        resources :devices, only: %i[index create destroy]
        resources :staffs, only: masters do
          member { %i[change_role reset_password deactivate reactivate].each { post it } }
        end
        resource :store, only: %i[show update]
        resources :suppliers, only: masters
        resources :code_types, only: masters do
          resources :code_values, only: masters
        end
        resources :stock_locations, :item_categories, :items, :stock_location_items, only: masters
        resources :supplier_items, only: masters do
          post :make_primary, on: :member
        end
        resources :inventory_counts, only: masters do
          post :confirm, on: :member
        end
        resource :purchase_order_proposal, only: :show
        resources :purchase_orders, only: %i[index show create] do
          member do
            get :sheet
            post :cancel
          end
        end
        resource :sorting_sheet, only: :show
        resources :receipts, only: %i[show create update] do
          get :pending, on: :collection
          post :off_order, on: :collection
          member do
            get :shortage
            post :replace_lines
            post :complete
          end
        end
        resources :stocks, only: :index
        resource :proof_list, only: :show
        resources :inventory_ledger_entries, only: :index do
          post :record_loss, on: :collection
          post :correct, on: :member
        end
        resources :login_staffs, only: :index
      end
    end
end
