require "rails_helper"

RSpec.describe "ログイン", type: :request do
  let!(:user) { create(:user) }
  let(:error_message) { "メールアドレスまたはパスワードが違います" }

  def log_in(email: user.email, password: user.password)
    post user_session_path, params: { user: { email: email, password: password } }
  end

  # ログインしていなければ、ログイン画面へのリンクがあり、名前は出ない
  def expect_logged_out
    get root_path

    expect(response.body).to include(new_user_session_path)
    expect(response.body).not_to include("#{user.name}さん")
  end

  it "ログイン画面を表示できる" do
    get new_user_session_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ログイン", "メールアドレス", "パスワード")
  end

  it "正しいメールアドレスとパスワードでログインできる" do
    log_in

    expect(response).to redirect_to(root_path)
    follow_redirect!
    expect(response.body).to include("ログインしました")
  end

  it "誤ったパスワードではログインできず、エラーが出る" do
    log_in(password: "wrong-password")

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include(error_message)
    expect_logged_out
  end

  it "未登録のメールアドレスでも、同じエラーが出る" do
    log_in(email: "unknown@example.com")

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include(error_message)
    expect_logged_out
  end

  it "ログイン後は、次のリクエストでもログイン状態として扱われる" do
    log_in
    follow_redirect!
    get root_path

    expect(response.body).to include("#{user.name}さん")
    expect(response.body).not_to include(new_user_session_path, new_user_registration_path, "ゲストログイン")
  end

  it "ログイン後にログイン画面を開くと、TOPページへ戻される" do
    log_in

    get new_user_session_path

    expect(response).to redirect_to(root_path)
  end
end
