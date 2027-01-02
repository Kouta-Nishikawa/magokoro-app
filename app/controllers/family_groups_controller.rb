# 家族グループの作成と表示。一覧・切り替えは #16
class FamilyGroupsController < ApplicationController
  before_action :authenticate_user!

  def new
    @family_group = FamilyGroup.new
  end

  def create
    @family_group = FamilyGroup.new(family_group_params)

    if @family_group.save_with_creator(current_user)
      redirect_to home_path, notice: "家族グループを作成しました。", status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  def show
    # 自分が所属するグループの中から探す。所属していないIDは404になる
    @family_group = current_user.family_groups.find(params[:id])
    # 参加した順に並べる。includesでユーザーをまとめて読み込み、N+1を防ぐ
    @memberships = @family_group.family_memberships.includes(:user).order(:created_at, :id)
  end

  private

  # 受け取るのは名前だけ。招待トークンやユーザーIDは送られても無視する
  def family_group_params
    params.expect(family_group: [ :name ])
  end
end
