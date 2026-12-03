# frozen_string_literal: true

require "digest"
require "yaml"

module TogodxMcp
  # Serves Agent Skills over MCP (SEP-2640, extension
  # "io.modelcontextprotocol/skills"). Each skill is a directory holding a
  # SKILL.md with YAML frontmatter plus supporting files; every file is an MCP
  # resource at skill://<name>/<path>. Files can also be generated at startup
  # (e.g. the attribute list built from the live catalog), so their content and
  # digests always match what this process serves.
  class SkillStore
    EXTENSION = "io.modelcontextprotocol/skills"
    SCHEME = "skill://"
    ROOT = File.expand_path("skills", __dir__)
    NAME_PATTERN = /\A[a-z0-9]+(-[a-z0-9]+)*\z/
    MAX_NAME_LENGTH = 64
    MAX_DESCRIPTION_LENGTH = 1024
    # SEP-2640 limits per skill.
    MAX_FILES = 512
    MAX_BYTES = 16 * 1024 * 1024
    MIME_TYPES = { ".md" => "text/markdown", ".json" => "application/json", ".txt" => "text/plain" }.freeze

    Skill = Struct.new(:name, :frontmatter, :files, keyword_init: true)

    # generated: { "skill-name/relative/path" => content } added to the files on disk.
    def initialize(root: ROOT, generated: {})
      @skills = load_skills(root, generated)
    end

    def names
      @skills.keys
    end

    # skills/list result. All skills fit in one page.
    def list
      { resultType: "complete", skills: @skills.values.map { |skill| entry(skill) } }
    end

    # skills/get result, or nil when the URI is not a SKILL.md this server serves.
    def get(uri)
      skill = skill_for_skill_md(uri)
      skill && { resultType: "complete", skill: entry(skill) }
    end

    # resources/read contents, or nil for an unknown URI.
    def read(uri)
      @skills.each_value do |skill|
        path = relative_path(skill, uri)
        content = path && skill.files[path]
        return [{ uri: uri, mimeType: mime_type(path), text: content }] if content
      end
      nil
    end

    # Every skill file as an MCP resource for resources/list. SKILL.md carries
    # the skill's name and description.
    def resources
      @skills.values.flat_map do |skill|
        skill.files.map do |path, content|
          skill_md = path == "SKILL.md"
          MCP::Resource.new(
            uri: uri_for(skill, path),
            name: skill_md ? skill.name : "#{skill.name}/#{path}",
            description: skill_md ? skill.frontmatter["description"] : nil,
            mime_type: mime_type(path),
            size: content.bytesize
          )
        end
      end
    end

    private

    def load_skills(root, generated)
      files_by_skill = Hash.new { |hash, key| hash[key] = {} }
      Dir.glob("*/**/*", base: root).sort.each do |relative|
        absolute = File.join(root, relative)
        next unless File.file?(absolute)

        name, path = relative.split("/", 2)
        files_by_skill[name][path] = File.read(absolute, encoding: "UTF-8")
      end
      generated.each do |relative, content|
        name, path = relative.split("/", 2)
        files_by_skill[name][path] = content
      end

      files_by_skill.sort.to_h do |name, files|
        [name, build_skill(name, files.sort.to_h)]
      end
    end

    def build_skill(name, files)
      skill_md = files["SKILL.md"] or raise ArgumentError, "skill #{name}: SKILL.md is missing"
      frontmatter = parse_frontmatter(name, skill_md)
      validate!(name, frontmatter, files)
      Skill.new(name: name, frontmatter: frontmatter, files: files)
    end

    def parse_frontmatter(name, text)
      match = text.match(/\A---\s*\n(.*?)\n---\s*\n/m)
      raise ArgumentError, "skill #{name}: SKILL.md must start with YAML frontmatter" unless match

      data = YAML.safe_load(match[1])
      raise ArgumentError, "skill #{name}: frontmatter must be a mapping" unless data.is_a?(Hash)

      data
    end

    def validate!(name, frontmatter, files)
      unless frontmatter["name"] == name
        raise ArgumentError, "skill #{name}: frontmatter name must equal the directory name"
      end
      unless name.match?(NAME_PATTERN) && name.length <= MAX_NAME_LENGTH
        raise ArgumentError, "skill #{name}: name must be lowercase letters, digits and hyphens (max #{MAX_NAME_LENGTH})"
      end

      description = frontmatter["description"].to_s
      if description.empty? || description.length > MAX_DESCRIPTION_LENGTH
        raise ArgumentError, "skill #{name}: description must be 1-#{MAX_DESCRIPTION_LENGTH} characters"
      end
      raise ArgumentError, "skill #{name}: more than #{MAX_FILES} files" if files.size > MAX_FILES
      raise ArgumentError, "skill #{name}: larger than #{MAX_BYTES} bytes" if files.values.sum(&:bytesize) > MAX_BYTES
    end

    def entry(skill)
      {
        uri: uri_for(skill, "SKILL.md"),
        frontmatter: skill.frontmatter,
        resources: skill.files.map do |path, content|
          { uri: uri_for(skill, path), digest: "sha256:#{Digest::SHA256.hexdigest(content)}", size: content.bytesize }
        end,
      }
    end

    def skill_for_skill_md(uri)
      @skills.values.find { |skill| uri.to_s == uri_for(skill, "SKILL.md") }
    end

    def relative_path(skill, uri)
      prefix = "#{SCHEME}#{skill.name}/"
      uri.to_s.start_with?(prefix) ? uri.to_s.delete_prefix(prefix) : nil
    end

    def uri_for(skill, path)
      "#{SCHEME}#{skill.name}/#{path}"
    end

    def mime_type(path)
      MIME_TYPES.fetch(File.extname(path), "text/plain")
    end
  end
end
