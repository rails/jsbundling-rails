# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require_relative "../lib/jsbundling/package_manager"

class PackageManagerTest < Minitest::Test
  def test_detects_bun_on_path_without_lockfile
    with_bun_on_path do |root|
      assert_equal :bun, Jsbundling::PackageManager.detect(root)
    end
  end

  def test_yarn_lockfile_takes_precedence_over_executables
    with_bun_on_path do |root|
      root.join("yarn.lock").write("")
      assert_equal :yarn, Jsbundling::PackageManager.detect(root)
    end
  end

  private
    def with_bun_on_path
      previous_path = ENV["PATH"]
      Dir.mktmpdir do |directory|
        root = Pathname(directory)
        root.join("bun").write("#!/bin/sh\n")
        root.join("bun").chmod(0755)
        ENV["PATH"] = directory
        yield root
      end
    ensure
      ENV["PATH"] = previous_path
    end
end
