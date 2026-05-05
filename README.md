# CsvPipeline

A small Ruby library that processes CSV records through a configurable pipeline
of rules. Each rule either transforms a field or validates it; the pipeline
collects every error rather than stopping on the first one.

## Setup

Tested on ruby 2.7.8. No external dependencies for the library
itself — only the standard `csv` library.

```bash
git clone <this-repo>
cd csv_pipeline

# Run the demo (no install needed)
ruby examples/demo.rb

# Run the test suite (needs RSpec)
gem install rspec      # or: apt-get install ruby-rspec
rspec
```

## Quick start

```ruby
require "csv_pipeline"

processor = CsvPipeline::Processor.new

processor.field(:email) do |p|
  p.add(CsvPipeline::Rules::NormalizeEmail.new)   # transformation
  p.add(CsvPipeline::Rules::Presence.new)         # validation
  p.add(CsvPipeline::Rules::EmailFormat.new)      # validation
end

processor.field(:name) do |p|
  p.add(CsvPipeline::Rules::Strip.new)
  p.add(CsvPipeline::Rules::DefaultValue.new("anonymous"))
end

results = processor.process_file("users.csv")

results.each do |row|
  if row.valid?
    save(row.data)
  else
    row.errors.each { |e| log("row #{row.index}, #{e[:field]}: #{e[:message]}") }
  end
end
```

## Architecture

The library has four small pieces, each with a single responsibility.

```
                 +-----------+        +----------+
   CSV row  -->  | Processor | -----> | Pipeline | --> Pipeline --> ...  (one per field)
                 +-----------+        +----------+
                                            |
                                            v
                                       [ Rule, Rule, Rule ]
                                            |
                                            v
                                        Result (success / failure)
```

**`Result`** is a frozen value object with `value`, `error`, and `success?`.
Every rule returns one. Using a single Result type for both transformations
and validations keeps the rule contract uniform — the pipeline never branches
on rule kind.

**`Rule`** is the base class. The contract is one method: `apply(value) -> Result`.
Two convenience subclasses exist so users don't have to reimplement boilerplate:

- `Rule::Transformation` — implement `transform(value)`, return new value
- `Rule::Validation` — implement `valid?(value)` and `error_message(value)`

Neither subclass is required. Anything that responds to `#apply` is a valid
rule, including plain objects and lambdas. This duck-typing is intentional and
covered by tests.

**`Pipeline`** owns an ordered list of rules for a single field. It runs them
in sequence, threading each rule's value into the next, and collects errors
into an array. A validation failure does **not** halt the pipeline — the
failed rule's value (typically the unchanged input) flows to the next rule.
This is what enables collecting all errors per row.

**`Processor`** maps field names to pipelines and iterates the CSV. It returns
one `ProcessedRow` per input row, containing `:index`, `:data` (transformed),
`:errors`, and `:original`. Rows are processed independently — no shared state
between rows.

### How errors flow

Each error is a hash with `:field`, `:rule`, `:message`, and `:row_index`.
Errors are accumulated per-row and surfaced via `ProcessedRow#errors`. Nothing
is raised in the normal flow; rule exceptions propagate (treated as bugs, not
data errors) — wrap them yourself if you want to convert.

## Adding a custom rule

The whole point. Two ways:

### Inherit from `Rule::Validation`

```ruby
class CountryWhitelist < CsvPipeline::Rule::Validation
  ALLOWED = %w[PL DE FR US GB].freeze

  def valid?(value)
    ALLOWED.include?(value.to_s.upcase)
  end

  def error_message(value)
    "#{value.inspect} is not a recognized country"
  end
end

processor.field(:country) { |p| p.add(CountryWhitelist.new) }
```

### Inherit from `Rule::Transformation`

```ruby
class Titlecase < CsvPipeline::Rule::Transformation
  def transform(value)
    value.to_s.split.map(&:capitalize).join(" ")
  end
end
```

### Inline blocks

For one-off transformations:

```ruby
processor.field(:age) do |p|
  p.add { |value| value.to_i }
end
```

### Plain duck-typed objects

If you don't want to inherit from anything:

```ruby
my_rule = Object.new
def my_rule.apply(value, _context)
  CsvPipeline::Result.success(value.reverse)
end
processor.field(:name) { |p| p.add(my_rule) }
```

## Sample CSV and demo output

`examples/users.csv` contains 10 rows exercising every code path:
normalization, defaulting, presence, format, custom rules, and rows with
multiple simultaneous errors.

Run `ruby examples/demo.rb` to see annotated output. Highlights:

- Row 1: `  BOB@EXAMPLE.COM  ` → normalized to `bob@example.com`, valid
- Row 2: blank name → defaulted to `anonymous`, valid
- Row 4: missing email → both `must be present` and `is not a valid email`
  errors collected (demonstrating non-short-circuiting)
- Row 5: country `XX` → caught by the user-defined `CountryWhitelist` rule
  defined in `demo.rb`, not in the library

## Things worth considering

- Async parallel processing to not affect the app performance
- For bigger files we should swap from CSV.read to CSV.foreach 
