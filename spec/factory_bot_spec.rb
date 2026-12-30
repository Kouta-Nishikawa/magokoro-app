require "rails_helper"

# FactoryBotの動作確認用の仮クラス(User用のFactoryを作ったら、このファイルは削除する)
SampleData = Struct.new(:name)

FactoryBot.define do
  factory :sample_data, class: "SampleData" do
    name { "テスト太郎" }
  end
end

RSpec.describe "FactoryBot" do
  it "定義した値でデータを作れる" do
    expect(build(:sample_data).name).to eq("テスト太郎")
  end

  it "値を上書きして作れる" do
    expect(build(:sample_data, name: "テスト花子").name).to eq("テスト花子")
  end
end
