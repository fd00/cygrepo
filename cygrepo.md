# Coding Agent Implementation Spec: `cygrepo` Gem

## 1. Project Overview
- **Name**: `cygrepo`  
- **Purpose**: Parse Cygwin `setup.ini` repository metadata files.  
- **Scope**: Provide a structured Ruby API to access repository-level metadata and package-level metadata (name, description, categories, requirements, versions, install/source info, and version labels like `[curr]`, `[prev]`, `[test]`).  
- **Distribution**: RubyGem, MIT License.  

---

## 2. Supported Fields

### Top-Level Metadata (before first `@` package block):
- `setup-timestamp` - Unix timestamp (integer as string)
- `setup-version` - Version string
- `setup-minimum-version` - Minimum required setup version
- `release` - Release name (e.g., "cygwin")
- `arch` - Architecture (e.g., "x86_64")
- `include-setup` - Optional inclusion directive

**Note:** Comment lines starting with `#` are ignored.

### Package-Level Fields (one set per package block)

**Package blocks start with:**
- `@ package-name` (commonly used in actual files)
- `Package: package-name` (alternative format per spec)

**Fields:**
- `sdesc` - Short description (single line, double-quoted)
- `ldesc` - Long description (multi-line support, double-quoted, continues until next field)
- `category` or `Section` - Space-separated list of categories (both forms accepted, `Section` is an alias)
- `requires` - Space-separated list of package dependencies at package level (optional, rarely used in practice)
- `message` - Format: `id "text"` where text can be multi-line (optional)
- `replace-versions` - Space-separated list of version strings to replace (optional)
- `build-depends` - Comma-separated list of build dependencies as version-relations (optional)
- `obsoletes` - Comma-separated list of obsoleted packages as version-relations (optional)
- `conflicts` - Comma-separated list of conflicting packages as version-relations (optional)
- `provides` - Comma-separated list of additional package names this package provides (optional)

**Note:** In actual setup.ini files, `requires` is rarely used; runtime dependencies are typically specified via `depends2` at the version level. Similarly, `conflicts` is defined in the spec but not commonly used.

### Version-Level Fields (one or more sets per package)

Versions are marked by `[curr]`, `[prev]`, `[test]`, or custom `[label]` labels. If version fields appear before any label, they default to `[curr]`.

**Note:** According to the spec, when multiple `[prev]` or `[test]` (or custom label) version descriptions exist, the last one appearing is the preferred one.

- `version` - Version string (non-empty sequence of alphanumeric and `-!./:\_~+` characters)
- `install` - Format: `path size hash` (space-separated)
  - `path`: relative path to tarball
  - `size`: file size in bytes (integer)
  - `hash`: Checksum in one of three formats:
    - SHA512: 128 hex characters (0-9a-f)
    - SHA512: 86 base64 characters
    - MD5: 32 hex characters (0-9a-f)
- `source` - Same format as `install`, points to source tarball (optional)
- `Source` - Alternative: `package [(version)]` - indicates source package name (mutually exclusive with lowercase `source`)
- `depends2` or `depends` - Comma-separated list of runtime dependencies as version-relations (`depends` is a synonym)

**Version Relations Format:** `package [(operator version)]`
- Operators: `=`, `<=`, `>=`, `<`, `>`
- Spaces around operator and parentheses are typical
- Example: `_windows ( >= 6.3 )`
- Without version constraint: just the package name

---

## 3. Non-Goals / Out-of-Scope (Initial Version)
- Parsing `setup.ini` signatures (`setup.ini.sig`)  
- Downloading or caching packages  
- Full dependency resolution logic (parsing dependency fields is in scope, resolving them is not)
- Advanced error recovery for malformed `setup.ini`  

---

## 4. Public API

