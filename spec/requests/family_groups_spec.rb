require "rails_helper"

RSpec.describe "家族グループ", type: :request do
  let(:user) { create(:user) }

  def log_in(target = user)
    post user_session_path, params: { user: { email: target.email, password: target.password } }
  end

  def page
    response.parsed_body
  end

  def create_group(attributes = { name: "佐藤家" })
    post family_groups_path, params: { family_group: attributes }
  end

  context "ログイン中" do
    before { log_in }

    it "作成画面を表示できる" do
      get new_family_group_path

      expect(response).to have_http_status(:ok)
      expect(page.at_css("form[action='#{family_groups_path}']").text).to include("グループ名")
    end

    it "作成すると保存され、作成者がメンバーになる" do
      expect { create_group }
        .to change(FamilyGroup, :count).by(1).and change(FamilyMembership, :count).by(1)
      expect(FamilyGroup.last.users).to contain_exactly(user)
    end

    it "作成後はホームへ移り、グループ名とメッセージが表示される" do
      create_group

      expect(response).to redirect_to(home_path)
      follow_redirect!
      expect(response.body).to include("家族グループを作成しました。")
      expect(page.at_css("a.home-child__group").text).to eq("佐藤家")
      expect(page.at_css("a.home-entry")).to be_nil
    end

    it "名前が空だと保存されず、エラーが出る" do
      expect { create_group(name: "") }.not_to change(FamilyGroup, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("グループ名を入力してください")
      expect(FamilyMembership.count).to eq(0)
    end

    it "名前が51文字だと保存されず、エラーが出る" do
      expect { create_group(name: "あ" * 51) }.not_to change(FamilyGroup, :count)
      expect(response.body).to include("グループ名は50文字以内で入力してください")
    end

    it "招待トークンやユーザーIDを送っても反映されない" do
      other = create(:user)

      create_group(name: "佐藤家", invite_token: "fixed-token", user_ids: [ other.id ])

      expect(FamilyGroup.last.invite_token).not_to eq("fixed-token")
      expect(FamilyGroup.last.users).to contain_exactly(user)
    end

    it "所属するグループの詳細を表示できる" do
      group = create(:family_membership, user: user).family_group

      get family_group_path(group)

      expect(response).to have_http_status(:ok)
      expect(page.at_css("h1").text).to eq(group.name)
    end

    it "所属していないグループは見つからない" do
      other_group = create(:family_membership, family_group: create(:family_group, name: "他人の家")).family_group

      get family_group_path(other_group)

      # 404なら画面は表示されない。本文はテスト環境専用の詳細エラー画面になるため調べない
      expect(response).to have_http_status(:not_found)
    end

    it "所属していないグループは、ホームに表示されない" do
      create(:family_membership, family_group: create(:family_group, name: "他人の家"))

      get home_path

      expect(response.body).not_to include("他人の家")
      expect(page.at_css("a.home-entry")["href"]).to eq(new_family_group_path)
    end

    it "複数に所属する場合は、最後に参加したグループを表示する" do
      create(:family_membership, user: user, family_group: create(:family_group, name: "前の家"), created_at: 1.day.ago)
      create(:family_membership, user: user, family_group: create(:family_group, name: "新しい家"))

      get home_path

      expect(page.at_css("a.home-child__group").text).to eq("新しい家")
    end
  end

  describe "メンバー一覧" do
    let(:family_group) { create(:family_group) }

    def member_names
      page.css(".family-group__members li").map { |item| item.text.strip }
    end

    def join(member, **attributes)
      create(:family_membership, user: member, family_group: family_group, **attributes)
    end

    it "参加した順に名前が表示され、自分には「（あなた）」が付く" do
      join(user, created_at: 2.days.ago)
      join(create(:user, name: "はなこ"), created_at: 1.day.ago)
      join(create(:user, name: "じろう"), created_at: 3.days.ago)
      log_in

      get family_group_path(family_group)

      expect(member_names).to eq([ "じろうさん", "#{user.name}さん（あなた）", "はなこさん" ])
      expect(page.at_css("main").text).to include("メンバー（3人）")
    end

    it "メールアドレスは表示されない" do
      other = create(:user)
      join(user)
      join(other)
      log_in

      get family_group_path(family_group)

      expect(response.body).not_to include(user.email, other.email)
    end

    it "別のグループのメンバーは表示されない" do
      join(user)
      create(:family_membership, user: create(:user, name: "よその人"))
      log_in

      get family_group_path(family_group)

      expect(member_names).to eq([ "#{user.name}さん（あなた）" ])
    end

    it "所属していないユーザーは404で、メンバー名が見えない" do
      # 詳細エラー画面はテストコードも表示するため、コードに書かれないランダムな名前で調べる
      member_name = "member-#{SecureRandom.hex(8)}"
      join(create(:user, name: member_name))
      log_in

      get family_group_path(family_group)

      expect(response).to have_http_status(:not_found)
      expect(response.body).not_to include(member_name)
    end

    it "メンバーが増えても、SQLの回数は増えない" do
      join(user)
      log_in

      count_queries = lambda do
        count = 0
        counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" || payload[:cached] }
        ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get family_group_path(family_group) }
        count
      end

      with_one_member = count_queries.call
      3.times { join(create(:user)) }

      expect(count_queries.call).to eq(with_one_member)
    end
  end

  describe "招待トークン" do
    let!(:family_group) { create(:family_membership, user: user).family_group }

    before { log_in }

    it "ホーム画面に表示されない" do
      get home_path

      expect(response.body).to include(family_group.name)
      expect(response.body).not_to include(family_group.invite_token)
    end

    it "詳細画面に表示されない" do
      get family_group_path(family_group)

      expect(response.body).to include(family_group.name)
      expect(response.body).not_to include(family_group.invite_token)
    end
  end

  it "参加日時が同じでも、後から参加したグループがホームに表示される" do
    joined_at = 1.day.ago
    # グループのidではなく参加の順で決まることを確かめるため、後に作ったグループへ先に参加する
    later_group = create(:family_group, name: "後から参加した家")
    earlier_group = create(:family_group, name: "先に参加した家")
    create(:family_membership, user: user, family_group: earlier_group, created_at: joined_at)
    create(:family_membership, user: user, family_group: later_group, created_at: joined_at)
    log_in

    get home_path

    expect(page.at_css("a.home-child__group").text).to eq("後から参加した家")
  end

  describe "作成画面のキャンセル" do
    before { log_in }

    def cancel_link
      page.css("main a").find { |link| link.text == "キャンセル" }
    end

    it "所属グループがなければ、ホームへ戻る" do
      get new_family_group_path

      expect(cancel_link["href"]).to eq(home_path)
      expect(cancel_link["class"]).to include("button--outline")
    end

    it "所属グループがあれば、家族グループ一覧へ戻る" do
      create(:family_membership, user: user)

      get new_family_group_path

      expect(cancel_link["href"]).to eq(family_groups_path)
    end

    it "入力エラーの後も、所属がなければホームへ戻る" do
      create_group(name: "")

      expect(cancel_link["href"]).to eq(home_path)
    end

    it "入力エラーの後も、所属があれば一覧へ戻る" do
      create(:family_membership, user: user)

      create_group(name: "")

      expect(cancel_link["href"]).to eq(family_groups_path)
    end
  end

  describe "一覧" do
    def join_group(name, member: user, **attributes)
      group = create(:family_group, name: name)
      create(:family_membership, user: member, family_group: group, **attributes)
      group
    end

    def listed_names
      page.css(".family-group-list__name").map(&:text)
    end

    it "自分の所属グループだけが、参加した順に表示される" do
      join_group("佐藤家", created_at: 1.day.ago)
      join_group("DX家", created_at: 2.days.ago)
      join_group("他人の家", member: create(:user))
      log_in

      get family_groups_path

      expect(listed_names).to eq([ "DX家", "佐藤家" ])
    end

    it "各グループから詳細画面へ移動でき、作成画面へのリンクがある" do
      group = join_group("DX家")
      log_in

      get family_groups_path

      expect(page.at_css("a.family-group-list__link")["href"]).to eq(family_group_path(group))
      expect(page.at_css("main a[href='#{new_family_group_path}']")).to be_present
    end

    it "メンバー人数が正しく表示される" do
      group = join_group("DX家", created_at: 2.days.ago)
      2.times { create(:family_membership, family_group: group) }
      join_group("佐藤家")
      log_in

      get family_groups_path

      expect(page.css(".family-group-list__count").map(&:text)).to eq([ "3人", "1人" ])
    end

    it "ホームに表示中のグループにだけ「表示中」が付く" do
      join_group("DX家", created_at: 1.day.ago)
      join_group("佐藤家")
      log_in

      get family_groups_path

      current = page.css(".family-group-list__link").select { |link| link.text.include?("表示中") }
      expect(current.map { |link| link.at_css(".family-group-list__name").text }).to eq([ "佐藤家" ])
    end

    it "所属がない場合は、その旨と作成への入口が表示される" do
      log_in

      get family_groups_path

      expect(page.at_css("main").text).to include("まだ家族グループがありません")
      expect(page.at_css("main a[href='#{new_family_group_path}']")).to be_present
    end

    it "招待トークンとメールアドレスは表示されない" do
      group = join_group("DX家")
      other = create(:user)
      create(:family_membership, user: other, family_group: group)
      log_in

      get family_groups_path

      expect(response.body).not_to include(group.invite_token, user.email, other.email)
    end

    it "詳細画面から一覧へ戻れる" do
      group = join_group("DX家")
      log_in

      get family_group_path(group)

      expect(page.at_css("main a[href='#{family_groups_path}']").text).to eq("家族グループ一覧へ")
    end

    it "詳細画面のホームへのボタンは、目立たせない" do
      group = join_group("DX家")
      log_in

      get family_group_path(group)

      home_link = page.at_css("main a[href='#{home_path}']")
      expect(home_link.text).to eq("ホームへ")
      expect(page.at_css("main .button--primary")).to be_nil
    end

    it "一覧の各行に矢印が付き、ホームへ移動できる" do
      join_group("DX家")
      log_in

      get family_groups_path

      expect(page.at_css(".family-group-list__arrow").text).to eq("›")
      expect(page.at_css("main a[href='#{home_path}']").text).to eq("ホームへ")
    end

    it "グループや人数が増えても、SQLの回数は増えない" do
      join_group("DX家")
      log_in

      count_queries = lambda do
        count = 0
        counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" || payload[:cached] }
        ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get family_groups_path }
        count
      end

      before = count_queries.call
      3.times { |i| create(:family_membership, family_group: join_group("追加の家#{i}")) }

      expect(count_queries.call).to eq(before)
    end

    it "未ログインではログイン画面へ移る" do
      get family_groups_path

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  context "未ログイン" do
    it "作成画面はログイン画面へ移る" do
      get new_family_group_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it "作成できず、何も保存されない" do
      expect { create_group }.not_to change(FamilyGroup, :count)
      expect(response).to redirect_to(new_user_session_path)
    end

    it "詳細はログイン画面へ移る" do
      get family_group_path(create(:family_group))

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "ゲスト" do
    it "ゲストごとに別のグループができ、ほかのゲストのグループは見つからない" do
      post guest_session_path
      first_group = User.last.family_groups.sole
      delete destroy_user_session_path

      post guest_session_path
      second_group = User.last.family_groups.sole

      expect(second_group).not_to eq(first_group)
      get family_group_path(first_group)
      expect(response).to have_http_status(:not_found)
    end
  end

  it "ゲストのサンプル家族には、ゲストの名前が表示される" do
    post guest_session_path

    get family_group_path(User.last.family_groups.sole)

    expect(page.at_css("h1").text).to eq("サンプル家族")
    expect(page.css(".family-group__members li").map { |item| item.text.strip }).to eq([ "ゲストさん（あなた）" ])
  end
end
