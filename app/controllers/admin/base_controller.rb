# 管理画面すべての親になるコントローラー
# 管理画面のコントローラーは、必ずこれを継承する（例：class Admin::CategoriesController < Admin::BaseController）
#
# ログイン必須は ApplicationController から受け継ぐので、ここには何も書かなくてもログインしないと開けない
# 管理画面を誰でも開けるようになってしまうので、管理画面のコントローラーには allow_unauthenticated_access を書かないこと
class Admin::BaseController < ApplicationController
end
