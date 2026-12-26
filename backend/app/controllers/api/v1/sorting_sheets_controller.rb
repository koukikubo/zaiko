module Api
  module V1
    # 仕分け表（FR-18）。そのままなら JSON（画面用）、.pdf を付ければ印刷用
    class SortingSheetsController < BaseController
      access :session, :show

      def show
        sheet = Reports::SortingSheet.new(store: current_store, delivery_date: sent_date(:delivery_date))
        return send_data(sheet.to_pdf, filename: sheet.filename, type: :pdf, disposition: :inline) if params[:format] == "pdf"

        render json: { stock_locations: sheet.places }
      end
    end
  end
end
