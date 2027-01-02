require "rails_helper"

RSpec.describe User, type: :model do
  it "Factoryの値は有効で、ゲストではない" do
    user = build(:user)

    expect(user).to be_valid
    expect(user.is_guest).to be(false)
  end

  it "Factoryで続けて作ってもメールアドレスが重複しない" do
    first_user = create(:user)
    second_user = create(:user)

    expect(second_user.email).not_to eq(first_user.email)
  end

  it "名前が空だと無効" do
    user = build(:user, name: "")

    expect(user).to be_invalid
    expect(user.errors.full_messages).to include("名前を入力してください")
  end

  it "名前は50文字まで有効で、51文字は無効" do
    expect(build(:user, name: "あ" * 50)).to be_valid
    expect(build(:user, name: "あ" * 51)).to be_invalid
  end

  it "メールアドレスが空だと無効" do
    expect(build(:user, email: "")).to be_invalid
  end

  it "メールアドレスの形式が不正だと無効" do
    expect(build(:user, email: "taro.example.com")).to be_invalid
  end

  it "パスワードが空だと無効" do
    expect(build(:user, password: "")).to be_invalid
  end

  it "パスワードは8文字以上で有効で、7文字は無効" do
    expect(build(:user, password: "a" * 8)).to be_valid
    expect(build(:user, password: "a" * 7)).to be_invalid
  end

  it "確認用パスワードが一致しないと無効" do
    expect(build(:user, password_confirmation: "different123")).to be_invalid
  end

  it "同じメールアドレスは大文字・小文字が違っても無効" do
    create(:user, email: "taro@example.com")
    user = build(:user, email: "TARO@example.com")

    expect(user).to be_invalid
    expect(user.errors.full_messages).to include("メールアドレスはすでに存在します")
  end

  describe ".create_guest!" do
    it "ゲスト用のユーザーを作る" do
      guest = User.create_guest!

      expect(guest).to be_persisted
      expect(guest).to have_attributes(name: "ゲスト", is_guest: true)
    end

    it "サンプルの家族グループに所属する" do
      expect(User.create_guest!.family_groups.map(&:name)).to eq([ "サンプル家族" ])
    end

    it "グループの作成に失敗すると、ユーザーも保存されない" do
      allow_any_instance_of(FamilyMembership).to receive(:create_or_update).and_raise(ActiveRecord::StatementInvalid)

      expect { User.create_guest! }.to raise_error(ActiveRecord::StatementInvalid)
      expect(User.count).to eq(0)
      expect(FamilyGroup.count).to eq(0)
    end

    it "呼ぶたびに、メールアドレスとパスワードが違うユーザーになる" do
      first = User.create_guest!
      second = User.create_guest!

      expect(second.email).not_to eq(first.email)
      expect(second.password).not_to eq(first.password)
    end
  end
end
