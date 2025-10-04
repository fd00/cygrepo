# frozen_string_literal: true

RSpec.describe Cygrepo::Parser do
  describe "#parse" do
    context "with package blocks" do
      it "parses package starting with @ format" do
        input = <<~SETUP
          release: cygwin

          @ test-pkg
          sdesc: "Test"
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages).to have_key("test-pkg")
        expect(setup.packages["test-pkg"].name).to eq("test-pkg")
      end

      it "parses package starting with Package: format" do
        input = <<~SETUP
          release: cygwin

          Package: test-pkg
          sdesc: "Test"
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages).to have_key("test-pkg")
        expect(setup.packages["test-pkg"].name).to eq("test-pkg")
      end

      it "parses multiple packages" do
        input = <<~SETUP
          release: cygwin

          @ pkg1
          sdesc: "Package 1"

          @ pkg2
          sdesc: "Package 2"
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages).to have_key("pkg1")
        expect(setup.packages).to have_key("pkg2")
      end
    end

    context "with package fields" do
      it "parses sdesc" do
        input = <<~SETUP
          @ pkg
          sdesc: "Short description"
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages["pkg"].sdesc).to eq("Short description")
      end

      it "parses multi-line ldesc" do
        input = <<~SETUP
          @ pkg
          ldesc: "Long description
          that spans multiple lines
          with preserved formatting."
          category: Base
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages["pkg"].ldesc).to eq("Long description\nthat spans multiple lines\nwith preserved formatting.")
      end

      it "parses category as space-separated list" do
        input = <<~SETUP
          @ pkg
          category: Base Devel Test
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages["pkg"].category).to eq(["Base", "Devel", "Test"])
      end

      it "parses Section as alias for category" do
        input = <<~SETUP
          @ pkg
          Section: Base Devel
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages["pkg"].category).to eq(["Base", "Devel"])
      end

      it "parses requires as space-separated list" do
        input = <<~SETUP
          @ pkg
          requires: pkg1 pkg2 pkg3
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages["pkg"].requires).to eq(["pkg1", "pkg2", "pkg3"])
      end

      it "parses replace-versions" do
        input = <<~SETUP
          @ pkg
          replace-versions: 1.0-1 2.0-1
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages["pkg"].replace_versions).to eq(["1.0-1", "2.0-1"])
      end

      it "parses provides as comma-separated list" do
        input = <<~SETUP
          @ pkg
          provides: pkg-alias, another-alias
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.packages["pkg"].provides).to eq(["pkg-alias", "another-alias"])
      end

      it "parses message with id and text" do
        input = <<~SETUP
          @ pkg
          message: msgid "This is a message
          that spans multiple lines"
          category: Base
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        msg = setup.packages["pkg"].message
        expect(msg).to be_a(Cygrepo::Message)
        expect(msg.id).to eq("msgid")
        expect(msg.text).to eq("This is a message\nthat spans multiple lines")
      end
    end
  end
end
