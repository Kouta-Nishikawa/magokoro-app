#!/usr/bin/env bash
# Renderのビルドで実行するスクリプト。どれかが失敗したら中断する
set -o errexit

bundle install
bin/rails assets:precompile
bin/rails assets:clean
# 無料プランはシェルが使えないため、マイグレーションはビルド中に実行する
bin/rails db:migrate
# DBに接続できたことをログで確認する
bin/rails db:version
