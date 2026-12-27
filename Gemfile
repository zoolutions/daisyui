# frozen_string_literal: true

source "https://rubygems.org"
gemspec

# The gemspec takes Phlex 2 and 3. This bundle stays on 2: its lockfile also
# serves Ruby 3.2, and Phlex 3 needs 3.3. gemfiles/phlex3.gemfile is the other.
gem "phlex", "~> 2.4" unless @phlex_3

group :development do
  gem "async", require: false # runs conformance-kit's fiber example (locked for Ruby 3.2)
  gem "conformance-kit", "~> 0.4", require: false # concurrency conformance gates (zoolutions/phlex-reactive#363)
  gem "debug"
  gem "gem-release"
  gem "rake"
  gem "rspec"
  gem "rubocop"
  gem "rubocop-performance"
  gem "rubocop-rake"
  gem "rubocop-rspec"
  gem "rubocop-thread_safety", ">= 0.8", require: false # conformance-kit's config/rubocop.yml
  gem "super_diff"
  gem "tailwindcss-ruby", "~> 4.1", require: false # the Tailwind CLI for the app-sources integration spec
end
