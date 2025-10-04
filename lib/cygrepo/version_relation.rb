# frozen_string_literal: true

module Cygrepo
  # Represents a package dependency with optional version constraint
  class VersionRelation
    attr_reader :package, :operator, :version

    # @param package [String] Package name
    # @param operator [String, nil] Comparison operator (=, <=, >=, <, >) or nil
    # @param version [String, nil] Version string or nil
    def initialize(package, operator = nil, version = nil)
      @package = package
      @operator = operator
      @version = version
    end

    # @return [Boolean] True if this relation has a version constraint
    def versioned?
      !@operator.nil? && !@version.nil?
    end
  end
end
