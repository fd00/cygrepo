# frozen_string_literal: true

RSpec.describe Cygrepo::Parser do
  describe "#parse" do
    context "with header fields" do
      it "parses all header fields" do
        input = <<~SETUP
          # Comment
          release: cygwin
          arch: x86_64
          setup-timestamp: 1481478212
          setup-version: 2.876
          setup-minimum-version: 2.903

          @ dummy
          sdesc: "dummy"
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.release).to eq("cygwin")
        expect(setup.arch).to eq("x86_64")
        expect(setup.setup_timestamp).to eq("1481478212")
        expect(setup.setup_version).to eq("2.876")
        expect(setup.setup_minimum_version).to eq("2.903")
      end

      it "ignores comment lines" do
        input = <<~SETUP
          # This is a comment
          release: cygwin
          # Another comment
          arch: x86_64

          @ dummy
          sdesc: "dummy"
        SETUP

        parser = Cygrepo::Parser.new(input)
        setup = parser.parse

        expect(setup.release).to eq("cygwin")
        expect(setup.arch).to eq("x86_64")
      end
    end
  end
end
