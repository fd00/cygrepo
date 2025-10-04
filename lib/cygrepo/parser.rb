# frozen_string_literal: true

module Cygrepo
  # Parser for setup.ini files
  class Parser
    # Parser states
    STATE_HEADER = :header
    STATE_PACKAGE = :package
    STATE_VERSION = :version

    def initialize(input)
      @lines = input.is_a?(String) ? input.lines : input.readlines
      @line_num = 0
      @state = STATE_HEADER
      @setup = Setup.new
      @current_package = nil
      @current_version = nil
      @current_label = :curr
      @multiline_field = nil
      @multiline_value = nil
    end

    # Parse the input and return a Setup object
    # @return [Setup]
    def parse
      @lines.each_with_index do |line, idx|
        @line_num = idx + 1
        process_line(line.chomp)
      end

      # Finalize any pending package or version
      finalize_version if @current_version
      finalize_package if @current_package

      @setup
    end

    private

    def process_line(line)
      # Handle multi-line fields
      if @multiline_field
        if field_name_line?(line) && !continuation_line?(line)
          finalize_multiline_field
          process_normal_line(line)
        else
          @multiline_value << "\n" << line
        end
        return
      end

      process_normal_line(line)
    end

    def continuation_line?(line)
      # Lines that start with lowercase or are clearly continuations
      # are part of multi-line field content, not new field names
      return false unless @multiline_field == :ldesc
      
      # If it's a valid field name at this state, it's not a continuation
      field = line[/^([^:]+):/, 1]
      return true unless field
      
      # Check if it's a known field name
      case @state
      when STATE_PACKAGE
        !%w[sdesc ldesc category Section requires message replace-versions 
            build-depends obsoletes conflicts provides version].include?(field)
      when STATE_VERSION
        !%w[version install source Source depends2 depends build-depends].include?(field)
      else
        false
      end
    end

    def process_normal_line(line)
      # Skip empty lines and comments
      return if line.strip.empty? || line.start_with?("#")

      # Check for package block start
      if line.start_with?("@ ") || line.start_with?("Package: ")
        handle_package_start(line)
        return
      end

      # Check for version label
      if line =~ /^\[(.+)\]$/
        handle_version_label(Regexp.last_match(1))
        return
      end

      # Parse field line
      if line =~ /^([^:]+):\s*(.*)$/
        field_name = Regexp.last_match(1).strip
        field_value = Regexp.last_match(2).strip
        handle_field(field_name, field_value)
      else
        warn "Unrecognized line format at line #{@line_num}: #{line}" unless line.strip.empty?
      end
    end

    def field_name_line?(line)
      line =~ /^([^:]+):\s/ && !line.start_with?("http://", "https://", "ftp://")
    end

    def handle_package_start(line)
      # Finalize previous package
      finalize_version if @current_version
      finalize_package if @current_package

      # Extract package name
      name = if line.start_with?("@ ")
               line[2..].strip
             else
               line.sub(/^Package:\s*/, "").strip
             end

      @current_package = Package.new(name)
      @current_version = nil
      @current_label = :curr
      @state = STATE_PACKAGE
    end

    def handle_version_label(label)
      finalize_version if @current_version

      @current_label = label.to_sym
      @current_version = PackageVersion.new
      @state = STATE_VERSION
    end

    def handle_field(name, value)
      case @state
      when STATE_HEADER
        handle_header_field(name, value)
      when STATE_PACKAGE
        handle_package_field(name, value)
      when STATE_VERSION
        handle_version_field(name, value)
      end
    end

    def handle_header_field(name, value)
      case name
      when "setup-timestamp"
        @setup.setup_timestamp = value
      when "setup-version"
        @setup.setup_version = value
      when "setup-minimum-version", "setup_minimum_version"
        @setup.setup_minimum_version = value
      when "release"
        @setup.release = value
      when "arch"
        @setup.arch = value
      when "include-setup"
        # Include-setup is a valid header field, but we don't need to store it
        # It's used for modular setup.ini files
      else
        # Forward compatibility: ignore unrecognized fields
        warn "Unrecognized header field '#{name}' at line #{@line_num}"
      end
    end

    def handle_package_field(name, value)
      case name
      when "sdesc"
        @current_package.sdesc = unquote(value)
      when "ldesc"
        start_multiline_field(:ldesc, value)
      when "category", "Section"
        @current_package.category = value.split
      when "requires"
        @current_package.requires = value.split
      when "message"
        start_multiline_field(:message, value)
      when "replace-versions"
        @current_package.replace_versions = value.split
      when "build-depends"
        @current_package.build_depends = parse_version_relations(value)
      when "obsoletes"
        @current_package.obsoletes = parse_version_relations(value)
      when "conflicts"
        @current_package.conflicts = parse_version_relations(value)
      when "provides"
        @current_package.provides = value.split(/,\s*/)
      when "version"
        # Version field triggers transition to VERSION state
        handle_version_label("curr") unless @current_version
        @current_version.version = value
      else
        # Could be a version field
        handle_version_field(name, value)
      end
    end

    def handle_version_field(name, value)
      # Create version if not exists (implicit [curr])
      unless @current_version
        @current_version = PackageVersion.new
        @state = STATE_VERSION
      end

      case name
      when "version"
        @current_version.version = value
      when "install"
        @current_version.install = parse_archive(value)
      when "source"
        @current_version.source = parse_archive(value)
      when "Source"
        @current_version.source_package = value
      when "depends2", "depends"
        @current_version.depends2 = parse_version_relations(value)
      when "build-depends", "obsoletes", "conflicts", "provides", "category"
        # These fields can appear at both package and version level in real setup.ini files
        # At version level, we apply them to the package for compatibility
        if @current_package
          case name
          when "category"
            @current_package.category = value.split
          when "provides"
            @current_package.provides = value.split(/,\s*/)
          when "build-depends"
            @current_package.build_depends = parse_version_relations(value)
          when "obsoletes"
            @current_package.obsoletes = parse_version_relations(value)
          when "conflicts"
            @current_package.conflicts = parse_version_relations(value)
          end
        end
      else
        # Only warn about truly unrecognized fields, not continuation lines
        warn "Unrecognized version field '#{name}' at line #{@line_num}" unless name.include?(' ')
      end
    end

    def start_multiline_field(field, value)
      @multiline_field = field
      @multiline_value = value
    end

    def finalize_multiline_field
      value = unquote(@multiline_value)
      case @multiline_field
      when :ldesc
        @current_package.ldesc = value
      when :message
        # Parse message format: id "text"
        if @multiline_value =~ /^(\S+)\s+"(.*)"/m
          @current_package.message = Message.new(Regexp.last_match(1), Regexp.last_match(2))
        else
          warn "Invalid message format at line #{@line_num}"
        end
      end
      @multiline_field = nil
      @multiline_value = nil
    end

    def finalize_version
      return unless @current_version && @current_package

      @current_package.add_version(@current_label, @current_version)
      @current_version = nil
    end

    def finalize_package
      return unless @current_package

      @setup.add_package(@current_package)
      @current_package = nil
    end

    def unquote(str)
      return str if str.nil?

      str = str.strip
      if str.start_with?('"') && str.end_with?('"')
        str[1...-1]
      else
        str
      end
    end

    def parse_archive(value)
      parts = value.split
      return nil if parts.length < 3

      filename = parts[0]
      size = parts[1].to_i
      hash = parts[2]

      hash_type = detect_hash_type(hash)
      Archive.new(filename, size, hash, hash_type)
    end

    def detect_hash_type(hash)
      case hash.length
      when 128
        :sha512_hex
      when 86
        :sha512_base64
      when 32
        :md5
      else
        warn "Unknown hash format with length #{hash.length} at line #{@line_num}"
        :unknown
      end
    end

    def parse_version_relations(value)
      return [] if value.nil? || value.empty?

      relations = []
      value.split(/,\s*/).each do |part|
        part = part.strip
        # Match: package (operator version) or just package
        if part =~ /^(\S+)\s*\(\s*([<>=]+)\s+([^)]+)\)$/
          package = Regexp.last_match(1)
          operator = Regexp.last_match(2)
          version = Regexp.last_match(3).strip
          relations << VersionRelation.new(package, operator, version)
        else
          relations << VersionRelation.new(part)
        end
      end
      relations
    end
  end
end
