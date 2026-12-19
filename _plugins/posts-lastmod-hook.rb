#!/usr/bin/env ruby
# frozen_string_literal: true

require "open3"

# Set defaults before Jekyll reads the post's front matter so explicit values win.
Jekyll::Hooks.register :posts, :post_init do |post|
  next if post.draft?

  history, error, status = Open3.capture3(
    "git", "-C", post.site.source, "--literal-pathspecs",
    "log", "--follow", "--no-show-signature", "--format=%aI", "--", post.path
  )

  unless status.success?
    Jekyll.logger.warn "Post dates:", "#{post.relative_path}: #{error.strip}"
    next
  end

  # Git returns author timestamps newest first, including history before renames.
  dates = history.lines(chomp: true)
  next if dates.empty? # Keep Jekyll's filename date for uncommitted posts.

  post.data["date"] = Jekyll::Utils.parse_date(dates.last)
  post.data["last_modified_at"] = Jekyll::Utils.parse_date(dates.first) if dates.size > 1
rescue Errno::ENOENT, Errno::EACCES => e
  Jekyll.logger.warn "Post dates:", "#{post.relative_path}: #{e.message}"
end
