class User < ApplicationRecord
  # database_authenticatable がログイン認証を担当する。パスワード再設定などは、それぞれのissueで追加する
  devise :database_authenticatable, :registerable, :validatable

  validates :name, presence: true, length: { maximum: 50 }
end