### Namespacing
```ruby
module Cygrepo
  # Main parsing method. Takes a String or IO object.
  def self.parse(string_or_io) -> Setup; end
  # Convenience method for parsing a file from a path.
  def self.parse_file(path) -> Setup; end

  class Setup
    attr_reader :setup_timestamp, :setup_version, :setup_minimum_version, :release, :arch
    attr_reader :packages # Hash<String, Package>
  end

  class Package
    attr_reader :name, :sdesc, :ldesc
    attr_reader :category                   # Array<String> (space-separated)
                                            # Accepts both 'category:' and 'Section:'
    attr_reader :requires                   # Array<String> (package-level, rarely used)
    attr_reader :replace_versions           # Array<String> (space-separated)
    attr_reader :message                    # Message object or nil
    attr_reader :build_depends              # Array<VersionRelation>
    attr_reader :obsoletes                  # Array<VersionRelation>
    attr_reader :conflicts                  # Array<VersionRelation>
    attr_reader :provides                   # Array<String> (comma-separated)
    attr_reader :versions                   # Hash<Symbol, Array<PackageVersion>>
                                            # Keys: :curr, :prev, :test, or custom symbols
                                            # Last entry for duplicate labels is "preferred"
  end

  class PackageVersion
    attr_reader :version
    attr_reader :install, :source          # Archive objects or nil
    attr_reader :source_package             # String (from 'Source:' field) or nil
    attr_reader :depends2                   # Array<VersionRelation>
                                            # Also accepts 'depends:' as synonym
  end

  class Archive
    attr_reader :filename, :size, :hash, :hash_type
    # size: Integer (bytes)
    # hash: String
    # hash_type: Symbol (:sha512_hex, :sha512_base64, :md5)
    #   - :sha512_hex: 128 hex characters
    #   - :sha512_base64: 86 base64 characters
    #   - :md5: 32 hex characters
  end

  class Message
    attr_reader :id, :text
  end

  class VersionRelation
    attr_reader :package, :operator, :version
    # operator: String (">=" | "<=" | "=" | ">" | "<") or nil
    # version: String or nil (nil when no version constraint)
  end
end
```

---

### Error Handling
- Parsing errors should not raise fatal exceptions unless file cannot be opened.  
- Unexpected/malformed lines: log via `warn` and skip.  
- Missing fields: handled as `nil` or empty array.  

---

## 5. Implementation Sketch
1. **`Cygrepo.parse_file(path)`** will open the file at `path` and delegate to `Cygrepo.parse`.
2. **`Cygrepo.parse(string_or_io)`** will contain the main logic:
   - Read content from the string or IO stream line by line.
   - Detect repository metadata until first `@` or `Package:`. Store them as attributes on the `Setup` object.
   - Comment lines (starting with `#`) are ignored.
   - Forward compatibility: unrecognized lines should be ignored with optional warning.
3. **For each package section**:
   - Start on `@ package-name` or `Package: package-name` to create a new `Package` object.
   - Parse all subsequent **Package-Level Fields**. 
   - `category` and `Section` are space-separated lists of strings (both accepted).
   - `requires` is space-separated list of package names (rarely used).
   - `replace-versions` is space-separated list of version strings.
   - `build-depends`, `obsoletes`, `conflicts` are comma-separated lists of version-relations, to be parsed into `VersionRelation` objects.
   - `provides` is comma-separated list of package names.
   - The `message` line format is `id "text"` where text is double-quoted and may span multiple lines. Parse into a `Message` object.
   - When a version label (`[curr]`, `[prev]`, `[test]`, or custom `[label]`) is found, start parsing **Version-Level Fields** for a new `PackageVersion` object.
   - If version fields appear before any label, treat them as `[curr]`.
   - `depends2` and `depends` (synonym) are comma-separated lists of version-relations, to be parsed into `VersionRelation` objects.
   - Multiple entries for the same label (e.g., multiple `[prev]`) should all be stored; the last one is considered "preferred" per spec.
   - Append the new `PackageVersion` to `Package#versions[label]`.  
4. **For `install`/`source` entries**, parse into an `Archive` object:
   - Format: `path size hash` (space-separated)
   - Size is an integer (bytes)
   - Hash format detection:
     - 128 hex chars → SHA512 hex
     - 86 base64 chars → SHA512 base64
     - 32 hex chars → MD5
   - Store hash type in Archive object
5. **For `Source:` entry** (capitalized):
   - Format: `package [(version)]`
   - Store in `source_package` field
   - Mutually exclusive with lowercase `source:` tarball entry
6. **For version relations** (in `depends2`, `depends`, `build-depends`, `obsoletes`, `conflicts`):
   - Format: `package [(operator version)]` or just `package`
   - Parse operator and version when present in parentheses
   - Supported operators: `=`, `<=`, `>=`, `<`, `>`
   - Create VersionRelation objects
7. **Multi-line fields** (`ldesc` and `message` text):
   - Continue reading lines until the next field name is encountered
   - The opening quote is on the first line; closing quote is on the last line
8. Return populated `Setup` object.  

---

## 6. Test Matrix (RSpec Suggested)
- **Metadata Parsing**
  - Correctly extract `setup_timestamp`, `arch`, `release`, `setup_minimum_version`, etc. as attributes of `Setup`.
  - Ignore comment lines starting with `#`.
  - Ignore unrecognized header lines (forward compatibility).
- **Package Block Start**
  - Parse packages starting with `@ package-name`.
  - Parse packages starting with `Package: package-name`.
- **Single Package**
  - Parses `sdesc` (single line, double-quoted).
  - Parses `ldesc` (multi-line, double-quoted).
  - Parses `message` field into `id` and `text` (multi-line text support).
