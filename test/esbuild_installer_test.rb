require "test_helper"
require_relative "shared_installer_tests"

class EsbuildInstallerTest < ActiveSupport::TestCase
  include RailsAppHelpers
  include SharedInstallerTests

  test "esbuild installer with yarn by default" do
    with_new_rails_app do
      out, _err = run_installer

      File.read("Procfile.dev").tap do |procfile|
        assert_match "js: yarn build --watch", procfile
      end

      assert_match "STUBBED gem install foreman", out
      assert_match %r{STUBBED yarn add.* esbuild}, out
      assert_match %r{STUBBED npm (?:set-script build |pkg set scripts.build=)esbuild app/javascript/\*\.\*}, out
      assert_match "STUBBED yarn build", out
    end
  end

  test "esbuild installer with yarn.lock exists" do
    with_new_rails_app do
      File.write("package.json", "\n", mode: "a+")
      File.write("yarn.lock", "\n", mode: "a+")

      out, _err = run_installer

      File.read("Procfile.dev").tap do |procfile|
        assert_match "js: yarn build --watch", procfile
      end

      assert_match "STUBBED gem install foreman", out
      assert_match %r{STUBBED yarn add.* esbuild}, out
      assert_match %r{STUBBED npm (?:set-script build |pkg set scripts.build=)esbuild app/javascript/\*\.\*}, out
      assert_match "STUBBED yarn build", out
    end
  end

  test "esbuild installer with npm when package-lock.json exists" do
    with_new_rails_app do
      File.write("package.json", "\n", mode: "a+")
      File.write("yarn.lock", "\n", mode: "a+")
      File.write("package-lock.json", "\n", mode: "a+")

      out, _err = run_installer

      File.read("Procfile.dev").tap do |procfile|
        assert_match "js: npm run build -- --watch", procfile
      end

      assert_match "STUBBED gem install foreman", out
      assert_match %r{STUBBED npm install.* esbuild}, out
      assert_match %r{STUBBED npm (?:set-script build |pkg set scripts.build=)esbuild app/javascript/\*\.\*}, out
      assert_match "STUBBED npm run build", out
    end
  end

  test "esbuild installer with pnpm when pnpm-lock.yaml exists" do
    with_new_rails_app do
      File.write("package.json", "\n", mode: "a+")
      File.write("yarn.lock", "\n", mode: "a+")
      File.write("pnpm-lock.yaml", "\n", mode: "a+")

      out, _err = run_installer

      File.read("Procfile.dev").tap do |procfile|
        assert_match "js: pnpm run build --watch", procfile
      end

      assert_match "STUBBED gem install foreman", out
      assert_match "STUBBED pnpm add -D esbuild", out
      assert_match %r{STUBBED npm (?:set-script build |pkg set scripts.build=)esbuild app/javascript/\*\.\*}, out
      assert_match "STUBBED pnpm run build", out
    end
  end

  test "esbuild installer allows only esbuild build scripts when pnpm supports --allow-build" do
    with_new_rails_app do
      File.write("pnpm-lock.yaml", "\n", mode: "a+")

      out, _err = run_installer(pnpm_allow_build: true)

      assert_match "STUBBED pnpm add --allow-build=esbuild --save-dev esbuild\n", out
    end
  end

  private
    def run_installer(pnpm_allow_build: false)
      stub_bins("gem", "bun", "yarn", "npm", "pnpm")
      if pnpm_allow_build
        File.write("bin/pnpm", <<~BASH)
          #!/usr/bin/env bash
          if [ "$*" = "add --help" ]; then
            echo "--allow-build A list of package names that are allowed to run postinstall scripts"
          else
            echo STUBBED pnpm "$@"
          fi
        BASH
      end
      run_command("bin/rails", "javascript:install:esbuild")
    end
end
