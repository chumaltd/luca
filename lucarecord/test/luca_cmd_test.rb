# frozen_string_literal: true

require_relative 'test_helper'
require 'open3'
require 'rbconfig'
require 'tmpdir'
require 'luca_cmd'

class LucaCmdTest < Minitest::Test
  LUCARECORD_LIB = File.expand_path('../lib', __dir__)

  def run_with_env(env, code)
    Open3.capture3(env, RbConfig.ruby, '-I', LUCARECORD_LIB, '-e', code, unsetenv_others: true)
  end

  def test_no_warning_with_utf8_locale
    _stdout, stderr, status = run_with_env(
      { 'PATH' => ENV.fetch('PATH', ''), 'LANG' => 'C.UTF-8' },
      'require "luca_cmd"; LucaCmd.ensure_utf8_encoding; exit(Encoding.default_external == Encoding::UTF_8 ? 0 : 1)'
    )
    assert status.success?, "expected UTF-8 default_external, stderr: #{stderr}"
    assert_equal '', stderr
  end

  def test_warns_and_falls_back_from_missing_utf8_locale
    Dir.mktmpdir do |dir|
      tpl = File.join(dir, 'mail.txt.erb')
      File.binwrite(tpl, "Header <%= @name %>\n\u682a\u5f0f\u4f1a\u793e\n".b)

      code = <<~'RUBY'
        require 'luca_cmd'
        require 'luca_support/view'
        LucaCmd.ensure_utf8_encoding
        raise "unexpected encoding: #{Encoding.default_external}" unless Encoding.default_external == Encoding::UTF_8

        ctx = Object.new
        ctx.extend(LucaSupport::View)
        ctx.instance_variable_set(:@name, [0x30C6, 0x30B9, 0x30C8].pack('U*'))
        out = ctx.send(:render_erb, ARGV[0])
        print out
      RUBY

      stdout, stderr, status = Open3.capture3(
        { 'PATH' => ENV.fetch('PATH', ''), 'LANG' => 'nonexistent_LOCALE.UTF-8' },
        RbConfig.ruby, '-I', LUCARECORD_LIB, '-e', code, tpl,
        unsetenv_others: true
      )

      assert status.success?, "expected success, stderr: #{stderr}"
      assert_includes stderr, 'WARN: Encoding.default_external is US-ASCII'
      assert_includes stderr, 'LANG=nonexistent_LOCALE.UTF-8'
      assert_includes stderr, 'falling back to UTF-8'
      assert_includes stderr, 'Set a UTF-8 locale such as LANG=C.UTF-8.'
      assert_includes stdout.force_encoding(Encoding::UTF_8), "Header \u30c6\u30b9\u30c8\n\u682a\u5f0f\u4f1a\u793e\n"
    end
  end

  def test_warns_and_falls_back_when_locale_unset
    _stdout, stderr, status = run_with_env(
      { 'PATH' => ENV.fetch('PATH', '') },
      'require "luca_cmd"; LucaCmd.ensure_utf8_encoding; exit(Encoding.default_external == Encoding::UTF_8 ? 0 : 1)'
    )
    assert status.success?, "expected UTF-8 default_external, stderr: #{stderr}"
    assert_includes stderr, 'WARN: Encoding.default_external is US-ASCII'
    assert_includes stderr, 'locale charmap:'
    assert_includes stderr, 'Set a UTF-8 locale such as LANG=C.UTF-8.'
  end

  def test_check_dir_invokes_ensure_utf8_encoding
    Dir.mktmpdir do |dir|
      Dir.mkdir(File.join(dir, 'data'))
      code = <<~RUBY
        require 'luca_cmd'
        Dir.chdir(ARGV[0]) do
          LucaCmd.check_dir('journals') {}
        end
        exit(Encoding.default_external == Encoding::UTF_8 ? 0 : 1)
      RUBY

      _stdout, stderr, status = Open3.capture3(
        { 'PATH' => ENV.fetch('PATH', ''), 'LANG' => 'nonexistent_LOCALE.UTF-8' },
        RbConfig.ruby, '-I', LUCARECORD_LIB, '-e', code, dir,
        unsetenv_others: true
      )
      assert status.success?, "expected success, stderr: #{stderr}"
      assert_includes stderr, 'WARN: Encoding.default_external is US-ASCII'
      assert_includes stderr, 'LANG=nonexistent_LOCALE.UTF-8'
    end
  end

  def test_preserves_explicit_non_utf8_encoding
    _stdout, stderr, status = Open3.capture3(
      { 'PATH' => ENV.fetch('PATH', ''), 'LANG' => 'C.UTF-8' },
      RbConfig.ruby, '-EISO-8859-1', '-I', LUCARECORD_LIB, '-e',
      'require "luca_cmd"; LucaCmd.ensure_utf8_encoding; exit(Encoding.default_external == Encoding::ISO_8859_1 ? 0 : 1)',
      unsetenv_others: true
    )
    assert status.success?, "expected ISO-8859-1 to be preserved, stderr: #{stderr}"
    assert_equal '', stderr
  end
end
