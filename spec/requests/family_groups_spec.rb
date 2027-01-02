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
end
