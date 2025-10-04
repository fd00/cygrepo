# frozen_string_literal: true

module Cygrepo
  # Represents a specific version of a package
  class PackageVersion
    attr_accessor :version, :install, :source, :source_package, :depends2

    def initialize
      @version = nil
      @install = nil
      @source = nil
      @source_package = nil
      @depends2 = []
    end
  end
end
