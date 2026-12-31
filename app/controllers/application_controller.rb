class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :configure_permitted_parameters, if: :devise_controller?

  private

  # ログイン・新規登録の後はホーム画面へ(Deviseは新規登録後もこのメソッドを使う)
  # ログイン前に開こうとした画面があれば、そちらを優先する
  def after_sign_in_path_for(resource)
    stored_location_for(resource) || home_path
  end

  # Deviseが標準で受け取るのはメールとパスワードだけなので、名前を追加で許可する
  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :name ])
  end
end
