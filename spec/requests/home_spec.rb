require "rails_helper"

RSpec.describe "ホーム画面", type: :request do
  let(:user) { create(:user) }

  def log_in
    post user_session_path, params: { user: { email: user.email, password: user.password } }
  end

  # TOPページやログアウト直後と区別するため、ページ内の要素を調べる
  def page
    response.parsed_body
  end

  context "ログイン中" do
    before { log_in }

    it "ユーザー名と家族グループ作成の入口が表示される" do
      get home_path

      expect(response).to have_http_status(:ok)
      expect(page.at_css("header").text).to include("#{user.name}さん")
      expect(page.at_css("main").text).to include("家族グループを作成する")
    end

    it "サンプル表示・記録ボタン・タブバーが表示され、フッターは出ない" do
      get home_path

      expect(page.at_css("main").text).to include("サンプルです", "最後のミルク", "＋ 記録する")
      expect(page.css(".tab-bar__item").map { |item| item.text }).to all(be_present)
      expect(page.at_css(".tab-bar").text).to include("記録", "タスク", "通知", "メニュー")
      expect(page.at_css("footer")).to be_nil
    end

    it "ヘッダーのロゴはホームへのリンクになる" do
      get home_path

      expect(page.at_css("a.header__logo")["href"]).to eq(home_path)
    end

    it "TOPページにはタブバーが表示されない" do
      get root_path

      expect(page.at_css(".tab-bar")).to be_nil
      expect(page.at_css("footer")).to be_present
    end
  end

  context "未ログイン" do
    it "ログイン画面へ移り、ログインを求めるメッセージが出る" do
      get home_path

      expect(response).to redirect_to(new_user_session_path)
      follow_redirect!
      expect(response.body).to include("ログインもしくはアカウント登録してください")
    end

    it "ログイン画面へ移った後にログインすると、ホーム画面へ戻る" do
      get home_path

      log_in

      expect(response).to redirect_to(home_path)
    end

    it "ヘッダーのロゴはTOPページへのリンクになる" do
      get root_path

      expect(page.at_css("a.header__logo")["href"]).to eq(root_path)
    end
  end

  it "ログアウト後は表示できない" do
    log_in
    delete destroy_user_session_path

    get home_path

    expect(response).to redirect_to(new_user_session_path)
  end
end
