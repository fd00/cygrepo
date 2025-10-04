# frozen_string_literal: true

RSpec.describe Cygrepo::Parser do
  describe "#parse" do
    context "with version information" do
      it "parses implicit [curr] version" do
        input = <<~SETUP
          @ pkg
          version: 1.0.0-1
          install: x86_64/pkg-1.0.0-1.tar.xz 1000 #{'a' * 128}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        versions = setup.packages["pkg"].versions[:curr]
        expect(versions).not_to be_nil
        expect(versions.length).to eq(1)
        expect(versions[0].version).to eq("1.0.0-1")
      end

      it "parses explicit [curr] version" do
        input = <<~SETUP
          @ pkg
          [curr]
          version: 1.0.0-1
          install: x86_64/pkg-1.0.0-1.tar.xz 1000 #{'a' * 128}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        versions = setup.packages["pkg"].versions[:curr]
        expect(versions).not_to be_nil
        expect(versions.length).to eq(1)
      end

      it "parses [prev] version" do
        input = <<~SETUP
          @ pkg
          version: 2.0-1
          [prev]
          version: 1.0-1
          install: x86_64/pkg-1.0-1.tar.xz 1000 #{'a' * 128}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        versions = setup.packages["pkg"].versions[:prev]
        expect(versions).not_to be_nil
        expect(versions.length).to eq(1)
        expect(versions[0].version).to eq("1.0-1")
      end

      it "parses [test] version" do
        input = <<~SETUP
          @ pkg
          version: 1.0-1
          [test]
          version: 2.0-beta
          install: x86_64/pkg-2.0-beta.tar.xz 1000 #{'a' * 128}
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        versions = setup.packages["pkg"].versions[:test]
        expect(versions).not_to be_nil
        expect(versions.length).to eq(1)
        expect(versions[0].version).to eq("2.0-beta")
      end

      it "parses multiple [prev] versions" do
        input = <<~SETUP
          @ pkg
          version: 3.0-1
          [prev]
          version: 2.0-1
          [prev]
          version: 1.0-1
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        versions = setup.packages["pkg"].versions[:prev]
        expect(versions.length).to eq(2)
        expect(versions[0].version).to eq("2.0-1")
        expect(versions[1].version).to eq("1.0-1")
      end

      it "parses custom version labels" do
        input = <<~SETUP
          @ pkg
          [experimental]
          version: 1.0-alpha
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        versions = setup.packages["pkg"].versions[:experimental]
        expect(versions).not_to be_nil
        expect(versions.length).to eq(1)
      end
    end
  end
end
