# frozen_string_literal: true

require_relative "lib/cygrepo/version"

Gem::Specification.new do |spec|
  spec.name = "cygrepo"
  spec.version = Cygrepo::VERSION
  spec.authors = ["Daisuke Fujimura (fd0)"]
  spec.email = ["booleanlabel@gmail.com"]

  spec.summary = "Parser for Cygwin setup.ini repository metadata files"
  spec.description = "Cygrepo provides a Ruby API to parse and access Cygwin setup.ini files, " \
                     "including repository metadata, package information, versions, and dependencies."
  spec.homepage = "https://github.com/fd00/cygrepo"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 2.7.0"

  spec.metadata["allowed_push_host"] = "https://rubygems.org"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/fd00/cygrepo"
  spec.metadata["changelog_uri"] = "https://github.com/fd00/cygrepo/blob/master/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) || f.start_with?(*%w[bin/ test/ spec/ features/ .git .circleci appveyor])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Uncomment to register a new dependency of your gem
  # spec.add_dependency "example-gem", "~> 1.0"

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
end
