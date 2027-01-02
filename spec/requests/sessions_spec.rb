require "rails_helper"

RSpec.describe "ログイン・ログアウト", type: :request do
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

  it "ログイン画面に、TOPページへ戻るリンクがある" do
    get new_user_session_path

    link = response.parsed_body.at_css("main .back-link a")
    expect(link.text).to eq("トップへ戻る")
    expect(link["href"]).to eq(root_path)
  end

  it "ログイン画面を表示できる" do
    get new_user_session_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ログイン", "メールアドレス", "パスワード")
  end

  it "正しいメールアドレスとパスワードでログインすると、ホーム画面へ移る" do
    log_in

    expect(response).to redirect_to(home_path)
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

  it "ログイン後にログイン画面を開くと、ホーム画面へ移る" do
    log_in

    get new_user_session_path

    expect(response).to redirect_to(home_path)
  end

  describe "ログアウト" do
    # TOPページの本文にも「ログイン」リンクがあるため、ヘッダーの中だけを調べる
    def header
      response.parsed_body.at_css("header")
    end

    def login_link
      header.at_css("a[href='#{new_user_session_path}']")
    end

    def logout_form
      header.at_css("form[action='#{destroy_user_session_path}']")
    end

    it "ログイン中は、ヘッダーに名前とログアウトボタンが表示される" do
      log_in
      get root_path

      expect(header.text).to include("#{user.name}さん")
      expect(logout_form.text).to include("ログアウト")
      expect(login_link).to be_nil
    end

    it "未ログインでは、ヘッダーにログアウトボタンが表示されない" do
      get root_path

      expect(logout_form).to be_nil
      expect(login_link).to be_present
    end

    it "ログアウトすると、TOPページへ移ってメッセージが表示される" do
      log_in

      delete destroy_user_session_path

      expect(response).to redirect_to(root_path)
      expect(response).to have_http_status(:see_other)
      follow_redirect!
      expect(response.body).to include("ログアウトしました")
    end

    it "ログアウト後は、次のリクエストでも未ログインとして扱われる" do
      log_in
      delete destroy_user_session_path
      follow_redirect!

      get root_path

      expect(login_link).to be_present
      expect(logout_form).to be_nil
      expect(header.text).not_to include("#{user.name}さん")
    end

    it "未ログインでログアウトしても、エラーにならずTOPページへ移る" do
      delete destroy_user_session_path

      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("既にログアウト済みです")
    end
  end
end
