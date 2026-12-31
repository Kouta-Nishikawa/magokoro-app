require "rails_helper"

RSpec.describe "ゲストログイン", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:limit_message) { "少し時間をおいてから、もう一度お試しください。" }

  # ip は remote_ip、cf_ip はCloudflareが付けるCF-Connecting-IPヘッダーになる
  def guest_log_in(ip: "203.0.113.1", cf_ip: nil)
    headers = cf_ip ? { "CF-Connecting-IP" => cf_ip } : {}
    post guest_session_path, headers: headers, env: { "REMOTE_ADDR" => ip }
  end

  # ログアウトせずに次の人がアクセスした状態を作るため、Cookieを消す
  def guest_log_in_times(count)
    count.times do
      reset!
      guest_log_in
    end
  end

  it "TOPページにゲストログインのボタンがある" do
    get root_path

    expect(response.parsed_body.at_css("form[action='#{guest_session_path}'] button").text).to include("ゲストログイン")
  end

  it "ホーム画面へ移り、ゲストとして利用できる" do
    guest_log_in

    expect(response).to redirect_to(home_path)
    follow_redirect!
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ゲストとしてログインしました。")
    expect(response.parsed_body.at_css("header").text).to include("ゲストさん")
  end

  it "ゲストユーザーが1人作られる" do
    expect { guest_log_in }.to change(User, :count).by(1)
    expect(User.last).to have_attributes(name: "ゲスト", is_guest: true)
  end

  it "ログアウトしてもう一度ゲストログインすると、別のゲストになる" do
    guest_log_in
    first_guest = User.last
    delete destroy_user_session_path

    expect { guest_log_in }.to change(User, :count).by(1)
    expect(User.last).not_to eq(first_guest)
  end

  it "通常ユーザーは使われず、内容も変わらない" do
    user = create(:user)

    expect { guest_log_in }.not_to change { user.reload.attributes }
    follow_redirect!
    expect(user.is_guest).to be(false)
    expect(response.body).not_to include("#{user.name}さん")
  end

  it "ログイン中に実行すると、ゲストを作らずにホームへ移る" do
    user = create(:user)
    post user_session_path, params: { user: { email: user.email, password: user.password } }
    follow_redirect!

    expect { guest_log_in }.not_to change(User, :count)
    expect(response).to redirect_to(home_path)
    follow_redirect!
    expect(response.body).not_to include("ゲストとしてログインしました")
    expect(response.parsed_body.at_css("header").text).to include("#{user.name}さん")
  end

  it "ログアウト後はホーム画面を開けない" do
    guest_log_in
    delete destroy_user_session_path

    get home_path

    expect(response).to redirect_to(new_user_session_path)
  end

  describe "回数制限" do
    it "同じIPアドレスから10回までは作れる" do
      expect { guest_log_in_times(10) }.to change(User, :count).by(10)
      expect(response).to redirect_to(home_path)
    end

    it "11回目は作らずにTOPページへ戻し、メッセージを表示する" do
      guest_log_in_times(10)

      expect { guest_log_in_times(1) }.not_to change(User, :count)
      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response.body).to include(limit_message)
    end

    it "別のIPアドレスは制限されない" do
      guest_log_in_times(11)
      reset!

      expect { guest_log_in(ip: "203.0.113.2") }.to change(User, :count).by(1)
    end

    it "CF-Connecting-IPが同じなら、remote_ipが違っても合わせて数える" do
      expect do
        11.times do |i|
          reset!
          guest_log_in(ip: "203.0.113.#{i + 1}", cf_ip: "198.51.100.1")
        end
      end.to change(User, :count).by(10)
      expect(response).to redirect_to(root_path)
    end

    it "CF-Connecting-IPが違えば、remote_ipが同じでも別々に数える" do
      expect do
        11.times do |i|
          reset!
          guest_log_in(cf_ip: "198.51.100.#{i + 1}")
        end
      end.to change(User, :count).by(11)
      expect(response).to redirect_to(home_path)
    end

    it "CF-Connecting-IPが不正な値なら、remote_ipで数える" do
      expect do
        11.times do |i|
          reset!
          guest_log_in(cf_ip: "invalid-#{i}")
        end
      end.to change(User, :count).by(10)
      expect(response).to redirect_to(root_path)
    end

    it "3分たつと、もう一度作れる" do
      guest_log_in_times(11)

      travel 3.minutes + 1.second do
        expect { guest_log_in_times(1) }.to change(User, :count).by(1)
      end
    end
  end
end
