require "pathname"

module Jsbundling
  module PackageManager
    extend self

    MANAGERS = {
      bun: {
        add: "bun add %s",
        add_dev: "bun add %s --dev",
        install: "bun install",
        build: "bun run build"
      },
      pnpm: {
        add: "pnpm add %s",
        add_dev: "pnpm add -D %s",
        install: "pnpm install",
        build: "pnpm run build"
      },
      npm: {
        add: "npm install %s",
        add_dev: "npm install -D %s",
        install: "npm ci",
        build: "npm run build"
      },
      yarn: {
        add: "yarn add %s",
        add_dev: "yarn add --dev %s",
        install: "yarn install",
        build: "yarn build"
      }
    }.freeze

    def self.detect(root)
      detect_from_files(root) || detect_by_executable || :yarn
    end

    def detect_from_files(root) # :nodoc:
      if root.join("bun.lock").exist? || root.join("bun.lockb").exist? || root.join("bun.config.js").exist?
        :bun
      elsif root.join("pnpm-lock.yaml").exist?
        :pnpm
      elsif root.join("package-lock.json").exist?
        :npm
      elsif root.join("yarn.lock").exist?
        :yarn
      end
    end

    def detect_by_executable
      %i[ bun yarn pnpm npm ].each do |exe|
        return exe if system "command -v #{exe} > /dev/null"
      end

      nil
    end

    def package_manager
      @package_manager ||= PackageManager.detect(project_root)
    end

    def select_for_install # :nodoc:
      @package_manager = specified_package_manager || detect_from_files(project_root) || :yarn
    end

    def add_command(package, dev: false)
      if dev
        MANAGERS.dig(package_manager, :add_dev) % package
      else
        MANAGERS.dig(package_manager, :add) % package
      end
    end

    def install_command
      MANAGERS.dig(package_manager, :install)
    end

    def build_command(with_watch: false)
      package_build_command = MANAGERS.dig(package_manager, :build)

      if with_watch
        if package_manager == :npm
          package_build_command += " -- --watch"
        else
          package_build_command += " --watch"
        end
      end

      package_build_command
    end

    private

    # Set by the --package-manager option of the install commands.
    def specified_package_manager
      name = ENV["JS_PACKAGE_MANAGER"].to_s
      return if name.empty?

      MANAGERS.keys.find { |manager| manager.to_s == name } ||
        raise(ArgumentError, "JS_PACKAGE_MANAGER must be one of #{MANAGERS.keys.join(", ")}; got #{name}")
    end

    def project_root
      Pathname(!Rails.root.nil? ? Rails.root : Dir.pwd)
    end
  end
end
