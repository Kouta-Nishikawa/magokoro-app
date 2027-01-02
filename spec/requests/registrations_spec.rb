require "rails_helper"

RSpec.describe "ユーザー登録", type: :request do
  let(:user_params) { attributes_for(:user, email: "taro@example.com") }

  def register(overrides = {})
    post user_registration_path, params: { user: user_params.merge(overrides) }
  end

  it "登録画面に、TOPページへ戻るリンクがある" do
    get new_user_registration_path

    link = response.parsed_body.at_css("main .back-link a")
    expect(link.text).to eq("トップへ戻る")
    expect(link["href"]).to eq(root_path)
  end

  it "登録画面を表示できる" do
    get new_user_registration_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("新規登録", "名前", "メールアドレス")
  end

  it "登録するとユーザーが保存され、ホーム画面に完了メッセージが出る" do
    expect { register }.to change(User, :count).by(1)
    expect(User.last).to have_attributes(name: "テスト太郎", email: "taro@example.com", is_guest: false)
    expect(response).to redirect_to(home_path)

    follow_redirect!
    expect(response.body).to include("アカウント登録が完了しました")
  end

  it "不正な入力では保存されず、日本語のエラーが出る" do
    expect { register(name: "") }.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("名前を入力してください")
  end

  it "登録済みのメールアドレスでは保存されない" do
    create(:user, email: user_params[:email])

    expect { register }.not_to change(User, :count)
    expect(response.body).to include("メールアドレスはすでに存在します")
  end

  it "is_guestを送っても反映されない" do
    register(is_guest: true)

    expect(User.last.is_guest).to be(false)
  end
end
