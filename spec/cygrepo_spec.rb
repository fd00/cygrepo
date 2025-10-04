# frozen_string_literal: true

RSpec.describe Cygrepo do
  it "has a version number" do
    expect(Cygrepo::VERSION).not_to be nil
  end

  describe ".parse" do
    it "parses a simple setup.ini string" do
      input = <<~SETUP
        # Comment line
        release: cygwin
        arch: x86_64
        setup-timestamp: 1234567890

        @ test-package
        sdesc: "Test package"
        ldesc: "A test package for testing"
        category: Base Test
        version: 1.0.0-1
        install: x86_64/test-package-1.0.0-1.tar.xz 1000 #{'a' * 128}
      SETUP

      setup = Cygrepo.parse(input)

      expect(setup).to be_a(Cygrepo::Setup)
      expect(setup.release).to eq("cygwin")
      expect(setup.arch).to eq("x86_64")
      expect(setup.setup_timestamp).to eq("1234567890")

      expect(setup.packages).to have_key("test-package")
      pkg = setup.packages["test-package"]
      expect(pkg.name).to eq("test-package")
      expect(pkg.sdesc).to eq("Test package")
      expect(pkg.ldesc).to eq("A test package for testing")
      expect(pkg.category).to eq(["Base", "Test"])

      expect(pkg.versions[:curr]).to be_an(Array)
      expect(pkg.versions[:curr].length).to eq(1)
      version = pkg.versions[:curr].first
      expect(version.version).to eq("1.0.0-1")
      expect(version.install).to be_a(Cygrepo::Archive)
      expect(version.install.filename).to eq("x86_64/test-package-1.0.0-1.tar.xz")
      expect(version.install.size).to eq(1000)
      expect(version.install.hash_type).to eq(:sha512_hex)
    end
  end

  describe ".parse_file" do
    it "parses a setup.ini file" do
      fixture_path = File.expand_path("fixtures/sample_setup.ini", __dir__)
      setup = Cygrepo.parse_file(fixture_path)

      expect(setup).to be_a(Cygrepo::Setup)
      expect(setup.release).to eq("cygwin")
      expect(setup.arch).to eq("x86_64")
      expect(setup.packages).not_to be_empty
    end
  end
end
