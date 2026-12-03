# frozen_string_literal: true

require "mcp"

require_relative "catalog"
require_relative "client/togodx"
require_relative "client/togoid"
require_relative "skill_store"
require_relative "tools/registry"

module TogodxMcp
  class Server
    INSTRUCTIONS = <<~TEXT.strip
      TogoDX/Human MCP server. Start with togodx_usage_guide, or with the
      togodx-query skill if your client loads skills from this server.

      A one-stop way to explore and extract human life-science information in
      TogoDX/Human (gene expression, localization, interactions, compounds,
      disease, variants, and more) from natural language. Search attributes and
      ground every node ID in API responses (never invent IDs), then:
      - run_preset to fetch the final result table (same as the web UI) for the
        LLM to interpret, and
      - always also give the user a build_share_link URL (and export_preset when
        they want a file) so they can open and verify the same conditions in the
        TogoDX/Human web UI. Returning results and guiding to the web UI are
        complementary, not either/or.
    TEXT

    def self.build
      catalog = Catalog.load
      server_context = {
        catalog: catalog,
        togodx: Client::Togodx.new,
        togoid: Client::Togoid.new,
      }

      skills = SkillStore.new(generated: { ATTRIBUTES_PATH => attributes_markdown(catalog) })
      server = MCP::Server.new(
        name: "togodx-mcp",
        version: VERSION,
        instructions: INSTRUCTIONS,
        tools: Tools::Registry.all,
        resources: skills.resources,
        server_context: server_context,
        capabilities: {
          tools: { listChanged: true },
          resources: {},
          logging: {},
          extensions: { SkillStore::EXTENSION => {} },
        },
      )
      register_skills(server, skills)
      server
    end

    ATTRIBUTES_PATH = "togodx-query/references/attributes.md"

    # Skills over MCP (SEP-2640): skills/list, skills/get, and resources/read
    # for skill:// files. Unknown URIs are invalid params (-32602).
    def self.register_skills(server, skills)
      server.define_custom_method(method_name: "skills/list") { |_params| skills.list }
      server.define_custom_method(method_name: "skills/get") do |params|
        uri = params[:uri] || params["uri"]
        skills.get(uri) || raise(MCP::Server::RequestHandlerError.new(
          "Unknown skill: #{uri}", params,
          error_type: :invalid_params,
          error_code: ::JsonRpcHandler::ErrorCode::INVALID_PARAMS
        ))
      end
      server.resources_read_handler do |params|
        uri = params[:uri] || params["uri"]
        skills.read(uri) || raise(MCP::Server::ResourceNotFoundError.new(uri, params))
      end
    end

    # The attribute list in the togodx-query skill, built from the live catalog
    # so it never drifts from the attributes this server accepts.
    def self.attributes_markdown(catalog)
      lines = ["# TogoDX/Human attributes", "",
               "Generated from the live catalog. `dataset` is the attribute's own dataset.", ""]
      catalog.categories.each do |category|
        lines << "## #{category['label']} (`#{category['id']}`)" << ""
        lines << "| attribute | label | dataset | description |" << "|---|---|---|---|"
        category["attributes"].each do |id|
          meta = catalog.get(id) || {}
          cells = [id, meta["label"], meta["dataset"], meta["description"]].map { |v| v.to_s.gsub("|", "\\|").gsub(/\s+/, " ") }
          lines << "| `#{cells[0]}` | #{cells[1]} | `#{cells[2]}` | #{cells[3]} |"
        end
        lines << ""
      end
      lines.join("\n")
    end

    def self.run_stdio
      transport = MCP::Server::Transports::StdioTransport.new(build)
      transport.open
    end

    # Rack app for the Streamable HTTP transport. The MCP server (and its
    # catalog + downstream clients) is built once here and reused across
    # requests, so mount the returned app in a long-running Rack server.
    def self.rack_app(stateless: Config.mcp_stateless?, enable_json_response: Config.mcp_enable_json_response?)
      MCP::Server::Transports::StreamableHTTPTransport.new(
        build,
        stateless: stateless,
        enable_json_response: enable_json_response
      )
    end
  end
end
