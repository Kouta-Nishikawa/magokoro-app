require "rails_helper"

RSpec.describe "TOPページ", type: :request do
  it "表示できる" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("真心アプリ")
  end
end
