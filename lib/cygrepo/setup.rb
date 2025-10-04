# frozen_string_literal: true

module Cygrepo
  # Represents a complete setup.ini file with repository metadata and packages
  class Setup
    attr_accessor :setup_timestamp, :setup_version, :setup_minimum_version, :release, :arch
    attr_reader :packages

    def initialize
      @setup_timestamp = nil
      @setup_version = nil
      @setup_minimum_version = nil
      @release = nil
      @arch = nil
      @packages = {} # Hash<String, Package>
    end

    # Add a package to this setup
    # @param package [Package] Package to add
    def add_package(package)
      @packages[package.name] = package
    end
  end
end
