Rails.application.routes.draw do
    namespace :api do
      namespace :v1 do
        get "health", to: "health#show"
        resource :session, only: %i[show create destroy]
        resource :operator, only: %i[update destroy] do
          put :pin, action: :set_pin
        end
        resources :devices, only: %i[index create destroy]
        resources :staffs, only: [] do
          post :deactivate, on: :member
        end
        resource :store, only: %i[show update]
        resources :suppliers, only: %i[index show create update]
        resources :login_staffs, only: :index
      end
    end
end
