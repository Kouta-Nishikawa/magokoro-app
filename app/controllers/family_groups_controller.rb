# 家族グループの一覧・作成・表示。切り替えは #16
class FamilyGroupsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_cancel_path, only: [ :new, :create ]

  def index
    # 自分が参加した順に並べる。preloadで所属をまとめて読み込み、人数の表示でN+1が起きないようにする
    @family_groups = current_user.family_groups
                                 .preload(:family_memberships)
                                 .order(family_memberships: { created_at: :asc, id: :asc })
    @current_family_group = current_user.current_family_group
  end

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

  # 「キャンセル」の戻り先。所属があれば一覧、なければホーム
  def set_cancel_path
    @cancel_path = current_user.family_groups.exists? ? family_groups_path : home_path
  end

  # 受け取るのは名前だけ。招待トークンやユーザーIDは送られても無視する
  def family_group_params
    params.expect(family_group: [ :name ])
  end
end
