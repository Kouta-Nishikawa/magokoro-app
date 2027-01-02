# ユーザーと家族グループをつなぐ。MVPでは全員同じ権限のため、roleは持たない
class FamilyMembership < ApplicationRecord
  belongs_to :user
  belongs_to :family_group

  validates :user_id, uniqueness: { scope: :family_group_id }
end
