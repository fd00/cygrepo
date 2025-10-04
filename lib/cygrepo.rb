# frozen_string_literal: true

require_relative "cygrepo/version"
require_relative "cygrepo/archive"
require_relative "cygrepo/message"
require_relative "cygrepo/version_relation"
require_relative "cygrepo/package_version"
require_relative "cygrepo/package"
require_relative "cygrepo/setup"
require_relative "cygrepo/parser"

# Main module for parsing Cygwin setup.ini files
module Cygrepo
  class Error < StandardError; end

  # Parse a setup.ini file from a string or IO object
  # @param input [String, IO] The setup.ini content
  # @return [Setup] Parsed setup object
  def self.parse(input)
    parser = Parser.new(input)
    parser.parse
  end

  # Parse a setup.ini file from a file path
  # @param path [String] Path to the setup.ini file
  # @return [Setup] Parsed setup object
  def self.parse_file(path)
    File.open(path, "r") do |file|
      parse(file)
    end
  end
end
