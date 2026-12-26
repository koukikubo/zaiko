require "rails_helper"

RSpec.describe AuditEvent, type: :model do
  let(:staff) { create(:staff) }
  let(:event) { described_class.create!(store: staff.store, event: "updated", subject: staff, staff:, changed_values: { name: %w[a b] }) }

  it "追記のみ。モデルでも DB のトリガーでも、変更と削除を断る" do
    expect { event.update!(event: "x") }.to raise_error(ActiveRecord::ReadOnlyRecord)
    [ "UPDATE audit_events SET event = 'x'", "DELETE FROM audit_events" ].each do |sql|
      expect { described_class.transaction(requires_new: true) { described_class.connection.execute(sql) } }
        .to raise_error(ActiveRecord::StatementInvalid, /append-only/)
    end
    expect(event.reload).to have_attributes(event: "updated", changed_values: { "name" => %w[a b] })
  end

  it "別の店舗のスタッフは、DB の複合外部キーで弾く" do
    other = described_class.new(store: staff.store, event: "updated", staff: create(:staff))
    expect { other.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
  end
end
