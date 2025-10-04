# frozen_string_literal: true

module Cygrepo
  # Represents a message displayed during package installation
  class Message
    attr_reader :id, :text

    # @param id [String] Message identifier
    # @param text [String] Message text (may be multi-line)
    def initialize(id, text)
      @id = id
      @text = text
    end
  end
end
