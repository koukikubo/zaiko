module Api
  module V1
    # 伝票プルーフリスト（FR-24）。そのままなら JSON（画面用）、.pdf・.csv を付ければ出力
    class ProofListsController < BaseController
      MAX_DAYS = 31

      access :manager, :show

      def show
        from, to = sent_date(:from), sent_date(:to)
        basis = params.fetch(:basis, "business_date")
        raise ActionController::BadRequest unless Reports::ProofSheet::BASES.key?(basis) && (0...MAX_DAYS).cover?(to - from)

        sheet = Reports::ProofSheet.new(store: current_store, basis:, from:, to:, history: params[:history] == "true")
        case params[:format]
        when "pdf" then send_data sheet.to_pdf, filename: "#{sheet.filename}.pdf", type: :pdf, disposition: :inline
        when "csv" then send_data sheet.to_csv, filename: "#{sheet.filename}.csv", type: :csv
        else render json: { rows: sheet.rows }
        end
      end
    end
  end
end
