FROM ruby:3.3.11-slim-trixie

RUN apt-get update \
  && apt-get install -y build-essential libsqlite3-dev \
  && rm -rf /var/lib/apt/lists/*
