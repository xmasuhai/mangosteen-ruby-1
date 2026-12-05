source "https://mirrors.cloud.tencent.com/rubygems/"
# source "https://mirrors.tuna.tsinghua.edu.cn/rubygems/"
# source "https://rubygems.org"
# source "https://bfsu.edu.cn/rubygems/"
# source "https://mirrors.aliyun.com/rubygems/"
# source "https://mirrors.ustc.edu.cn/rubygems/"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 7.2.3", ">= 7.2.3.2"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
# gem "jbuilder"
# Use Redis adapter to run Action Cable in production
# gem "redis", ">= 4.0.1"

# Use Kredis to get higher-level data types in Redis [https://github.com/rails/kredis]
# gem "kredis"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ mswin mswin64 mingw x64_mingw jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# gem "image_processing", "~> 1.2"

# Use Rack CORS for handling Cross-Origin Resource Sharing (CORS), making cross-origin Ajax possible
# gem "rack-cors"

gem "kaminari"
gem "rspec_api_documentation", path: "./vendor/rspec_api_documentation"
gem "jwt"
gem "typeprof"
gem "nokogiri", ">= 1.19.7"
# 📝 docs:文档生成
gem "docscribe", group: :development
gem "rbs", group: :development

group :development, :test do
  gem "rspec-rails", "~> 8.0.0"
  gem "rspec-core"

  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri mswin mswin64 mingw x64_mingw ], require: "debug/prelude"

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false

  gem "ruby-lsp"
  # lint formatter
  gem "standard", ">= 1.57"
  gem "rufo"
  gem "solargraph", require: false

  # 🤖👮‍♀️
  gem "rubocop"
  gem "rubocop-packaging", require: false
  gem "rubocop-performance", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-shopify", require: false
  gem "rubocop-thread_safety", require: false

end
