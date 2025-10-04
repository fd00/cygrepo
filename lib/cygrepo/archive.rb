# frozen_string_literal: true

module Cygrepo
  # Represents an archive file (install or source tarball)
  class Archive
    attr_reader :filename, :size, :hash, :hash_type

    # @param filename [String] Relative path to the tarball
    # @param size [Integer] File size in bytes
    # @param hash [String] Checksum string
    # @param hash_type [Symbol] :sha512_hex, :sha512_base64, or :md5
    def initialize(filename, size, hash, hash_type)
      @filename = filename
      @size = size
      @hash = hash
      @hash_type = hash_type
    end
  end
end
