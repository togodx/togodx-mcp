# frozen_string_literal: true

require_relative "../config"
require_relative "../http_client"

module TogodxMcp
  module Client
    class Togoid
      def initialize(base_url: Config.togoid_base_url)
        @http = HttpClient.new(base_url: base_url)
      end

      # report: "target" (default, a flat list of converted IDs) or "pair"
      # ([source, target] pairs, so unconverted inputs can be found).
      def convert(ids:, route:, report: nil)
        id_list = Array(ids).flat_map { |id| id.to_s.split(/[,\s]+/) }.reject(&:empty?)
        params = { "ids" => id_list.join(","), "route" => route, "format" => "json" }
        params["report"] = report if report
        @http.get("/convert", params: params)
      end
    end
  end
end
