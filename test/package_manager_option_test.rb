require "test_helper"

class PackageManagerOptionTest < ActiveSupport::TestCase
  include RailsAppHelpers

  { "npm" => "npm install", "pnpm" => "pnpm add", "yarn" => "yarn add" }.each do |package_manager, add_command|
    test "installs with #{package_manager} when specified" do
      with_new_rails_app do
        out, _err = run_installer("esbuild", "--package-manager=#{package_manager}")

        assert_match %r{STUBBED #{add_command}.* esbuild}, out
        assert_match %r{^js: #{package_manager} .*--watch$}, File.read("Procfile.dev")
      end
    end
  end

  %w[ esbuild rollup webpack ].each do |bundler|
    test "#{bundler} installer accepts the package manager as a separate argument" do
      with_new_rails_app do
        out, _err = run_installer(bundler, "--package-manager", "npm")

        assert_match %r{STUBBED npm install.* #{bundler}}, out
        assert_match "js: npm run build -- --watch", File.read("Procfile.dev")
      end
    end
  end

  test "accepts the package manager the lockfile belongs to" do
    with_new_rails_app do
      File.write("pnpm-lock.yaml", "\n")

      out, _err = run_installer("esbuild", "--package-manager=pnpm")

      assert_match %r{STUBBED pnpm add.* esbuild}, out
    end
  end

  test "aborts without changing the app when the lockfile belongs to another package manager" do
    with_new_rails_app do
      File.write("yarn.lock", "\n")

      assert_aborts_with "Cannot use npm in an app with existing yarn files", "--package-manager=npm"
    end
  end

  test "aborts without changing the app when the package manager is unknown" do
    with_new_rails_app do
      assert_aborts_with "Expected '--package-manager' to be one of pnpm, npm, yarn; got foo", "--package-manager=foo"
    end
  end

  test "aborts without changing the app when the package manager is bun" do
    with_new_rails_app do
      assert_aborts_with "Expected '--package-manager' to be one of pnpm, npm, yarn; got bun", "--package-manager=bun"
    end
  end

  test "aborts with a way forward when the lockfile belongs to bun" do
    with_new_rails_app do
      File.write("bun.lock", "\n")

      assert_aborts_with "Omit the option, or remove its lockfile and bun.config.js first.", "--package-manager=npm"
    end
  end

  test "aborts without changing the app when the package manager is missing" do
    with_new_rails_app do
      assert_aborts_with "No value provided for option '--package-manager'", "--package-manager"
    end
  end

  test "runs the other given tasks" do
    with_new_rails_app do
      out, _err = run_installer("esbuild", "javascript:clobber", "javascript:build", "--package-manager=npm")

      # Only javascript:build installs all dependencies. The installer itself just adds packages and builds.
      assert_match %r{STUBBED npm install.* esbuild.*^STUBBED (?:npm ci|\w+ install)$.*^STUBBED \w+ (?:run )?build$}m, out
    end
  end

  test "shows the option in the help" do
    with_new_rails_app do
      out, _err = run_command("bin/rails", "javascript:install:esbuild", "--help")

      assert_match "--package-manager", out
      assert_not File.exist?("app/assets/builds/.keep")
    end
  end

  private
    def run_installer(bundler, *args)
      stub_bins("gem", "bun", "yarn", "npm", "pnpm")
      run_command("bin/rails", "javascript:install:#{bundler}", *args)
    end

    def assert_aborts_with(message, *args)
      _out, err = capture_subprocess_io do
        Bundler.with_unbundled_env { assert_not system("bin/rails", "javascript:install:esbuild", *args) }
      end

      assert_match message, err
      assert_not File.exist?("app/assets/builds/.keep")
    end
end
