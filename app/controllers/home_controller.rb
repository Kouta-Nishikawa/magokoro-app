# ログインしたユーザーが最初に見るホーム画面
class HomeController < ApplicationController
  before_action :authenticate_user!

  def show
    # 複数に所属する場合は、最後に参加したグループを表示する(切り替えは #16)
    @family_group = current_user.family_groups
                                .order(family_memberships: { created_at: :desc, id: :desc })
                                .first
  end
end
