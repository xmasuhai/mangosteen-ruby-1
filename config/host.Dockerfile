FROM ruby:3.2.11

ENV RAILS_ENV=production

# RUN bundle config mirror.https://rubygems.org "https://mirrors.ustc.edu.cn/rubygems/"
RUN bundle config mirror.https://rubygems.org https://mirrors.tuna.tsinghua.edu.cn/rubygems
RUN gem install bundler:2.4.19
RUN gem --version
RUN bundle --version

RUN mkdir /mangosteen
WORKDIR /mangosteen

ADD Gemfile /mangosteen
ADD Gemfile.lock /mangosteen
ADD vendor/cache.tar.gz /mangosteen/vendor/
ADD vendor/rspec_api_documentation.tar.gz /mangosteen/vendor/
RUN bundle config set --local without 'development test'
RUN bundle install --local

ADD mangosteen-*.tar.gz ./
ENTRYPOINT ["bundle", "exec", "puma"]
