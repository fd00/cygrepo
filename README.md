# Cygrepo

A Ruby library for parsing Cygwin `setup.ini` repository metadata files.

## Overview

Cygrepo provides a clean, structured API to parse and access Cygwin package repository metadata from `setup.ini` files. It handles repository-level information, package details, version information, dependencies, and more.

This library is developed using GitHub Copilot.

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'cygrepo'
```

And then execute:

    $ bundle install

Or install it yourself as:

    $ gem install cygrepo

## Usage

### Basic Usage

```ruby
require 'cygrepo'

# Parse from a file
setup = Cygrepo.parse_file('setup.ini')

# Or parse from a string
content = File.read('setup.ini')
setup = Cygrepo.parse(content)

# Access repository metadata
puts "Release: #{setup.release}"          # => "cygwin"
puts "Architecture: #{setup.arch}"        # => "x86_64"
puts "Setup version: #{setup.setup_version}"
puts "Total packages: #{setup.packages.size}"
```

### Working with Packages

```ruby
# Get a specific package
bash = setup.packages['bash']

puts bash.name                    # => "bash"
puts bash.sdesc                   # => "The GNU Bourne Again SHell"
puts bash.ldesc                   # => Long description text
puts bash.category.join(', ')     # => "Base, Shells"

# Access different versions
current = bash.versions[:curr].first
puts current.version              # => "5.2.21-1"
puts current.install.filename     # => "x86_64/release/bash/bash-5.2.21-1.tar.xz"
puts current.install.size         # => File size in bytes
puts current.install.hash         # => SHA512 hash
puts current.install.hash_type    # => :sha512_hex

# Check dependencies
current.depends2.each do |dep|
  if dep.versioned?
    puts "#{dep.package} #{dep.operator} #{dep.version}"
  else
    puts dep.package
  end
end

# Access previous versions
bash.versions[:prev]&.each do |ver|
  puts "Previous version: #{ver.version}"
end
```

### Iterating Through All Packages

```ruby
setup.packages.each do |name, package|
  puts "#{name}: #{package.sdesc}"
  
  # Check if package has current version
  if package.versions[:curr]&.any?
    curr = package.versions[:curr].first
    puts "  Version: #{curr.version}"
    puts "  Dependencies: #{curr.depends2.size}"
  end
end
```

## Features

- ✅ Parses repository metadata (release, arch, setup version, etc.)
- ✅ Handles all package-level fields (descriptions, categories, dependencies)
- ✅ Supports version labels: `[curr]`, `[prev]`, `[test]`, and custom labels
- ✅ Parses version constraints in dependencies (>=, <=, =, >, <)
- ✅ Handles multi-line fields (long descriptions, messages)
- ✅ Supports multiple hash formats (SHA512 hex/base64, MD5)
- ✅ Forward compatible (ignores unrecognized fields)
- ✅ Handles both `@` and `Package:` package block formats
- ✅ Field aliases (`Section` for `category`, `depends` for `depends2`)
- ✅ Fast parsing (~12,000 packages in < 1 second)

## API Documentation

### Main Module

- `Cygrepo.parse(string_or_io)` - Parse setup.ini from string or IO object
- `Cygrepo.parse_file(path)` - Parse setup.ini from file path

### Classes

#### Setup
Repository-level information and package collection.

**Attributes:**
- `setup_timestamp` - Unix timestamp (String)
- `setup_version` - Setup version (String)
- `setup_minimum_version` - Minimum required setup version (String)
- `release` - Release name, e.g., "cygwin" (String)
- `arch` - Architecture, e.g., "x86_64" (String)
- `packages` - Hash of package name to Package object (Hash<String, Package>)

#### Package
Package metadata and versions.

**Attributes:**
- `name` - Package name (String)
- `sdesc` - Short description (String)
- `ldesc` - Long description (String)
- `category` - Categories (Array<String>)
- `requires` - Package-level dependencies (Array<String>)
- `replace_versions` - Versions to replace (Array<String>)
- `message` - Installation message (Message or nil)
- `build_depends` - Build dependencies (Array<VersionRelation>)
- `obsoletes` - Obsoleted packages (Array<VersionRelation>)
- `conflicts` - Conflicting packages (Array<VersionRelation>)
- `provides` - Additional package names provided (Array<String>)
- `versions` - Versions by label (Hash<Symbol, Array<PackageVersion>>)
  - Keys: `:curr`, `:prev`, `:test`, or custom symbols

#### PackageVersion
Specific version information.

**Attributes:**
- `version` - Version string (String)
- `install` - Install archive (Archive)
- `source` - Source archive (Archive or nil)
- `source_package` - Source package reference (String or nil)
- `depends2` - Runtime dependencies (Array<VersionRelation>)

#### Archive
Archive file information.

**Attributes:**
- `filename` - Relative path (String)
- `size` - File size in bytes (Integer)
- `hash` - Checksum (String)
- `hash_type` - Hash type (Symbol: `:sha512_hex`, `:sha512_base64`, or `:md5`)

#### VersionRelation
Package dependency with optional version constraint.

**Attributes:**
- `package` - Package name (String)
- `operator` - Comparison operator (String or nil: ">=", "<=", "=", ">", "<")
- `version` - Version string (String or nil)

**Methods:**
- `versioned?` - Returns true if version constraint exists (Boolean)

#### Message
Installation message.

**Attributes:**
- `id` - Message identifier (String)
- `text` - Message text (String)

## Performance

Tested with actual Cygwin setup.ini:
- File size: ~18 MB
- Packages: ~11,912
- Parse time: < 1 second

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

