# 新規登録なしでアプリを試すためのゲストログイン
class GuestSessionsController < ApplicationController
  # ログイン中は何もせずホームへ(アカウントが勝手に切り替わらないようにする)
  # rate_limitより先に書くことで、この場合は回数に数えない
  before_action :redirect_signed_in_user, only: :create

  # ユーザーが際限なく作られないように、同じIPアドレスからの回数を制限する
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to root_path, alert: "少し時間をおいてから、もう一度お試しください。", status: :see_other }

  def create
    sign_in User.create_guest!
    redirect_to home_path, notice: "ゲストとしてログインしました。", status: :see_other
  end

  private

  def redirect_signed_in_user
    redirect_to home_path, status: :see_other if user_signed_in?
  end
end
