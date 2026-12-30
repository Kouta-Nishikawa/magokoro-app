class User < ApplicationRecord
  # ログイン(#10)、パスワード再設定などは、それぞれのissueで追加する
  devise :database_authenticatable, :registerable, :validatable

  validates :name, presence: true, length: { maximum: 50 }
end
