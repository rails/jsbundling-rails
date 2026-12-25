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

  def test_select_for_install_rejects_unknown_specified_package_manager
    previous = ENV["JS_PACKAGE_MANAGER"]
    ENV["JS_PACKAGE_MANAGER"] = "foo"

    error = assert_raises(ArgumentError) { Jsbundling::PackageManager.select_for_install }
    assert_equal "JS_PACKAGE_MANAGER must be one of bun, pnpm, npm, yarn; got foo", error.message
  ensure
    ENV["JS_PACKAGE_MANAGER"] = previous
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
