FROM ruby:3.4-slim-trixie
LABEL maintainer "LucaSuite dev team"

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# TODO: lucaterm requires native gem including curses.
RUN gem install lucasuite mail sghtmltopdf
