# 仕入先へ FAX する発注書（FR-17）。商品と数量の合計だけを載せ、保管場所の内訳と単価は載せない（決定記録 0006）。
# 商品名・単位は、発注したときの控えを使う。後でマスタを変えても、送ったものと同じ内容になる。
module Reports
  class OrderSheet
    def initialize(order) = @order = order

    def filename = "発注書_#{@order.supplier.name}_#{@order.business_date}_#{@order.sequence}.pdf"
    def to_pdf = Pdf.render(title: "発注書", notes:, sections: [ section ], font_size: 13)

    def notes
      [ @order.supplier.addressee, "",
        "発注番号　#{@order.id}", "発注日　　#{I18n.l(@order.business_date, format: :long)}",
        "納品日　　#{I18n.l(@order.delivery_date, format: :long)}", "発注元　　#{@order.store.name}",
        *("※追加の発注です。先にお送りした発注書とあわせて納品をお願いします。" if additional?) ]
    end

    def section
      rows = @order.lines.order(:id).map { [ it.item_name_snapshot, Pdf.number(it.quantity), it.purchase_unit_name_snapshot ] }
      Pdf::Section.new(heading: nil, columns: %w[商品 数量 単位], rows:, widths: [ 6, 2, 2 ])
    end

    private

    def additional?
      PurchaseOrder.where(supplier: @order.supplier, business_date: @order.business_date, sequence: ...@order.sequence)
                   .where.not(status: "cancelled").exists?
    end
  end
end
