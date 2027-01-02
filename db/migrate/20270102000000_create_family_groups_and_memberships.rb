class CreateFamilyGroupsAndMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :family_groups do |t|
      t.string :name, limit: 100, null: false
      t.string :invite_token, limit: 255, null: false

      t.timestamps
    end
    add_index :family_groups, :invite_token, unique: true

    create_table :family_memberships do |t|
      # user_idの検索には、下の複合インデックスが使える
      t.references :user, null: false, foreign_key: true, index: false
      t.references :family_group, null: false, foreign_key: true

      t.timestamps
    end
    add_index :family_memberships, [ :user_id, :family_group_id ], unique: true
  end
end
