class User < ApplicationRecord
  # database_authenticatable がログイン認証を担当する。パスワード再設定などは、それぞれのissueで追加する
  devise :database_authenticatable, :registerable, :validatable

  has_many :family_memberships, dependent: :destroy
  has_many :family_groups, through: :family_memberships

  validates :name, presence: true, length: { maximum: 50 }

  # ゲストは毎回新しく作り、ほかのゲストや実ユーザーと共有しない。
  # サンプルデータは、各機能ができた時にここへ追加する
  def self.create_guest!
    create!(
      name: "ゲスト",
      email: "guest_#{SecureRandom.uuid}@example.com",
      password: SecureRandom.urlsafe_base64(32),
      is_guest: true
    )
  end
end