- **Package-Level Collections**
  - `category` as array of strings (space-separated).
  - `Section` as alias for `category` (space-separated).
  - `requires` as array of strings (space-separated).
  - `replace-versions` as array of strings (space-separated).
  - `build-depends` as array of `VersionRelation` objects (comma-separated).
  - `obsoletes` as array of `VersionRelation` objects (comma-separated).
  - `conflicts` as array of `VersionRelation` objects (comma-separated).
  - `provides` as array of strings (comma-separated).
- **Version Relation Parsing**
  - Version relations with operators: `package (>= version)` format.
  - Version relations without operators: just package name (operator and version nil).
  - All supported operators: `=`, `<=`, `>=`, `<`, `>`.
- **Version Handling**
  - `[curr]` attaches correctly (including implicit curr when no label present).
  - `[prev]` entries supported (multiple stored in versions[:prev] array).
  - `[test]` entries supported (multiple stored in versions[:test] array).
  - Custom `[label]` entries supported (stored in versions[:label] array).
  - Last entry for duplicate labels marked or accessible as "preferred".
  - `version`, `install`, `source` correctly associated with a version.
- **Version-Level Dependencies**
  - `depends2` parsed into array of VersionRelation objects.
  - `depends` accepted as synonym for `depends2`.
- **Archive Parsing**
  - `install` and `source` parsed into Archive objects with filename, size (integer), and hash (string).
  - SHA512 hex format recognized (128-character hex string).
  - SHA512 base64 format recognized (86-character base64 string).
  - MD5 format recognized (32-character hex string).
  - Hash type stored in Archive object.
- **Source Package Reference**
  - `Source: package` parsed and stored in source_package field.
  - `Source: package (version)` parsed with version.
  - Mutual exclusivity with `source:` tarball field noted.
- **Edge Cases**
  - Comments (`# ...`) ignored.
  - Malformed lines skipped with warning.
  - Empty fields handled as nil or empty array as appropriate.
  - Unrecognized fields ignored (forward compatibility).  

---

## 7. Gem Packaging Requirements
- Gem name: `cygrepo`  
- MIT License  
- Gemspec includes:
  - `lib/**/*.rb`  
  - `README.md`  
  - `LICENSE`  
- Ruby 2.7+ compatible  

---

## 8. Namespacing Guidance
- All classes under `Cygrepo` module.
- Parsing logic can live in `lib/cygrepo.rb` or a file it requires.
- File structure:
  ```
  lib/cygrepo.rb
  lib/cygrepo/archive.rb
  lib/cygrepo/message.rb
  lib/cygrepo/package.rb
  lib/cygrepo/package_version.rb
  lib/cygrepo/setup.rb
  lib/cygrepo/version.rb
  lib/cygrepo/version_relation.rb
  ```  

---

## 9. Example End-to-End Usage Snippet (README excerpt)

```ruby
setup = Cygrepo.parse_file("setup.ini")

# Access repository metadata
puts setup.release  # => "cygwin"
puts setup.arch     # => "x86_64"

# Iterate packages
setup.packages.each do |name, pkg|
  puts "Package: #{name}, categories: #{pkg.category.join(", ")}"
end

# Work with versions
pkg = setup.packages["bash"]

# Current version
curr = pkg.versions[:curr].first
puts "Current version: #{curr.version}"
puts "Install file: #{curr.install.filename}"
puts "Size: #{curr.install.size} bytes"

# Previous versions (may be multiple)
pkg.versions[:prev].each do |pv|
  puts "Previous version: #{pv.version}"
end

# Test version (if available)
if pkg.versions[:test]&.any?
  test = pkg.versions[:test].first
  puts "Test version: #{test.version}"
end

# Dependencies with version constraints
curr.depends2.each do |dep|
  if dep.operator
    puts "Depends: #{dep.package} #{dep.operator} #{dep.version}"
  else
    puts "Depends: #{dep.package}"
  end
end
```

---

## 10. Format Details and Parsing Rules

### File Structure
A `setup.ini` file consists of:
1. **Header section**: Repository metadata (until first `@` or `Package:` line)
2. **Package sections**: Multiple package blocks, each starting with `@ package-name` or `Package: package-name`

### Line Format Rules
- Comment lines start with `#` and are ignored
- Field format: `fieldname: value`
- Version labels appear alone on a line: `[curr]`, `[prev]`, `[test]`, or `[custom-label]`
- Empty lines are generally ignored but may separate logical sections
- **Forward compatibility**: Unrecognized lines should be ignored

### Multi-line Field Handling
Two fields support multi-line values:
- `ldesc`: Long description
- `message`: Message text (after the ID)

