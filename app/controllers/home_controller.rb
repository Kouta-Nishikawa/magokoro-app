# ログインしたユーザーが最初に見るホーム画面
class HomeController < ApplicationController
  before_action :authenticate_user!

  def show
  end
end
