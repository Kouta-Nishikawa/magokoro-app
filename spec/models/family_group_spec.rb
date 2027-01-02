require "rails_helper"

RSpec.describe FamilyGroup, type: :model do
  it "Factoryの値は有効" do
    expect(build(:family_group)).to be_valid
  end

  it "名前が空や空白だけだと無効" do
    expect(build(:family_group, name: "")).not_to be_valid
    expect(build(:family_group, name: "　 ")).not_to be_valid
  end

  it "名前は50文字まで有効で、51文字は無効" do
    expect(build(:family_group, name: "あ" * 50)).to be_valid
    expect(build(:family_group, name: "あ" * 51)).not_to be_valid
  end

  it "同じ名前のグループを作れる" do
    create(:family_group, name: "佐藤家")

    expect(build(:family_group, name: "佐藤家")).to be_valid
  end

  it "招待トークンが自動で入り、グループごとに違う" do
    first = create(:family_group)
    second = create(:family_group)

    expect(first.invite_token).to be_present
    expect(second.invite_token).not_to eq(first.invite_token)
  end

  describe "#save_with_creator" do
    let!(:user) { create(:user) }
    let(:family_group) { build(:family_group) }

    it "グループと作成者の所属が1件ずつ保存される" do
      expect { family_group.save_with_creator(user) }
        .to change(FamilyGroup, :count).by(1).and change(FamilyMembership, :count).by(1)
      expect(family_group.users).to contain_exactly(user)
    end

    it "所属の保存に失敗すると、グループも保存されない" do
      allow_any_instance_of(FamilyMembership).to receive(:create_or_update).and_raise(ActiveRecord::StatementInvalid)

      expect { family_group.save_with_creator(user) }.to raise_error(ActiveRecord::StatementInvalid)
      expect(FamilyGroup.count).to eq(0)
      expect(FamilyMembership.count).to eq(0)
    end
  end
end
