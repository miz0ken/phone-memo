Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "static_pages#top"

  resources :categories, only: :show

  # 管理者のログイン（/session/new）・ログイン処理（POST /session）・ログアウト（DELETE /session）
  # パスワードリセットはMVPでは使わないので、generator が作った passwords のルートは消している
  resource :session, only: %i[new create destroy]

  # 管理画面。URLは /admin から始まり、コントローラーは app/controllers/admin/ に置く
  namespace :admin do
    # 管理画面トップ（/admin）はサンプル一覧。ログイン後はここへ移る
    root "categories#index"

    # サンプルの作成フォーム（/admin/categories/new）と、保存（POST /admin/categories）
    # 編集フォーム（/admin/categories/:id/edit）と、更新（PATCH /admin/categories/:id）
    # 削除（DELETE /admin/categories/:id）と、詳細（/admin/categories/:id）
    resources :categories, only: %i[show new create edit update destroy] do
      # 質問の作成フォーム（/admin/categories/:category_id/questions/new）と、保存（POST /admin/categories/:category_id/questions）
      # shallow: true（浅いネスト）にするので、編集・削除・詳細は /admin/questions/:id の形になる
      # 質問は id だけで決まるので、作るときだけ、どのサンプルの質問かを URL に入れる
      # 編集フォーム（/admin/questions/:id/edit）と、更新（PATCH /admin/questions/:id）
      # 削除（DELETE /admin/questions/:id）と、詳細（/admin/questions/:id）
      resources :questions, only: %i[show new create edit update destroy], shallow: true do
        # 選択肢の保存（POST /admin/questions/:question_id/choices）と、削除（DELETE /admin/choices/:id）
        # 質問と同じく浅いネスト。作るときだけ、どの質問の選択肢かを URL の question_id で決める（サンプルの id は URL に入れない）
        # フォームは質問詳細の中に置くので、new は作らない。編集もMVPでは作らない
        resources :choices, only: %i[create destroy]
      end
    end
  end
end
