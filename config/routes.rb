Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "static_pages#top"

  # ログイン後のホーム画面
  get "home", to: "home#show", as: :home

  resources :family_groups, only: [ :index, :new, :create, :show ]

  # ゲストログイン(ユーザーを作るのでPOST)
  post "guest_login", to: "guest_sessions#create", as: :guest_session

  # 使うURLだけを公開する(アカウント削除などはMVPにないため)
  devise_for :users, skip: [ :sessions, :registrations ]
  devise_scope :user do
    get "users/sign_up", to: "devise/registrations#new", as: :new_user_registration
    post "users", to: "devise/registrations#create", as: :user_registration
    get "users/sign_in", to: "devise/sessions#new", as: :new_user_session
    post "users/sign_in", to: "devise/sessions#create", as: :user_session
    delete "users/sign_out", to: "devise/sessions#destroy", as: :destroy_user_session
  end
end
