# frozen_string_literal: true

require_relative "../tool_helpers"
require_relative "../skill_store"

module TogodxMcp
  module Tools
    class UsageGuide < MCP::Tool
      tool_name "togodx_usage_guide"
      description <<~DESC.strip
        Call this tool first every turn before other TogoDX tools.

        TogoDX/Human is a one-stop way to explore and extract human life-science
        information (gene expression, localization, interactions, compounds,
        disease, variants, and more) from natural language, then share the view
        with people through the web UI or hand the results back to the LLM to
        interpret.

        Workflow:
        1. Classify the request: exploration/extraction, ID mapping, or result fetch.
        2. Use search_attributes to propose attribute candidates; confirm with the user.
        3. Ground node IDs with breakdown, suggest_nodes, or resolve_nodes. Never invent IDs.
        4. Put narrowing criteria in filters and projection-only attributes in annotations.
        5. Convert or map user-provided IDs with convert_ids / locate_ids.
        6. Build the preset with build_preset, then preview_aggregate to check the count.
        7. run_preset to fetch the final result table (same as the web UI) for interpretation.
        8. Always also call build_share_link and give the user the URL so they can open the
           same view in the web UI; offer export_preset when they want an uploadable file.
      DESC

      input_schema(properties: {})

      BASE_GUIDE = <<~GUIDE
        # TogoDX MCP Usage Guide

        ## What this server does
        Explore and extract human life-science information in TogoDX/Human directly
        from natural language, in one stop. Coverage spans 8 categories (gene,
        protein, structure, interaction, compound, glycan, disease, variant) and
        their attributes: gene expression, subcellular localization, molecular
        interactions, drug/compound data, disease and variant associations, and more.

        The result can be used three ways:
        - Return the result table to the LLM so it can interpret/summarize for the user.
        - build_share_link: a URL that opens the same view in the web UI to share with people.
        - export_preset: a JSON file the user can upload to the web UI (Conditions JSON).

        ## Tools
        Discovery
        - list_categories: list categories and their attribute IDs.
        - get_attribute: metadata for one attribute.
        - search_attributes: find attributes by keyword.

        Grounding node IDs (never invent them)
        - breakdown: list an attribute's nodes; drill down the hierarchy with node.
        - suggest_nodes: keyword search within a classification attribute (term >= 3 chars).
        - resolve_nodes: map natural-language terms (e.g. "Lung") to node IDs.

        User-provided IDs
        - convert_ids: convert external IDs to a TogoDX dataset via TogoID.
        - locate_ids: map user IDs onto an attribute's nodes.

        Condition building, results, and sharing
        - build_preset: assemble the preset JSON (filters/annotations/queries as NATIVE arrays).
        - preview_aggregate: quick match count for a condition.
        - run_preset: run a preset end-to-end (aggregate matched IDs -> dataframe) and
          return the final result table, same as the web UI. Use this to get results
          for the LLM to interpret.
        - get_dataframe: fetch the result table for a raw dataset/filters condition.
        - build_share_link: build a URL that opens the conditions in the web UI.
        - export_preset: write the preset JSON to a file with upload instructions.

        ## Value formats (important)
        - build_preset takes filters/annotations/queries as NATIVE JSON arrays/objects.
        - preview_aggregate, get_dataframe, locate_ids take filters/annotations/queries
          as JSON-STRINGIFIED strings, e.g. filters = [{"attribute":"...","nodes":["..."]}]
          serialized to a string. This keeps one key-value format for GET and POST.
        - preview_aggregate (and run_preset internally) require a dataset plus at least
          one non-empty array of filters or queries.
        - preview_aggregate returns at most `id_limit` sample_ids (default 20, 0 = all);
          count is always the total and ids_truncated says whether IDs were cut.
        - run_preset accepts the build_preset output or a bare condition object.
        - get_dataframe resolves matching IDs itself; queries may be '[]'.
        - resolve_nodes ranks exact/prefix label matches and human terms first.
        - convert_ids takes report: "pair" to return [source, target] pairs.

        ## Rules
        - Always ground node IDs in API responses; never invent them.
        - Ask the user when multiple attributes or nodes are plausible.
        - Whenever a preset is ready, present a build_share_link URL to the user so they can
          open and verify the same view in the TogoDX/Human web UI, in addition to any
          results you fetched. Fetching results and pointing to the web UI are complementary.
        - The condition always keeps filters, annotations, and queries keys; empty ones
          stay as [] rather than being dropped.
        - attributeSet is fixed to all attributes from the catalog.

        # Workflows
        The sections below are the bodies of this server's skills (skill://togodx-query,
        skill://togodx-chain, skill://togodx-map-ids), included here for clients that do
        not load skills. Where they mention references/attributes.md, use list_categories
        and search_attributes instead.
      GUIDE

      # Skill files appended to the guide, in order. The guide is built from them
      # so clients without skill support get the same workflows.
      SKILL_FILES = %w[
        togodx-query/SKILL.md
        togodx-query/references/grounding.md
        togodx-chain/SKILL.md
        togodx-map-ids/SKILL.md
      ].freeze

      # A skill file without its frontmatter, headings demoted one level.
      def self.skill_section(path)
        text = File.read(File.join(SkillStore::ROOT, path), encoding: "UTF-8")
        text = text.sub(/\A---\s*\n.*?\n---\s*\n/m, "")
        text.gsub(/^(#+ )/, "#\\1").strip
      end

      GUIDE = ([BASE_GUIDE] + SKILL_FILES.map { |path| skill_section(path) }).join("\n\n") + "\n"

      def self.call(server_context: nil)
        ToolHelpers.text_response(GUIDE)
      end
    end
  end
end
