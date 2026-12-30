require "rails_helper"

RSpec.describe User, type: :model do
  # User用のFactoryは #9 の後に作るため、ここでは直接データを用意する
  let(:attributes) do
    {
      name: "テスト太郎",
      email: "taro@example.com",
      password: "password123",
      password_confirmation: "password123"
    }
  end

  def user_with(overrides = {})
    User.new(attributes.merge(overrides))
  end

  it "正しい値なら有効" do
    expect(user_with).to be_valid
  end

  it "名前が空だと無効" do
    user = user_with(name: "")

    expect(user).to be_invalid
    expect(user.errors.full_messages).to include("名前を入力してください")
  end

  it "名前は50文字まで有効で、51文字は無効" do
    expect(user_with(name: "あ" * 50)).to be_valid
    expect(user_with(name: "あ" * 51)).to be_invalid
  end

  it "メールアドレスが空だと無効" do
    expect(user_with(email: "")).to be_invalid
  end

  it "メールアドレスの形式が不正だと無効" do
    expect(user_with(email: "taro.example.com")).to be_invalid
  end

  it "パスワードが空だと無効" do
    expect(user_with(password: "", password_confirmation: "")).to be_invalid
  end

  it "パスワードは8文字以上で有効で、7文字は無効" do
    expect(user_with(password: "a" * 8, password_confirmation: "a" * 8)).to be_valid
    expect(user_with(password: "a" * 7, password_confirmation: "a" * 7)).to be_invalid
  end

  it "確認用パスワードが一致しないと無効" do
    expect(user_with(password_confirmation: "different123")).to be_invalid
  end

  it "同じメールアドレスは大文字・小文字が違っても無効" do
    User.create!(attributes)

    expect(user_with(email: "TARO@example.com")).to be_invalid
  end
end
