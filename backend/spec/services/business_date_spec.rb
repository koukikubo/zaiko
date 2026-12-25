require "rails_helper"

RSpec.describe BusinessDate do
  let(:store) { build(:store) }

  def tokyo(text) = ActiveSupport::TimeZone["Asia/Tokyo"].parse(text)

  describe ".at（業務日付）" do
    {
      "2026-12-15 03:59:59" => "2026-12-14", # 区切りの直前は前日
      "2026-12-15 04:00:00" => "2026-12-15", # 区切りちょうどから当日
      "2026-12-15 08:59:59" => "2026-12-15", # UTC ではまだ 12/14
      "2027-01-01 02:00:00" => "2026-12-31", # 年をまたぐ
      "2026-04-01 03:00:00" => "2026-03-31"  # 月をまたぐ
    }.each do |time, date|
      it "東京の #{time} は #{date}" do
        expect(described_class.at(tokyo(time).utc, store:)).to eq Date.parse(date)
      end
    end

    it "店舗ごとの区切りの時刻とタイムゾーンを使う" do
      store.business_day_start = "05:30"
      expect(described_class.at(tokyo("2026-12-15 05:29:59"), store:)).to eq Date.new(2026, 12, 14)
      expect(described_class.at(tokyo("2026-12-15 05:30:00"), store:)).to eq Date.new(2026, 12, 15)

      store.time_zone = "UTC"
      expect(described_class.at(tokyo("2026-12-15 14:29:59"), store:)).to eq Date.new(2026, 12, 14)
    end

    it "夏時間に切り替わる日も、時計の表示どおりに区切る" do
      store.time_zone = "America/New_York" # 2026-03-08 は 2 時が 3 時になる
      expect(described_class.at(Time.utc(2026, 3, 8, 7, 59, 59), store:)).to eq Date.new(2026, 3, 7)
      expect(described_class.at(Time.utc(2026, 3, 8, 8), store:)).to eq Date.new(2026, 3, 8)
    end

    it "時刻でない値（画面から来た文字列や日付）は受け取らない" do
      expect { described_class.at("2026-12-15 12:00", store:) }.to raise_error(ArgumentError)
      expect { described_class.at(Date.new(2026, 12, 15), store:) }.to raise_error(ArgumentError)
    end
  end

  describe ".next_open_day（届く日）" do
    let(:saturday) { Date.new(2026, 12, 19) }

    it "翌日。定休日なら、定休日でない日まで進める" do
      expect(described_class.next_open_day(saturday - 1, store:)).to eq saturday
      expect(described_class.next_open_day(saturday, store:)).to eq saturday + 2

      store.closed_wdays = [ 0, 1 ]
      expect(described_class.next_open_day(saturday, store:)).to eq saturday + 3
    end

    it "日曜が定休日でなければ、土曜の次は日曜" do
      store.closed_wdays = []
      expect(described_class.next_open_day(saturday, store:)).to eq saturday + 1
    end

    it "すべての曜日が定休日なら、終わらない計算をせず例外にする" do
      store.closed_wdays = (0..6).to_a
      expect { described_class.next_open_day(saturday, store:) }.to raise_error(ArgumentError)
    end
  end
end
