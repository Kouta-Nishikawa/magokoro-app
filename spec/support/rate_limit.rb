# 回数制限のカウントが、ほかのテストへ持ち越されないように毎回消す
RSpec.configure do |config|
  config.before { ActionController::Base.cache_store.clear }
end
