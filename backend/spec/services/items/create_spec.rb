require "rails_helper"

RSpec.describe Items::Create do
  let(:store) { create(:store) }
  let(:unit) { create(:code_value, code_type: create(:code_type, store:, code: CodeType::UNIT)) }
  let(:attributes) do
    { "item_category_id" => create(:item_category, store:).id, "base_unit_code_id" => unit.id,
      "name" => "生ビール樽", "name_kana" => "なまびーるたる" }
  end

  it "店舗の中で 00001 から順に振り、送られた番号と店舗は使わない" do
    first = described_class.call(store:, attributes: attributes.merge("code" => "00099", "store_id" => create(:store).id))
    second = described_class.call(store:, attributes:)

    expect([ first.code, second.code ]).to eq %w[00001 00002]
    expect(first.store).to eq store
  end

  it "検証に失敗したら何も保存せず、例外を返す" do
    expect { described_class.call(store:, attributes: attributes.merge("name" => "")) }
      .to raise_error(ActiveRecord::RecordInvalid)
    expect(Item.count).to eq 0
  end

  context "2人が同時に登録したとき" do
    self.use_transactional_tests = false

    after { [ Item, ItemCategory, CodeValue, CodeType, Store ].each(&:delete_all) }

    it "先の人が店舗の鍵を持っている間、後の人は待ってから次の番号を取る" do
      attributes # 先に作っておく（スレッドの中で作らない）
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          Store.transaction do
            Store.find(store.id).lock!
            locked << true
            wait_until_another_connection_is_blocked # 後の人が鍵を待ち始めるまで待つ
            Item.create!(attributes.merge("store_id" => store.id, "code" => "00001"))
          end
        end
      end
      locked.pop

      second = ActiveRecord::Base.connection_pool.with_connection do
        described_class.call(store: Store.find(store.id), attributes:)
      end

      first.join
      expect(second.code).to eq "00002"
    end
  end
end
