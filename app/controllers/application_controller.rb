class ApplicationController < ActionController::Base
  # ログインの仕組み（app/controllers/concerns/authentication.rb）
  # これを入れると、すべての画面がログイン必須になる。ログインなしで開ける画面は、そのコントローラーで allow_unauthenticated_access を書いて外す
  include Authentication

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes
end
