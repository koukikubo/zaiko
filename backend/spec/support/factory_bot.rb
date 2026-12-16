# テストの中で FactoryBot. を付けずに create(:staff) のように書けるようにする
RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods
end
