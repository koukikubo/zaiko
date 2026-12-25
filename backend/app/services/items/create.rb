# 商品を登録し、商品コードを店舗の中で 00001 から順に振る（FR-06）。
#
# 考え方は選択肢の採番（CodeValues::Create）と同じ。親にあたる店舗の行に鍵をかけてから最大値を読み、
# 同じ店舗への商品の登録を1つずつ通す。それでも重なれば DB の一意制約（store_id, code）が拒否する。
module Items
  class Create
    def self.call(...) = new(...).call

    def initialize(store:, attributes:)
      @store = store
      @attributes = attributes
    end

    # 保存した Item を返す。検証に失敗したら ActiveRecord::RecordInvalid を投げ、何も保存しない。
    def call
      Item.transaction do
        @store.lock!
        item = @store.items.new(@attributes)
        # 番号と店舗はサーバーが決める（画面から送られても上書きする）
        item.code = next_code
        item.store_id = @store.id
        item.save!
        item
      end
    end

    private

    # 商品コードは 5 桁の 0 埋めなので、文字列のまま最大値を比べてよい
    def next_code
      format("%05d", @store.items.maximum(:code).to_i + 1)
    end
  end
end
