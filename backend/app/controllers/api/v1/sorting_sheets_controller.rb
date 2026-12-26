module Api
  module V1
    # 仕分け表（FR-18）
    class SortingSheetsController < BaseController
      access :session, :show

      def show
        sheet = Reports::SortingSheet.new(store: current_store, delivery_date: sent_date(:delivery_date))
        render json: { stock_locations: sheet.places }
      end
    end
  end
end
