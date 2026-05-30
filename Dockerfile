FROM ruby:3.3.11-slim-trixie

RUN apt-get update \
  && apt-get install -y build-essential libsqlite3-dev \
  && rm -rf /var/lib/apt/lists/*

# Rails 7.0 から必要になる
# git:
# - newでgitコマンドが利用される
# - 6.1まではgitで失敗しても無視して続行(abort_on_failure: false)
# - 7.0からはgit init後に、バッククォートでデフォルトブランチをmainに統一するためのコマンドがある
# - バッククォートの実行は例外キャッチされずにそのまま落ちる
# libyaml-dev:
# - psych 4.0 からlibyamlがgem同梱 → システム側依存になった(ネイティブコンパイルが必要)
RUN apt-get update \
  && apt-get install -y git libyaml-dev \
  && rm -rf /var/lib/apt/lists/*
