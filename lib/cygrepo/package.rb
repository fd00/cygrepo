# frozen_string_literal: true

module Cygrepo
  # Represents a Cygwin package with all its metadata and versions
  class Package
    attr_reader :name, :versions
    attr_accessor :sdesc, :ldesc, :category, :requires, :replace_versions,
                  :message, :build_depends, :obsoletes, :conflicts, :provides

    def initialize(name)
      @name = name
      @sdesc = nil
      @ldesc = nil
      @category = []
      @requires = []
      @replace_versions = []
      @message = nil
      @build_depends = []
      @obsoletes = []
      @conflicts = []
      @provides = []
      @versions = {} # Hash<Symbol, Array<PackageVersion>>
    end

    # Add a version to this package
    # @param label [Symbol] Version label (:curr, :prev, :test, or custom)
    # @param package_version [PackageVersion] Version to add
    def add_version(label, package_version)
      @versions[label] ||= []
      @versions[label] << package_version
    end
  end
end
