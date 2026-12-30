# FactoryBot.build(:user) を build(:user) と短く書けるようにする
RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods
end
