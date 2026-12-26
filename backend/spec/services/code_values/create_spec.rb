require "rails_helper"

RSpec.describe CodeValues::Create do
  let(:code_type) { create(:code_type) }

  it "最初は 00001、次は 00002。孫も同じ基本コードの番号の続きを使う" do
    child = described_class.call(code_type:, attributes: { name: "kg" })
    grandchild = described_class.call(code_type:, attributes: { name: "g", parent: child })

    expect([ child.code, grandchild.code ]).to eq %w[00001 00002]
    expect(grandchild.store).to eq code_type.store
  end

  it "画面から番号や店舗を送られても、サーバーが決めた値を使う" do
    value = described_class.call(code_type:, attributes: { name: "kg", code: "00099", store_id: create(:store).id })

    expect([ value.code, value.store ]).to eq [ "00001", code_type.store ]
  end

  it "検証に失敗したら何も保存せず、例外を返す" do
    expect { described_class.call(code_type:, attributes: { name: "" }) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(CodeValue.count).to eq 0
  end

  context "2人が同時に登録したとき" do
    self.use_transactional_tests = false

    after { ActiveRecord::Base.connection.execute("TRUNCATE stores CASCADE") }

    it "先の人が鍵を持っている間、後の人は待ってから次の番号を取る" do
      code_type = create(:code_type)
      locked = Queue.new
      first = Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          CodeType.transaction do
            CodeType.find(code_type.id).lock!
            locked << true
            wait_until_another_connection_is_blocked # 後の人が鍵を待ち始めるまで待つ
            create(:code_value, code_type:, code: "00001")
          end
        end
      end
      locked.pop

      second = ActiveRecord::Base.connection_pool.with_connection do
        described_class.call(code_type: CodeType.find(code_type.id), attributes: { name: "後" })
      end

      first.join
      expect(second.code).to eq "00002"
    end
  end
end
