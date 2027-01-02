class FamilyGroup < ApplicationRecord
  has_many :family_memberships, dependent: :destroy
  has_many :users, through: :family_memberships

  # 招待URLで使うトークンを自動で作る(URLの発行は #14)
  has_secure_token :invite_token

  # 別の家族が同じ名前を使えるように、重複は許可する
  validates :name, presence: true, length: { maximum: 50 }

  # グループと作成者の所属を、1つのトランザクションで保存する。
  # 所属の保存に失敗すると、グループも取り消される
  def save_with_creator(user)
    family_memberships.build(user: user)
    save
  end
end