Both use double-quoted strings that may span multiple lines. The parser should:
1. Detect the opening `"` on the first line
2. Continue reading until encountering a line with a recognized field name
3. The closing `"` appears at the end of the last content line
4. Preserve newlines within the quoted text

Example:
```
ldesc: "This is a long description
that spans multiple lines
and preserves formatting."
category: Base
```

### Delimiter Handling
- `category` or `Section`: Space-separated (e.g., `"Games Unmaintained"` → `["Games", "Unmaintained"]`)
- `requires`: Space-separated (e.g., `"pkg1 pkg2 pkg3"`)
- `replace-versions`: Space-separated (e.g., `"1.0-1 2.0-1"`)
- `depends2`, `depends`, `build-depends`, `obsoletes`, `conflicts`: Comma-separated (e.g., `"pkg1, pkg2, pkg3"`)
- `provides`: Comma-separated (e.g., `"pkg1, pkg2"`)
- Trim whitespace from all parsed values

### Version Relations
Format: `package [(operator version)]`
- Spaces surround the operator and parentheses
- Without version: just `package` (operator and version are nil)
- Supported operators: `=`, `<=`, `>=`, `<`, `>`
- Examples:
  - `_windows ( >= 6.3 )` → package: `_windows`, operator: `>=`, version: `6.3`
  - `cygwin` → package: `cygwin`, operator: nil, version: nil
  - `libfoo (= 1.0)` → package: `libfoo`, operator: `=`, version: `1.0`

### Archive Field Format
Both `install` and `source` use the same format:
```
install: path size hash
```
- `path`: String, relative path to the tarball
- `size`: Integer, file size in bytes
- `hash`: String, checksum in one of three formats:
  - **SHA512 hex**: 128 hex characters (0-9a-f)
  - **SHA512 base64**: 86 base64 characters
  - **MD5**: 32 hex characters (0-9a-f)

Split on whitespace; exactly 3 components expected.

Hash format detection:
- 128 hex chars → SHA512 hex
- 86 base64 chars → SHA512 base64  
- 32 hex chars → MD5

### Message Field Format
```
message: id "text"
```
- `id`: First token after `message:`
- `text`: Double-quoted string, may be multi-line
- Split on first space, then parse the quoted text

### Version Label Semantics
- `[curr]`: Current/stable version (exactly one per package, may be implicit)
- `[prev]`: Previous/old versions (zero or more per package)
- `[test]`: Test/experimental versions (zero or more per package)
- `[custom]`: Custom labels are allowed per spec (zero or more per package)

When version fields appear before any label, they belong to `[curr]`.

**Preference rule**: When multiple versions exist for the same label (e.g., multiple `[prev]`), the last one appearing in the file is considered the preferred or highest version.

### State Machine
The parser maintains state:
1. **HEADER**: Reading repository metadata
2. **PACKAGE**: Reading package-level fields
3. **VERSION**: Reading version-level fields (after a label or first version field)

Transitions:
- HEADER → PACKAGE: On first `@ package-name` or `Package: package-name`
- PACKAGE → VERSION: On version label or first `version:` field
- VERSION → VERSION: On another version label
- VERSION → PACKAGE: On next `@ package-name` or `Package: package-name`
- PACKAGE → PACKAGE: On next `@ package-name` or `Package: package-name` (no versions for previous package)


---

## 11. Notes on Specification vs. Practice

### Official Specification
The official setup.ini format specification is available at:
https://sourceware.org/cygwin-apps/setup.ini.html

### Differences Between Spec and Actual Files

While this implementation follows the official specification, actual setup.ini files in the wild exhibit some patterns:

**Commonly Used:**
- Package blocks: Almost always `@ package-name` format (though `Package:` is supported)
- Dependencies: `depends2` at version level (not `requires` at package level)
- Hash format: SHA512 hex (128 characters) is standard
- Version labels: `[curr]`, `[prev]`, `[test]` are the only labels used

**Rarely or Never Used in Practice:**
- `Package: package-name` format (though supported per spec)
- `Section:` as alias for `category:` (though supported per spec)
- `requires:` at package level (runtime deps use `depends2` instead)
- `depends:` as synonym for `depends2:` (though supported per spec)
- `conflicts:` field (defined in spec, implemented here, but not observed in actual files)
- `Source:` package reference (mutually exclusive with `source:` tarball)
- Custom `[label]` version tags beyond curr/prev/test
- SHA512 base64 or MD5 hash formats (though SHA512 hex is always used)

**Implementation Strategy:**
This gem implements the full specification for maximum compatibility and forward compatibility, but be aware that some features may not be present in typical setup.ini files from cygwin.com.

### Forward Compatibility
Per the official spec: "For forward compatibility, unrecognized lines should be ignored."

This implementation will issue warnings for unrecognized fields but continue parsing to ensure resilience against future format extensions.
