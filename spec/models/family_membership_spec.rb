require "rails_helper"

RSpec.describe FamilyMembership, type: :model do
  it "Factoryの値は有効" do
    expect(build(:family_membership)).to be_valid
  end

  it "同じユーザーは、同じグループに二重に所属できない" do
    membership = create(:family_membership)
    duplicate = build(:family_membership, user: membership.user, family_group: membership.family_group)

    expect(duplicate).not_to be_valid
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "同じユーザーが、複数のグループに所属できる" do
    user = create(:user)
    create(:family_membership, user: user)

    expect(build(:family_membership, user: user)).to be_valid
  end
end
