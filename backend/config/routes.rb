Rails.application.routes.draw do
    namespace :api do
      namespace :v1 do
        get "health", to: "health#show"
        resource :session, only: %i[show create destroy]
        resources :login_staffs, only: :index
      end
    end
end
