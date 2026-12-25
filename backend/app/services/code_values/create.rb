# 選択肢を登録し、番号を基本コードの中で 00001 から順に振る（FR-19）。
#
# 番号は「今の最大 ＋ 1」。2人が同時に登録すると同じ最大値を読みうるので、
# 先に親の基本コードの行に鍵をかけ（SELECT ... FOR UPDATE）、同じ基本コードへの登録を1つずつ通す。
# それでも重なったときは、DB の一意制約（code_type_id, code）が最後に拒否する。
module CodeValues
  class Create
    def self.call(...) = new(...).call

    def initialize(code_type:, attributes:)
      @code_type = code_type
      @attributes = attributes
    end

    # 保存した CodeValue を返す。検証に失敗したら ActiveRecord::RecordInvalid を投げ、何も保存しない。
    def call
      CodeValue.transaction do
        @code_type.lock!
        value = @code_type.code_values.new(@attributes)
        # 番号と店舗はサーバーが決める（画面から送られても上書きする）
        value.code = next_code
        value.store_id = @code_type.store_id
        value.save!
        value
      end
    end

    private

    # 番号は 5 桁の 0 埋めなので、文字列のまま最大値を比べてよい
    def next_code
      format("%05d", @code_type.code_values.maximum(:code).to_i + 1)
    end
  end
end
