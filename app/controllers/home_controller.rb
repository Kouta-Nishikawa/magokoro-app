# ログインしたユーザーが最初に見るホーム画面
class HomeController < ApplicationController
  before_action :authenticate_user!

  def show
    @family_group = current_user.current_family_group
  end
end
