# frozen_string_literal: true

RSpec.describe Cygrepo::Parser do
  describe "#parse" do
    context "with version relations" do
      it "parses version relations without constraints" do
        input = <<~SETUP
          @ pkg
          build-depends: pkg1, pkg2, pkg3
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        deps = setup.packages["pkg"].build_depends
        expect(deps.length).to eq(3)
        expect(deps[0].package).to eq("pkg1")
        expect(deps[0].operator).to be_nil
        expect(deps[0].version).to be_nil
      end

      it "parses version relations with constraints" do
        input = <<~SETUP
          @ pkg
          build-depends: pkg1 ( >= 1.0 ), pkg2 ( < 2.0 )
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        deps = setup.packages["pkg"].build_depends
        expect(deps.length).to eq(2)
        expect(deps[0].package).to eq("pkg1")
        expect(deps[0].operator).to eq(">=")
        expect(deps[0].version).to eq("1.0")
        expect(deps[1].package).to eq("pkg2")
        expect(deps[1].operator).to eq("<")
        expect(deps[1].version).to eq("2.0")
      end

      it "parses obsoletes" do
        input = <<~SETUP
          @ pkg
          obsoletes: old-pkg
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        obs = setup.packages["pkg"].obsoletes
        expect(obs.length).to eq(1)
        expect(obs[0].package).to eq("old-pkg")
      end

      it "parses conflicts" do
        input = <<~SETUP
          @ pkg
          conflicts: bad-pkg ( >= 1.0 )
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        conf = setup.packages["pkg"].conflicts
        expect(conf.length).to eq(1)
        expect(conf[0].package).to eq("bad-pkg")
        expect(conf[0].operator).to eq(">=")
        expect(conf[0].version).to eq("1.0")
      end
    end

    context "with depends2 and depends" do
      it "parses depends2" do
        input = <<~SETUP
          @ pkg
          version: 1.0-1
          depends2: cygwin, libfoo ( >= 2.0 )
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        deps = setup.packages["pkg"].versions[:curr][0].depends2
        expect(deps.length).to eq(2)
        expect(deps[0].package).to eq("cygwin")
        expect(deps[1].package).to eq("libfoo")
        expect(deps[1].operator).to eq(">=")
        expect(deps[1].version).to eq("2.0")
      end

      it "parses depends as synonym for depends2" do
        input = <<~SETUP
          @ pkg
          version: 1.0-1
          depends: cygwin
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        deps = setup.packages["pkg"].versions[:curr][0].depends2
        expect(deps.length).to eq(1)
        expect(deps[0].package).to eq("cygwin")
      end
    end

    context "with Source package reference" do
      it "parses Source field" do
        input = <<~SETUP
          @ pkg-dev
          version: 1.0-1
          Source: pkg-src
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        source_pkg = setup.packages["pkg-dev"].versions[:curr][0].source_package
        expect(source_pkg).to eq("pkg-src")
      end
    end
  end
end
