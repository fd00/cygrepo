# frozen_string_literal: true

RSpec.describe Cygrepo::Parser do
  describe "#parse" do
    context "with archive information" do
      it "parses install field" do
        input = <<~SETUP
          @ pkg
          version: 1.0-1
          install: x86_64/pkg-1.0-1.tar.xz 12345 #{'a' * 128}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        install = setup.packages["pkg"].versions[:curr][0].install
        expect(install).to be_a(Cygrepo::Archive)
        expect(install.filename).to eq("x86_64/pkg-1.0-1.tar.xz")
        expect(install.size).to eq(12345)
        expect(install.hash.length).to eq(128)
        expect(install.hash_type).to eq(:sha512_hex)
      end

      it "parses source field" do
        input = <<~SETUP
          @ pkg
          version: 1.0-1
          source: x86_64/pkg-1.0-1-src.tar.xz 54321 #{'b' * 128}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        source = setup.packages["pkg"].versions[:curr][0].source
        expect(source).to be_a(Cygrepo::Archive)
        expect(source.filename).to eq("x86_64/pkg-1.0-1-src.tar.xz")
        expect(source.size).to eq(54321)
      end

      it "detects SHA512 hex hash (128 chars)" do
        input = <<~SETUP
          @ pkg
          version: 1.0-1
          install: x86_64/pkg.tar.xz 1000 #{'a' * 128}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        install = setup.packages["pkg"].versions[:curr][0].install
        expect(install.hash_type).to eq(:sha512_hex)
      end

      it "detects SHA512 base64 hash (86 chars)" do
        input = <<~SETUP
          @ pkg
          version: 1.0-1
          install: x86_64/pkg.tar.xz 1000 #{'A' * 86}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        install = setup.packages["pkg"].versions[:curr][0].install
        expect(install.hash_type).to eq(:sha512_base64)
      end

      it "detects MD5 hash (32 chars)" do
        input = <<~SETUP
          @ pkg
          version: 1.0-1
          install: x86_64/pkg.tar.xz 1000 #{'a' * 32}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        install = setup.packages["pkg"].versions[:curr][0].install
        expect(install.hash_type).to eq(:md5)
      end
    end
  end
end
